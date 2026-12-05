import Foundation
import Observation
import SuperwallKit

enum AnswerOutcome {
    case seed(Gain)
    case relapse(Relapse)
    /// "Non oggi", o una ricaduta senza meteorite.
    case missed
    case already
}

/// Cosa ha portato una risposta buona.
struct Gain {
    var seeds: Int
    var bonus: Bonus?
    var run: Int
    var done: Int
    var target: Int
}

@MainActor
@Observable
final class Store {
    static let shared = Store()

    var habits: [Habit] = []
    var seenIntro: Bool {
        didSet { UserDefaults.standard.set(seenIntro, forKey: "seenIntro") }
    }
    /// Meteorite caduto mentre l'app era chiusa (risposta da notifica): lo mostriamo all'apertura.
    var pendingImpact: [String: String] = [:]
    /// Prima apertura dopo l'installazione: si aspetta iCloud prima di mostrare l'introduzione.
    var restoring: Bool
    /// Isole cancellate: non devono tornare da iCloud.
    @ObservationIgnored private(set) var deleted: Set<String>

    private static let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("isle.json")
    }()

    init() {
        seenIntro = UserDefaults.standard.bool(forKey: "seenIntro")
        deleted = Set(UserDefaults.standard.stringArray(forKey: "deletedHabits") ?? [])
        restoring = !FileManager.default.fileExists(atPath: Self.url.path)
        if let data = try? Data(contentsOf: Self.url),
           let list = try? JSONDecoder().decode([Habit].self, from: data) {
            habits = list
        }
    }

    /// Cresce a ogni salvataggio: un mondo calcolato prima non vale più.
    @ObservationIgnored private(set) var revision = 0

    func save() {
        write()
        Cloud.changed()
    }

    private func write() {
        revision += 1
        if let data = try? JSONEncoder().encode(habits) {
            try? data.write(to: Self.url, options: .atomic)
        }
    }

    /// Le isole unite a quelle di iCloud. Non torna su iCloud: ci sono già.
    func adopt(_ list: [Habit], deleted: Set<String>) {
        if deleted != self.deleted {
            self.deleted = deleted
            UserDefaults.standard.set(deleted.sorted(), forKey: "deletedHabits")
        }
        guard (try? Cloud.encode(list)) != (try? Cloud.encode(habits)) else { return }
        habits = list
        write()
        // Solo mentre l'app si apre: a metà introduzione le isole ritrovate aspettano nella Home.
        if restoring && !list.isEmpty { seenIntro = true }
        Notifier.reschedule(self)
    }

    private func forget(_ ids: [String]) {
        deleted.formUnion(ids)
        UserDefaults.standard.set(deleted.sorted(), forKey: "deletedHabits")
    }

    func habit(_ id: String) -> Habit? { habits.first { $0.id == id } }

    /// `stamp: false` per ciò che non è una scelta dell'utente: non deve vincere su un altro iPhone.
    func update(_ id: String, stamp: Bool = true, _ change: (inout Habit) -> Void) {
        guard let i = habits.firstIndex(where: { $0.id == id }) else { return }
        change(&habits[i])
        if stamp { habits[i].edited = Date() }
        save()
    }

    @discardableResult
    func create(title: String, question: String, kind: HabitKind, rhythm: Rhythm, hour: Int, minute: Int, hard: Bool = false,
                habitat: Habitat = .forest) -> Habit {
        var h = Habit(id: UUID().uuidString, title: title, question: question, kind: kind, rhythm: rhythm,
                      reminderHour: hour, reminderMinute: minute, created: Clock.now)
        if kind == .quit && hard { h.hard = true }
        h.habitat = habitat.rawValue
        h.edited = Date()
        habits.append(h)
        save()
        Notifier.reschedule(self)
        Usage.began()
        if habits.count > 1 { Usage.used(.newIsland) }
        return h
    }

    func delete(_ id: String) {
        forget([id])
        habits.removeAll { $0.id == id }
        save()
        Notifier.reschedule(self)
    }

    /// Come una prima installazione: resta solo la lingua scelta.
    func deleteAll() {
        forget(habits.map(\.id))
        habits = []
        pendingImpact = [:]
        save()
        Clock.offset = 0
        Clock.hourOverride = nil
        seenIntro = false
        Profile.reset()
        Premium.forgetFirstGuest()
        Notifier.reschedule(self)
        Superwall.shared.reset()
    }

    // MARK: azioni

    @discardableResult
    func answer(_ id: String, yes: Bool, fromNotification: Bool = false) -> AnswerOutcome {
        guard let h = habit(id) else { return .already }
        let good = h.kind == .quit ? !yes : yes
        if good {
            guard h.unansweredToday || h.canExtra else { return .already }
        } else if h.todayAnswer != nil {
            return .already
        }

        let before = h.seedsEarned
        var outcome = AnswerOutcome.missed
        update(id) { h in
            h.answers.append(Answer(day: Clock.today, good: good, at: Clock.now))
            if h.kind == .quit && yes {
                if let r = relapse(&h) { outcome = .relapse(r) }
            } else if good {
                let step = h.steps.last
                outcome = .seed(Gain(seeds: h.seedsEarned - before, bonus: step?.bonus, run: step?.run ?? 0,
                                     done: h.periodDone, target: h.rhythm.target))
            }
        }
        Notifier.reschedule(self)
        Usage.answered(good: good, fromNotification: fromNotification)
        return outcome
    }

    /// "Ho sgarrato", in qualsiasi momento. Se oggi non avevi ancora risposto vale come risposta.
    /// Restituisce la ricaduta solo se fa cadere un meteorite.
    func slip(_ id: String) -> Relapse? {
        guard let h = habit(id), h.kind == .quit else { return nil }
        let today = Clock.today
        var relapse: Relapse?
        update(id) { h in
            if !h.answers.contains(where: { $0.day == today }) {
                h.answers.append(Answer(day: today, good: false, at: Clock.now))
                Usage.answered(good: false, fromNotification: false)
            }
            relapse = self.relapse(&h)
        }
        Notifier.reschedule(self)
        return relapse
    }

    /// Il meteorite cade solo in modalità dura, e mai il primo giorno; altrimenti la ricaduta
    /// resta scritta (azzera i giorni di fila) ma non tocca l'isola.
    private func relapse(_ h: inout Habit) -> Relapse? {
        guard h.isHard, !h.bornToday else {
            h.relapses.append(Relapse(id: UUID().uuidString, at: Clock.now, x: 0, y: 0, soft: true))
            return nil
        }
        let center = Sim.impactPoint(Sim.run(h))
        let r = Relapse(id: UUID().uuidString, at: Clock.now, x: center.x, y: center.y)
        h.relapses.append(r)
        return r
    }

    func setHard(_ id: String, _ on: Bool) {
        update(id) { $0.hard = on ? true : nil }
    }

    func rareChance(_ h: Habit, _ species: Species) -> Double {
        guard species.rareName != nil else { return 0 }
        if (h.pity[species.id] ?? 0) >= 9 { return 1 }
        return min(0.5, species.rareChance + min(0.1, Double(h.streak) * 0.01))
    }

    @discardableResult
    func plant(_ id: String, species: String, at tile: TileKey, time: Date = Clock.now, auto: Bool = false) -> Placement? {
        guard let h = habit(id), let sp = speciesByID[species], h.seedsPending > 0 else { return nil }
        let rare = Double.random(in: 0..<1) < rareChance(h, sp)
        let p = Placement(id: UUID().uuidString, species: species, rare: rare, x: tile.x, y: tile.y, at: time, auto: auto)
        update(id) { h in
            h.placements.append(p)
            if sp.rareName != nil { h.pity[species] = rare ? 0 : (h.pity[species] ?? 0) + 1 }
        }
        if !auto { Notifier.reschedule(self) }
        return p
    }

    func resist(_ id: String) {
        update(id) { $0.resists.append(Clock.now) }
    }

    func rename(_ id: String, resident: String, to name: String) {
        update(id) { $0.renames[resident] = name.trimmingCharacters(in: .whitespaces).isEmpty ? nil : name }
    }

    func sawVisitor(_ id: String, _ species: String) {
        guard let h = habit(id), !(h.skySeen ?? []).contains(species) else { return }
        update(id) { $0.skySeen = ($0.skySeen ?? []) + [species] }
    }

    func rearrange(_ id: String, moves: [ElementMove]) {
        guard !moves.isEmpty else { return }
        update(id) { h in
            h.rearranges = (h.rearranges ?? []) + [Rearrange(at: Clock.now, moves: moves)]
        }
    }

    func markVisit(_ id: String) {
        let r = revision
        update(id, stamp: false) { $0.lastVisit = Clock.now }
        // L'ultima visita non cambia l'isola: i mondi già calcolati restano buoni.
        revision = r
    }

    /// Se un seme resta in tasca più di un giorno, lo pianta il mondo per te.
    func autoPlant() {
        for h in habits {
            let earned = h.seedLog.map(\.at).sorted()
            var planted = h.placements.count
            while planted < earned.count {
                let due = earned[planted].addingTimeInterval(24 * 3600)
                guard due < Clock.now else { break }
                let current = habit(h.id) ?? h
                let w = Sim.run(current, until: due)
                let options = Progression.unlocked(current, w).filter { $0.rarity <= .uncommon }
                guard let sp = options.randomElement(), let tile = Progression.suggestTile(w) else { break }
                plant(h.id, species: sp.id, at: tile, time: due, auto: true)
                planted += 1
            }
        }
    }
}

