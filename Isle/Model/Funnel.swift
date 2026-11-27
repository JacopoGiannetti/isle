import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import Foundation
import UIKit
import UserNotifications

/// L'onboarding visto dalla dashboard (Jacopo Giannetti Analytics): una scheda anonima per installazione,
/// `installs/{uid}` sul Firestore di Isle, con i passi raggiunti e le risposte alle domande.
/// Escono solo scelte dai menu, permessi e passi: niente nome, niente titoli scritti a mano, niente delle isole.
/// Senza `GoogleService-Info.plist` nel bundle, o in demo, resta tutto spento.
/// Gli id dei passi devono combaciare con `STEPS` in `dashboard/isle/routes.js` (repo di Vego).
@MainActor
enum Funnel {
    private static var doc: DocumentReference?
    private static var starting = false
    /// Quello che arriva prima dell'accesso anonimo: parte appena c'è dove scriverlo.
    private static var waiting: [[String: Any]] = []
    private static let sentKey = "funnel.sent"
    private static let createdKey = "funnel.created"

    static var on: Bool {
        !Launch.demo && Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil
    }

    /// Da `IsleApp.init` e a ogni ritorno attivo: l'accesso anonimo aspetta la prima cosa da scrivere.
    static func start() {
        guard on else { return }
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
        if !waiting.isEmpty { connect() }
    }

    /// L'accesso anonimo, poi quello che aspettava. Senza rete fallisce e riprova al prossimo ritorno attivo.
    private static func connect() {
        guard on, doc == nil, !starting else { return }
        starting = true
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
        Task {
            defer { starting = false }
            let auth = Auth.auth()
            let user: User?
            if let current = auth.currentUser {
                user = current
            } else {
                user = try? await auth.signInAnonymously().user
            }
            guard let user else { return }
            doc = Firestore.firestore().collection("installs").document(user.uid)
            var first = device
            // `createdAt` solo per chi ha cominciato l'onboarding: chi c'è soltanto per l'utilizzo
            // (installato prima della scheda) non deve entrare nel percorso della dashboard.
            let fresh = tracked && !UserDefaults.standard.bool(forKey: createdKey)
            if fresh { first["createdAt"] = FieldValue.serverTimestamp() }
            write(first, always: true) { if fresh { UserDefaults.standard.set(true, forKey: createdKey) } }
            let queued = waiting
            waiting = []
            queued.forEach { write($0, always: true) }
            let days = waitingDays
            waitingDays = []
            days.forEach { writeDay($0.0, $0.1) }
        }
    }

    /// Gli stessi eventi che vanno ad AppsFlyer: qui si tengono solo quelli dell'onboarding.
    static func record(_ name: String, _ params: [String: Any]) {
        switch name {
        case "onboarding_step":
            if let id = params["step"] as? String { step(id) }
        case "onboarding_quiz":
            write(["answers": [
                "source": params["source"] as? String ?? "",
                "goals": list(params["goals"]),
                "obstacles": list(params["obstacles"]),
            ]])
        case "att_answered":
            write(["answers": ["att": tracking(params["status"])]])
        case "notifications_answered":
            write(["answers": ["notifications": params["granted"] as? Bool ?? false]])
        case "onboarding_pact":
            step("pact_signed")
        case "onboarding_complete":
            step("complete")
        case "first_animal":
            step("first_animal")
        default:
            break
        }
    }

    /// Il primo arrivo a un passo: tornarci indietro e avanti non sposta l'ora.
    /// La scheda comincia da "intro", cioè da chi apre l'introduzione senza isole: chi aggiorna l'app
    /// con le isole già fatte, le ritrova su iCloud o rifà l'onboarding per provarlo non ne ha una.
    static func step(_ id: String) {
        guard id == "intro" || tracked else { return }
        var sent = Set(UserDefaults.standard.stringArray(forKey: sentKey) ?? [])
        guard sent.insert(id).inserted else { return }
        UserDefaults.standard.set(Array(sent), forKey: sentKey)
        write(["steps": [id: FieldValue.serverTimestamp()], "last": id])
    }

    /// La prima isola: che tipo di abitudine, ogni quanto, in che mondo. Il titolo resta sull'iPhone.
    static func firstHabit(_ h: Habit) {
        let rhythm: String
        switch h.rhythm {
        case .daily: rhythm = "daily"
        case .weekly(let n): rhythm = "weekly_\(n)"
        case .perDay(let n): rhythm = "per_day_\(n)"
        }
        write(["firstHabit": ["kind": h.kind.rawValue, "rhythm": rhythm, "world": h.habitat]])
    }