// MARK: - Sblocchi

enum Progression {
    static func isUnlocked(_ sp: Species, _ h: Habit, _ w: World) -> Bool {
        let day = w.pathDay
        switch sp.unlock {
        case .day(let d): return day >= d
        case .challenge(let d, _, let test): return day >= d && test(w.stats)
        }
    }

    static func unlocked(_ h: Habit, _ w: World) -> [Species] { h.land.species.filter { isUnlocked($0, h, w) } }

    /// La prossima specie che si sbloccherà, con quanto manca.
    static func next(_ h: Habit, _ w: World) -> (Species, String)? {
        let day = w.pathDay
        for sp in h.land.species where !isUnlocked(sp, h, w) {
            switch sp.unlock {
            case .day(let d):
                let left = d - day
                return (sp, left == 1 ? "domani" : "tra \(left) giorni")
            case .challenge(let d, let text, _):
                if day >= d { return (sp, text.lowercased()) }
                continue
            }
        }
        return nil
    }

    static func suggestTile(_ w: World) -> TileKey? {
        let free = w.freeTiles()
        guard !free.isEmpty else { return nil }
        let center = w.elements.filter(\.big)
        if center.isEmpty { return free.min { abs($0.x) + abs($0.y) < abs($1.x) + abs($1.y) } }
        return free.min { a, b in
            func score(_ k: TileKey) -> Double {
                let near = center.map { hypot(Double($0.tile.x - k.x), Double($0.tile.y - k.y)) }.min() ?? 0
                return abs(near - 1.6) + Double(fnv("\(k.x),\(k.y)") % 100) / 400
            }
            return score(a) < score(b)
        }
    }
}

// MARK: - Giorni simulati

enum Demo {
    /// Aggiunge `days` giorni rispettati a partire da `start`, con semi piantati
    /// come farebbe una persona: prima le specie nuove, alberi soprattutto.
    static func extend(_ h: inout Habit, days: Int, from start: Date) {
        var r = RNG("demo/\(h.id)/\(h.answers.count)")
        let order = Island.order(seed: h.seed)
        var used = Set(h.placements.map { TileKey(x: $0.x, y: $0.y) })
        let cal = Clock.calendar
        for d in 0..<days {
            guard let base = cal.date(byAdding: .day, value: d, to: start) else { continue }
            let at = cal.date(bySettingHour: 20, minute: r.int(50), second: 0, of: base) ?? base
            h.answers.append(Answer(day: Clock.day(at), good: true, at: at))
            let pathDay = Clock.day(at) - Clock.day(h.created) + 1
            let tilesNow = Island.tiles(days: h.progress(at: at))
            while h.placements.count < h.seedsEarned {
                let pool = h.land.species.filter {
                    if case .day(let need) = $0.unlock { return need <= pathDay }
                    return $0.unlock.day + 6 <= pathDay
                }
                let fresh = pool.filter { sp in !h.placements.contains { $0.species == sp.id } }
                let sp: Species = fresh.first ?? r.weighted(pool.map { ($0, $0.kind == .tree ? 3 : 1.3) }) ?? h.land.species[0]
                let candidates = order.prefix(tilesNow).filter { !used.contains($0) }
                guard !candidates.isEmpty else { break }
                let tile = candidates[min(candidates.count - 1, r.int(min(candidates.count, 14)))]
                used.insert(tile)
                let pity = h.pity[sp.id] ?? 0
                let rare = sp.rareName != nil && (pity >= 9 || r.chance(0.12))
                if sp.rareName != nil { h.pity[sp.id] = rare ? 0 : pity + 1 }
                h.placements.append(Placement(id: "demo-\(h.placements.count)-\(r.int(1_000_000))", species: sp.id, rare: rare,
                                              x: tile.x, y: tile.y, at: at.addingTimeInterval(120 + Double(r.int(600)))))
            }
        }
    }

    static func preview(days: Int) -> Habit {
        let start = Clock.now.addingTimeInterval(-Double(days) * 86400 - 3600)
        var h = Habit(id: "preview-isle", title: "Anteprima", question: "", kind: .build, rhythm: .daily, created: start)
        Demo.extend(&h, days: days, from: start.addingTimeInterval(3600))
        return h
    }
    #if DEBUG
    /// Rimescola le risposte finte: qualche giorno senza risposta, qualche "no" (o sgarro),
    /// e per chi lo fa più volte al giorno qualche giornata a metà. L'ultimo giorno resta fatto.
    static func mix(_ h: inout Habit) {
        guard let firstDay = h.answers.map(\.day).min(), let lastDay = h.answers.map(\.day).max() else { return }
        var out: [Answer] = []
        for a in h.answers.sorted(by: { $0.at < $1.at }) {
            let i = a.day - firstDay
            if a.day == lastDay { out.append(a); continue }
            if h.rhythm.isWeekly {
                if i % 11 == 5 { out.append(Answer(day: a.day, good: false, at: a.at)) }
                else if [0, 2, 4].contains(i % 7) { out.append(a) }
                continue
            }
            if i % 7 == 2 { continue }
            if i % 9 == 4 {
                out.append(Answer(day: a.day, good: false, at: a.at))
                if h.kind == .quit { h.relapses.append(Relapse(id: "demo-r\(i)", at: a.at, x: 0, y: 0, soft: true)) }
                continue
            }
            out.append(a)
            if case .perDay(let n) = h.rhythm, i % 4 != 1 {
                for k in 1..<max(1, n) { out.append(Answer(day: a.day, good: true, at: a.at.addingTimeInterval(Double(k) * 60))) }
            }
        }
        h.answers = out
    }
    #endif
}