    static func subscribed() {
        guard tracked, !UserDefaults.standard.bool(forKey: "funnel.subscribed") else { return }
        UserDefaults.standard.set(true, forKey: "funnel.subscribed")
        write(["subscribedAt": FieldValue.serverTimestamp()])
    }

    // MARK: scrittura

    /// `always`: anche senza onboarding tracciato, per l'utilizzo di chi aveva già l'app.
    static func write(_ fields: [String: Any], always: Bool = false, done: (() -> Void)? = nil) {
        guard on, always || tracked else { return }
        guard let doc else {
            waiting.append(fields)
            connect()
            return
        }
        var all = fields
        all["updatedAt"] = FieldValue.serverTimestamp()
        // Senza rete Firestore la tiene in coda e la manda quando torna.
        doc.setData(all, merge: true) { error in
            if error == nil { done?() }
        }
    }

    /// Un giorno di utilizzo, `installs/{uid}/usageDays/{giorno}`.
    private static var waitingDays: [(String, [String: Any])] = []

    static func writeDay(_ day: String, _ fields: [String: Any]) {
        guard on else { return }
        guard let doc else {
            waitingDays.append((day, fields))
            connect()
            return
        }
        var all = fields
        all["day"] = day
        all["updatedAt"] = FieldValue.serverTimestamp()
        doc.collection("usageDays").document(day).setData(all, merge: true)
    }

    private static var tracked: Bool {
        UserDefaults.standard.stringArray(forKey: sentKey)?.isEmpty == false
    }

    private static var device: [String: Any] {
        let info = Bundle.main.infoDictionary ?? [:]
        #if DEBUG
        let debug = true
        #else
        let debug = false
        #endif
        return [
            "app": info["CFBundleShortVersionString"] as? String ?? "",
            "build": info["CFBundleVersion"] as? String ?? "",
            "os": UIDevice.current.systemVersion,
            "language": Lang.shared.id.rawValue,
            "region": Locale.current.region?.identifier ?? "",
            "debug": debug,
        ]
    }

    private static func list(_ value: Any?) -> [String] {
        (value as? String ?? "").split(separator: ",").map(String.init)
    }

    private static func tracking(_ value: Any?) -> String {
        switch value as? UInt ?? 0 {
        case 1: return "restricted"
        case 2: return "denied"
        case 3: return "authorized"
        default: return "not_determined"
        }
    }
}

/// L'utilizzo, per la dashboard (Jacopo Giannetti Analytics → Isle → Utilizzo). Serve a capire
/// se Isle si usa ogni giorno, quando e perché si smette, e cosa si fa dentro l'isola.
/// Solo conteggi e nomi fissi: niente titoli né contenuti delle isole.
///
/// - `installs/{uid}.usage`: i totali e lo stato all'ultima uscita (`last`: schermata, tempesta,
///   isola bloccata dal paywall), cioè dove si trovava chi poi non è più tornato.
/// - `installs/{uid}/usageDays/{aaaa-mm-gg}`: un documento per giorno di apertura (giorno dell'iPhone),
///   con aperture, tempo, risposte buone e mancate, tempesta, blocco e funzioni usate.
/// Vale per tutti, anche per chi ha installato prima della scheda dell'onboarding.
@MainActor
enum Usage {
    private static var openedAt: Date?
    private static var screen = "home"
    private static let daysKey = "usage.days"
    private static let firstKey = "usage.firstSeen"
    /// Una sessione più lunga di così è un'app lasciata aperta sul tavolo.
    private static let maxSession: TimeInterval = 2 * 3600

    /// Le funzioni contate, con questi nomi anche sulla dashboard.
    enum Feature: String {
        case plant            // un seme piantato
        case seeds            // il foglio dei semi
        case edit             // sistemare l'isola
        case editSaved        // sistemata e salvata
        case select           // un tocco su un animale o una pianta
        case diary            // il diario
        case path             // il Sentiero
        case calendar         // il calendario
        case guide            // come funziona
        case weather          // il meteo e la tempesta
        case craving          // "ho voglia" (smettere)
        case cravingResisted  // ...e ha resistito
        case slip             // "ho sgarrato"
        case settings         // le impostazioni
        case newIsland        // un'isola in più
    }

    private static var today: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private static func inc(_ n: Double = 1) -> FieldValue { FieldValue.increment(n) }

    private static var on: Bool { Funnel.on && !Store.shared.habits.isEmpty }

    /// Lo stato delle isole adesso: la tempesta peggiore, semi, quante isole, se Isle è bloccata.
    private static var state: [String: Any] {
        let habits = Store.shared.habits
        let storm = habits.map { h -> Int in
            let last = h.answers.map(\.day).max() ?? Clock.day(h.created)
            return Storm.stage(silentDays: Clock.today - last, h.rhythm)
        }.max() ?? 0
        return [
            "storm": storm,
            "locked": Premium.shared.locked,
            "premium": Premium.shared.active,
            "islands": habits.count,
            "seeds": habits.reduce(0) { $0 + $1.seedsEarned },
            "answeredToday": habits.contains { !$0.unansweredToday },
        ]
    }

    /// L'app torna in primo piano. Chi è ancora nell'introduzione lo conta l'onboarding: si parte con la prima isola.
    static func began() {
        guard on, openedAt == nil else { return }
        openedAt = Date()
        let day = today
        let d = UserDefaults.standard
        var days = Set(d.stringArray(forKey: daysKey) ?? [])
        days.insert(day)
        d.set(Array(days), forKey: daysKey)
        let now = state
        var usage: [String: Any] = [
            "lastSeen": FieldValue.serverTimestamp(),
            "lastDay": day,
            "opens": inc(),
            "days": days.count,
            "islands": now["islands"] ?? 0,
            "premium": now["premium"] ?? false,
            "notify": NotifyPrefs.shared.summary,
        ]
        if d.object(forKey: firstKey) == nil {
            d.set(day, forKey: firstKey)
            usage["firstSeen"] = FieldValue.serverTimestamp()
            usage["firstDay"] = day
        }
        Funnel.write(["usage": usage], always: true)
        // All'apertura: com'era l'isola quando è tornato (tempesta in corso? bloccata?).
        Funnel.writeDay(day, ["opens": inc(), "islands": now["islands"] ?? 0, "premium": now["premium"] ?? false,
                              "stormAtOpen": FieldValue.arrayUnion([now["storm"] ?? 0]),
                              "hours": FieldValue.arrayUnion([Calendar.current.component(.hour, from: Date())])])
        Task {
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            var extra: [String: Any] = ["notifyAllowed": [.authorized, .provisional, .ephemeral].contains(status)]
            // Abbonato che ha spento il rinnovo: ha già deciso di andarsene.
            if Premium.shared.active, let plan = await Premium.plan() { extra["willRenew"] = plan.renews }
            Funnel.write(["usage": extra], always: true)
        }
    }

    /// L'app va in background: quanto è rimasta aperta e dove l'ha lasciata.
    /// Se non torna più, questo è il punto in cui ha smesso.
    static func ended() {
        guard let start = openedAt else { return }
        openedAt = nil
        let seconds = min(Date().timeIntervalSince(start), maxSession).rounded()
        var last = state
        last["screen"] = screen
        last["day"] = today
        Funnel.write(["usage": ["seconds": inc(seconds), "last": last]], always: true)
        Funnel.writeDay(today, ["seconds": inc(seconds), "storm": last["storm"] ?? 0, "locked": last["locked"] ?? false,
                                "seeds": last["seeds"] ?? 0, "lastScreen": screen])
    }

    /// La schermata davanti adesso: home, island, i fogli dell'isola, lock, settings, new_island.
    static func show(_ name: String) {
        screen = name
        if name == "lock", on { Funnel.writeDay(today, ["lockShown": inc()]) }
    }

    /// Una risposta: buona (sì a "l'hai fatto", no a "hai fumato") o mancata. Anche dai tasti della notifica.
    static func answered(good: Bool, fromNotification: Bool) {
        guard on else { return }
        var fields: [String: Any] = ["answers": inc(), good ? "good" : "bad": inc()]
        if fromNotification { fields["answersFromNotification"] = inc() }
        Funnel.write(["usage": fields], always: true)
        Funnel.writeDay(today, fields)
    }

    static func used(_ feature: Feature) {
        guard on else { return }
        Funnel.write(["usage": ["features": [feature.rawValue: inc()]]], always: true)
        Funnel.writeDay(today, ["features": [feature.rawValue: inc()]])
    }

    /// Un tocco su una notifica che apre l'app: quale tipo (promemoria, tempesta, arrivo, cielo).
    static func notificationOpened(_ identifier: String) {
        guard on else { return }
        let kind = identifier.contains("-storm-") ? "storm" : identifier.contains("-arrival-") ? "arrivals"
            : identifier.contains("-sky-") ? "sky" : "reminders"
        let fields: [String: Any] = ["notificationOpens": inc(), "notificationOpensBy": [kind: inc()]]
        Funnel.write(["usage": fields], always: true)
        Funnel.writeDay(today, fields)
    }

    /// Le notifiche accese e spente dalle Impostazioni.
    static func notifications() {
        guard on else { return }
        Funnel.write(["usage": ["notify": NotifyPrefs.shared.summary]], always: true)
    }
}
