#if DEBUG
import Metal
import SpriteKit
import SwiftUI

/// `-open ad`: l'ad "60 days of reading, visualized" per Meta, disegnata un fotogramma alla volta
/// in Documents/ad (1080×1920, 30 fps, JPEG) con `cues.json`: gli istanti dei suoni, per il montaggio.
/// `-adCut gym`: la seconda, "My island after I skipped the gym", in Documents/ad-gym.
/// `-adClean YES`: la prima senza titoli, solo contatore, card e avvisi: è la demo dopo una reazione girata a parte.
/// `-adCut demo -adShow magic|aurora -lang en`: la demo dell'app (UI ridisegnata, dito, didascalie) in Documents/ad-demo-<show>.
/// `-adCut posts -lang en`: i post per la pagina Facebook (4:5 e uno sfondo 9:16) in Documents/posts.
/// `-adCut vs`: la terza, "Normal habit tracker vs. mine", in Documents/ad-vs.
/// `-adCut lists`: le immagini-checklist in stile Finch (una lista utile, un'isola, un animale, "Are you in?"),
/// 4:5 e 9:16, in Documents/lists.
/// `-adCut habits`: Isle come tracker di tutte le abitudini: tre abitudini, tre isole che crescono, la home
/// con le tre isole, in Documents/ad-habits. `-adHook "riga 1|riga 2"`, `-adClean YES`, `-adTag x` come per la storia.
/// La parte audio e il video li compone `scripts/ad-assemble.swift` sul Mac.
struct AdArt: View {
    @State private var status = "Preparo l'ad…"

    var body: some View {
        ZStack {
            Color(hex: 0x123E5C)
            Text(status)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding()
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .task {
            let cut = UserDefaults.standard.string(forKey: "adCut")
            if cut == "gym" {
                await AdRender().runGym { status = $0 }
            } else if cut == "posts" {
                await AdRender().runPosts { status = $0 }
            } else if cut == "demo" {
                await AdRender().runDemo(show: UserDefaults.standard.string(forKey: "adShow") ?? "magic") { status = $0 }
            } else if cut == "vs" {
                await AdRender().runVs { status = $0 }
            } else if cut == "habits" {
                await AdRender().runHabits { status = $0 }
            } else if cut == "lists" {
                await AdRender().runLists { status = $0 }
            } else if cut == "outro" {
                await AdRender().runOutro { status = $0 }
            } else if cut == "stills" {
                await AdRender().runStills { status = $0 }
            } else if cut == "preview" {
                await AdRender().runPreview { status = $0 }
            } else if cut == "logo" {
                // Il logo della schermata di avvio di iOS: lo stesso, identico, dell'apertura animata (`Splash`).
                let r = ImageRenderer(content: SplashLogo())
                r.scale = 3
                r.isOpaque = false
                let dir = URL.documentsDirectory.appending(path: "ad-logo")
                try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                try? r.uiImage?.pngData()?.write(to: dir.appending(path: "launch-logo@3x.png"))
                status = "Fatto\n\(dir.path)"
            } else if cut == "wnstill" {
                await AdRender().runWhatsNewStills { status = $0 }
            } else if cut == "event" {
                await AdRender().runEvent { status = $0 }
            } else if cut == "header" {
                await AdRender().runHeader { status = $0 }
            } else {
                await AdRender().run { status = $0 }
            }
        }
    }
}

// MARK: - Copione

/// I tempi dell'ad, in secondi.
private enum Cut {
    static let growEnd = 3.0
    static let holdEnd = 4.0
    static let doneEnd = 8.0
    static let animalsEnd = 11.5
    static let stormEnd = 14.5
    static let worldsEnd = 17.0
    static let total = 20.0

    // Dentro "Done".
    static let cardIn = 4.15
    static let tap = 4.95
    static let seed = 5.25
    static let toastIn = 5.9
    static let cardOut = 5.6
    /// Con `-adDays`: il cervo bianco arriva per il ciliegio appena piantato, poi la sua scheda di benvenuto.
    static let guest = tap + 1.9
    static let welcome = guest + 0.9
}

/// I tempi della seconda ad: tempesta, "Done", arcobaleno.
private enum GymCut {
    static let hookEnd = 2.3
    static let leaveAt = 0.8
    static let worseAt = 2.3
    static let leaveEnd = 5.0
    static let cardIn = 4.85
    static let tap = 5.7
    static let calm = 5.95
    static let cardOut = 6.3
    static let backEnd = 10.5
    static let seedEnd = 14.5
    static let total = 17.5

    /// I giorni dell'isola: si allena fino al 69, poi sparisce fino al 74 e mezzo.
    static let lastGood = 69
    static let comeback = 74.6
}

/// I tempi della chiusura generica delle drama ads (`-adCut outro`): il primo albero piantato col tocco su "Done",
/// i giorni che corrono fino a un'isola grande e viva, poi il logo.
private enum OutroCut {
    static let cardIn = 0.25
    static let tap = 1.15
    static let cardOut = 1.6
    static let drop = tap + 0.15
    static let land = tap + 0.9
    static let growFrom = 2.6
    static let growEnd = 7.4
    static let animalsEnd = 9.2
    static let total = 12.6
    /// I giorni del time-lapse.
    static let days = 90
}

/// I tempi della terza ad: schermo diviso, poi solo l'isola.
private enum VsCut {
    static let firstTick = 0.4
    static let ticks = 21
    static let tickGap = 0.24
    static let swap = 3.0
    static let splitEnd = 5.6
    static let splitGone = 6.4
    static let hero = 6.7
    static let animals = 8.4
    static let end = 12.0
    static let total = 15.0
}

@MainActor
private final class AdRender {
    /// 9:16 per le ad; con `-adCut preview` la proporzione dei video di anteprima dell'App Store (886×1920).
    var size = UserDefaults.standard.string(forKey: "adCut") == "preview" ? CGSize(width: 360, height: 780) : CGSize(width: 360, height: 640)
    let scale: CGFloat = 3
    /// L'isola si disegna più grande del fotogramma: nello zoom resta nitida.
    let skScale: CGFloat = 4
    let fps = 30.0
    /// Senza titoli: l'aggancio lo fa un video di reazione montato prima.
    let clean = UserDefaults.standard.bool(forKey: "adClean")
    /// `-adDays 21`: il time-lapse della lettura si ferma al giorno 21 (format Tipple "What 3 weeks of reading did…"),
    /// senza tempesta né mondi: dopo gli animali c'è la chiusura.
    let runDays: Int? = { let n = UserDefaults.standard.integer(forKey: "adDays"); return n > 0 ? n : nil }()
    /// `-adPin YES` sulla storia: l'aggancio resta fisso in alto (format Tipple), le didascalie scendono sotto.
    let pin = UserDefaults.standard.bool(forKey: "adPin")
    /// `-adBunny YES` sulla storia della lettura: la tempesta vista dal coniglio Luna, che chiede di tornare e resta.
    let bunny = UserDefaults.standard.bool(forKey: "adBunny")

    private var cues: [[String: Any]] = []
    private let device = MTLCreateSystemDefaultDevice()!
    private lazy var queue = device.makeCommandQueue()!

    // MARK: l'abitudine

    /// 80 giorni di lettura, ognuno fatto. La data è fissa nel passato: `Sim.run(until:)` decide fin dove guardare.
    private let start = Clock.now.addingTimeInterval(-90 * 86400).startOfDayish
    private func at(_ day: Double) -> Date { start.addingTimeInterval(day * 86400) }

    /// Il ciliegio d'oro davanti a destra: si pianta in diretta, col tocco su "Done".
    private let heroID = "ad-hero"

    private func baseHabit(id: String = "ad-reading", title: String = "Read 10 pages", land: Habitat = .forest,
                           answers: [Double] = (0..<80).map { Double($0) + 0.4 }) -> Habit {
        var h = Habit(id: id, title: title, question: "", kind: .build, rhythm: .daily, created: start)
        h.curated = true
        h.habitat = land.rawValue
        for d in answers {
            let t = at(d)
            h.answers.append(Answer(day: Clock.day(t), good: true, at: t))
        }
        return h
    }

    /// Le piante della vetrina "sunny", piantate un po' alla volta, ognuna appena la sua casella esiste.
    private func growthHabit() async -> Habit {
        guard let n = runDays else { return await growthHabit(baseHabit(), show: .sunny) }
        return await growthHabit(baseHabit(), show: .sunny, heroDay: Double(n) + 1.55, until: Double(n) - 0.5, spread: Double(n) - 3)
    }

    private func growthHabit(_ base: Habit, show: Showcase, late: [Double] = [], heroDay: Double = 64.55,
                             until: Double = 59.5, spread: Double = 56) async -> Habit {
        var h = base
        _ = Island.order(seed: h.seed)
        let spots = show.habit.placements
        // Quando nasce ogni casella, guardando l'isola senza piante.
        let bare = h
        let born = await Task.detached(priority: .userInitiated) { Sim.run(bare, until: Date()).tiles }.value
        var out: [Placement] = []
        for (i, p) in spots.enumerated() {
            let key = TileKey(x: p.x, y: p.y)
            guard let tileBorn = born[key] else { continue }
            let tileDay = tileBorn.timeIntervalSince(start) / 86400
            let even = 1.6 + Double(i) / Double(spots.count) * spread
            var q = p
            let isHero = p.species == "goldcherry"
            q.id = isHero ? heroID : "ad-\(i)"
            // Nei 21 giorni il seme raro è un Ciliegio bianco: è quello che nell'app attira il Cervo bianco.
            if isHero && runDays != nil && base.id == "ad-reading" { q.species = "cherry"; q.rare = true }
            q.at = isHero ? at(heroDay) : at(max(tileDay + 0.15, even) + 0.5)
            if !isHero && q.at > at(until) { continue }
            out.append(q)
        }
        out.sort { $0.at < $1.at }
        // Le ultime piante aspettano: si piantano in diretta, nei giorni di `late`.
        for (k, day) in late.enumerated() where out.count > k {
            out[out.count - 1 - k].at = at(day)
        }
        h.placements = out.sorted { $0.at < $1.at }
        return h
    }

    // MARK: scene

    private struct Shot {
        let scene: WorldScene
        let renderer: SKRenderer
        var clock = 0.0
        /// La telecamera ferma: l'isola resta dov'è mentre cresce, un po' più in basso per i testi.
        var camPos: CGPoint?
        var camScale: CGFloat?
    }

    /// Dove mettere la telecamera per vedere tutta l'isola `w`, abbassata per lasciare spazio ai titoli.
    private func framing(_ w: World, sky: Sky, hour: Double, drop: CGFloat = 0.13) -> (CGPoint, CGFloat) {
        let s = WorldScene.makeShowcase(size: size, sky: sky, hour: hour)
        s.apply(w, animated: false)
        let k = s.cam.xScale
        return (CGPoint(x: s.cam.position.x, y: s.cam.position.y + size.height * k * drop), k)
    }

    private func shot(_ w: World, sky: Sky, hour: Double) -> Shot {
        let s = WorldScene.makeShowcase(size: size, sky: sky, hour: hour)
        s.apply(w, animated: false)
        let r = SKRenderer(device: device)
        r.scene = s
        let (p, k) = framing(w, sky: sky, hour: hour)
        return Shot(scene: s, renderer: r, camPos: p, camScale: k)
    }

    private func world(_ h: Habit, day: Double) async -> World {
        let until = at(day)
        return await Task.detached(priority: .userInitiated) { Sim.run(h, until: until) }.value
    }

    // MARK: lavoro

    func run(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: (clean ? "ad-clean" : "ad") + (runDays.map { "-\($0)d" } ?? ""))
        // Il giorno a cui arriva il contatore, e dopo quanti giorni c'è il seme d'oro.
        let N = runDays ?? 60
        let lastDay = runDays.map { $0 + 9 } ?? 72
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        report("Simulo 80 giorni…")
        let h = await growthHabit()
        if UserDefaults.standard.bool(forKey: "adTest") {
            // Prova: la stessa isola al giorno 60 in quattro configurazioni.
            let w = await world(h, day: 60.45)
            for (name, sz, sk) in [("screen3", screenSize, 3.0), ("ad3", size, 3.0), ("ad4", size, 4.0), ("screen4", screenSize, 4.0)] {
                let s = WorldScene.makeShowcase(size: sz, sky: .clear, hour: 10.5)
                s.apply(w, animated: false)
                let r = SKRenderer(device: device)
                r.scene = s
                var sh = Shot(scene: s, renderer: r)
                var img: CGImage?
                for _ in 0..<40 { sh.clock += 1 / fps; img = render(&sh, size: sz, sk: CGFloat(sk)) }
                if let img { try? UIImage(cgImage: img).pngData()?.write(to: dir.appending(path: "test-\(name).png")) }
            }
            // Prova 2: crescita animata dal giorno 20 al 30, poi elenco dei nodi enormi.
            var g = shot(await world(h, day: 20.45), sky: .clear, hour: 10.5)
            (g.camPos, g.camScale) = framing(await world(h, day: 72.45), sky: .clear, hour: 10.5)
            for d in 21...30 {
                g.scene.apply(await world(h, day: Double(d) + 0.45), animated: true)
                for _ in 0..<2 { g.clock += 1 / fps; _ = render(&g) }
            }
            if let img = render(&g) {
                try? UIImage(cgImage: img).pngData()?.write(to: dir.appending(path: "test-anim.png"))
                let v = compose(g.scene, img, t: 1, zoom: 1, focus: CGPoint(x: 0.5, y: 0.5)) { EmptyView() }
                let r = ImageRenderer(content: v.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                try? r.uiImage?.pngData()?.write(to: dir.appending(path: "test-compose.png"))
                let sky = ImageRenderer(content: SkyView(scene: g.scene, time: 5001).frame(width: size.width, height: size.height))
                sky.scale = 1
                try? sky.uiImage?.pngData()?.write(to: dir.appending(path: "test-sky.png"))
            }
            func walk(_ n: SKNode, _ depth: Int) {
                let f = n.calculateAccumulatedFrame()
                if f.height > 900 || n.yScale > 2.5 || n.xScale > 2.5 {
                    print("BIG", String(repeating: " ", count: depth), type(of: n), n.name ?? "-", "frame", Int(f.width), Int(f.height), "scale", n.xScale, n.yScale, "children", n.children.count)
                }
                for c in n.children { walk(c, depth + 1) }
            }
            walk(g.scene, 0)
            print("CAM", g.scene.cam.position, g.scene.cam.xScale, "size", g.scene.size)
            report("Test fatto"); print("AD TEST DONE")
            return
        }
        // I giorni del time-lapse, uno per fotogramma utile.
        var days: [Int: World] = [:]
        for d in 1...lastDay { days[d] = await world(h, day: Double(d) + 0.45) }

        let heroWorld = await world(h, day: runDays.map { Double($0) + 1.6 } ?? 64.6)
        // Tutte le texture del time-lapse in una volta: durante la crescita l'atlante non cambia più.
        var wanted: [(String, () -> ArtImage)] = []
        for d in 1...lastDay { wanted += WorldScene.wantedTextures(for: days[d]!) }
        wanted += WorldScene.wantedTextures(for: heroWorld)
        // Il Cervo bianco, attirato dal Ciliegio bianco: arriva camminando e va a stare sotto l'albero.
        var guestWorld: World?
        var guest: Resident?
        if let n = runDays, let he = heroWorld.elements.first(where: { $0.id == heroID }) {
            let g = Resident(id: "ad-guest", species: "whitedeer", name: "Snow", trait: Trait.allCases[0],
                             arrived: heroWorld.now.addingTimeInterval(-100), homeID: heroID, homeX: he.x + 0.9, homeY: he.y + 0.9,
                             lure: Lure(species: "cherry", rare: true, evolved: false, mature: false, day: n + 1))
            var w = heroWorld
            w.residents.append(g)
            guestWorld = w
            guest = g
            wanted += WorldScene.wantedTextures(for: w)
        }
        _ = Textures.pack(wanted)
        // L'orologio dell'app segue i giorni dell'isola: germogli e alberi crescono col time-lapse.
        func clockTo(_ w: World) { Clock.offset = w.now.timeIntervalSinceNow }
        defer { Clock.offset = 0 }
        clockTo(days[1]!)

        var grow = shot(days[1]!, sky: .clear, hour: 10.5)
        // La telecamera parte vicina all'isola appena nata e si allarga fino a quella finale.
        let near = framing(days[5]!, sky: .clear, hour: 10.5, drop: 0.1)
        let far = framing(days[lastDay]!, sky: .clear, hour: 10.5)
        (grow.camPos, grow.camScale) = near

        var growWorld = days[1]!

        // La tempesta: la stessa isola dopo qualche giorno senza leggere.
        var stormy = await world(h, day: 72.45)
        stormy.storm = 3
        stormy.wither = 0.26
        stormy.weather = .rain

        // I sei mondi, simulati ora e disegnati solo quando tocca a loro: le scene condividono
        // l'atlante delle texture, e una scena preparata in anticipo rovinerebbe quella in onda.
        let shows = [Showcase.zen, .arctic, .savanna, .prehistoric, .farm, .magic]
        var worldStates: [World] = []
        for show in shows {
            let sh = show.habit
            _ = Island.order(seed: sh.seed)
            worldStates.append(await Task.detached(priority: .userInitiated) { Sim.run(sh) }.value)
        }
        var storm: Shot?
        var worlds: [Int: Shot] = [:]
        var growBack = false
        // Le inquadrature hanno rifatto l'atlante: l'isola riprende le sue texture.
        grow.scene.apply(days[1]!, animated: false)
        // Già assestata al primo fotogramma: l'isola appena nata si vede subito.
        warm(&grow)

        let limit = UserDefaults.standard.integer(forKey: "adFrames")
        let total = runDays == nil ? Cut.total : Cut.animalsEnd + 3.2
        let count = limit > 0 ? limit : Int(total * fps)
        var shownDay = 1
        var heroPlanted = false
        var heroDropped = false
        var guestIn = false
        var lastNote = 0
        // Il seme cade subito dopo il tocco su "Done" e atterra 0,75 s dopo, come nell'app.
        let heroDrop = Cut.tap + 0.15, heroLand = Cut.tap + 0.9
        let heroEl = heroWorld.elements.first { $0.id == heroID }
        let heroPoint = heroEl.map { Iso.point($0.x, $0.y) }
        let heroTile = h.placements.first { $0.id == heroID }.map { TileKey(x: $0.x, y: $0.y) }
        cue("sfx", heroDrop, ["file": "Sounds/seed-fall.m4a", "volume": 0.6])
        cue("sfx", heroLand, ["file": "Sounds/seed-land.m4a", "volume": 0.6])
        var lastWorld = -1
        cue("music", 0)

        for i in 0..<count {
            let t = Double(i) / fps

            // La telecamera si allarga mentre l'isola cresce.
            let zp = ease(t / (Cut.growEnd + 0.4))
            grow.camPos = CGPoint(x: near.0.x + (far.0.x - near.0.x) * zp, y: near.0.y + (far.0.y - near.0.y) * zp)
            grow.camScale = near.1 * pow(far.1 / near.1, zp)
            // Il seme d'oro si vede cadere da vicino: la telecamera va sulla sua casella, poi torna sugli animali.
            if t >= Cut.holdEnd && t < Cut.animalsEnd, let hp = heroPoint {
                let Z: CGFloat = runDays != nil
                    ? (t < Cut.guest ? 1 + 3.0 * ease((t - Cut.holdEnd) / 0.9) : 4.0 - 0.6 * ease((t - Cut.guest) / 1.0))
                    : t < Cut.doneEnd ? 1 + 3.0 * ease((t - Cut.holdEnd) / 0.9)
                    : 4.0 - 2.4 * ease((t - Cut.doneEnd) / 1.5)
                let k0 = grow.camScale!, b = grow.camPos!
                let w = (Z - 1) / 3.0
                // La casella un po' sopra il centro: sotto c'è la card "Done".
                var target = CGPoint(x: hp.x, y: hp.y - 40 * k0 / Z)
                // Quando arriva il cervo la telecamera lo segue, come nell'app col primo animale (sopra la sua scheda).
                if t >= Cut.guest, let n = findNode(grow.scene, AnimalNode.self, { $0.info.id == "ad-guest" }) {
                    let gp = n.parent.map { grow.scene.convert(n.position, from: $0) } ?? n.position
                    let f = ease((t - Cut.guest) / 0.8)
                    let gt = CGPoint(x: gp.x, y: gp.y - 90 * k0 / Z)
                    target = CGPoint(x: target.x + (gt.x - target.x) * f, y: target.y + (gt.y - target.y) * f)
                }
                grow.camPos = CGPoint(x: b.x + (target.x - b.x) * w, y: b.y + (target.y - b.y) * w)
                grow.camScale = k0 / Z
            }
            if t >= heroDrop && !heroDropped, let hk = heroTile {
                heroDropped = true
                // Parte dal bordo alto dello schermo, non da fuori: così si vede cadere tutto.
                grow.scene.playSeedDrop(at: hk, scale: 4.0, height: 260 * (grow.camScale ?? 1)) {}
            }

            // Cosa succede nell'isola che cresce.
            if t < Cut.growEnd {
                let p = min(1, t / (Cut.growEnd - 0.15))
                let d = max(1, min(N, Int((1 + Double(N - 1) * pow(p, 0.9)).rounded())))
                if d != shownDay {
                    shownDay = d
                    growWorld = days[d]!
                    clockTo(growWorld)
                    grow.scene.apply(growWorld, animated: true)
                    if runDays == nil {
                        if d % 4 == 0 || d == 60 { cue("tick", t, ["n": d]) }
                    } else {
                        // Le 16 note della scala distribuite sui giorni: sempre una nota nuova, mai la stessa due volte.
                        let note = 1 + Int(Double(d - 1) / Double(N - 1) * 15)
                        if note > lastNote { lastNote = note; cue("tick", t, ["n": note * 4]) }
                    }
                }
            } else if t >= heroLand && !heroPlanted {
                heroPlanted = true
                // Il seme in diretta: il giorno dopo, con la pianta appena messa giù.
                growWorld = heroWorld
                clockTo(growWorld)
                grow.scene.apply(growWorld, animated: true)
            } else if let gw = guestWorld, t >= Cut.guest, !guestIn {
                guestIn = true
                growWorld = gw
                clockTo(gw)
                grow.scene.apply(gw, animated: true)
            } else if runDays == nil && t >= Cut.doneEnd && t < Cut.animalsEnd {
                // Gli animali: qualche giorno in più, lento, così si vedono arrivare.
                let p = (t - Cut.doneEnd) / (Cut.animalsEnd - Cut.doneEnd)
                let d = N + 5 + Int(p * 4)
                if d != shownDay && d <= lastDay {
                    shownDay = d
                    growWorld = days[d]!
                    clockTo(growWorld)
                    grow.scene.apply(growWorld, animated: true)
                }
            }

            let frame: AnyView
            if t < Cut.animalsEnd || (runDays != nil && t < Cut.animalsEnd + 0.01) {
                grow.clock += 1 / fps
                // Ci si avvicina al seme, poi ancora di più agli animali.
                let zoom: CGFloat = heroPoint != nil ? 1 : t < Cut.holdEnd ? 1
                    : t < Cut.doneEnd ? 1 + 0.35 * ease((t - Cut.holdEnd) / 1.2)
                    : 1.35 + 0.4 * ease((t - Cut.doneEnd) / 2.5)
                let img = render(&grow)
                let fx = heroTile.map { onScreen(Iso.point(Double($0.x), Double($0.y)), grow.scene) }
                frame = AnyView(compose(grow.scene, img, t: t, zoom: zoom, focus: CGPoint(x: 0.5, y: 0.52)) {
                    ZStack {
                        if let fx { dropFX(t: t, land: heroLand, at: fx.0, scale: fx.1) }
                        overlay(t: t, day: shownDay)
                    }
                })
            } else if runDays == nil && t < Cut.stormEnd {
                if lastWorld != -2 {
                    lastWorld = -2
                    clockTo(stormy)
                    cue("storm", t)
                    var s = shot(stormy, sky: .thunder, hour: 16)
                    warm(&s)
                    storm = s
                }
                storm!.clock += 1 / fps
                let img = render(&storm!)
                let zoom = 1.08 + 0.06 * ((t - Cut.animalsEnd) / 3)
                frame = AnyView(compose(storm!.scene, img, t: t, zoom: zoom, focus: CGPoint(x: 0.5, y: 0.55)) { overlay(t: t, day: shownDay) })
            } else if runDays == nil && t < Cut.worldsEnd {
                let k = min(shows.count - 1, Int((t - Cut.stormEnd) / ((Cut.worldsEnd - Cut.stormEnd) / Double(shows.count))))
                if k != lastWorld {
                    lastWorld = k
                    Clock.offset = 0
                    cue("whoosh", t, ["n": k])
                    var s = shot(worldStates[k], sky: shows[k].sky, hour: shows[k].hour)
                    warm(&s)
                    worlds[k] = s
                }
                worlds[k]!.clock += 1 / fps
                let img = render(&worlds[k]!)
                frame = AnyView(compose(worlds[k]!.scene, img, t: t, zoom: 1.04, focus: CGPoint(x: 0.5, y: 0.5)) { overlay(t: t, day: shownDay) })
            } else {
                if lastWorld != -3 { lastWorld = -3; cue("end", t) }
                if !growBack {
                    // Torna l'isola che cresceva: riprende le sue texture nell'atlante.
                    growBack = true
                    clockTo(growWorld)
                    grow.scene.apply(growWorld, animated: false)
                }
                grow.clock += 1 / fps
                let img = render(&grow)
                let endZoom = runDays == nil ? 1 : 1.6 - 0.6 * ease((t - Cut.animalsEnd) / 0.8)
                frame = AnyView(compose(grow.scene, img, t: t, zoom: endZoom, focus: CGPoint(x: 0.5, y: 0.52), dim: true,
                                        dimFrom: runDays == nil ? Cut.worldsEnd : Cut.animalsEnd) { overlay(t: t, day: shownDay) })
            }

            autoreleasepool {
                let r = ImageRenderer(content: frame.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                if let jpg = r.uiImage?.jpegData(compressionQuality: 0.93) {
                    try? jpg.write(to: dir.appending(path: String(format: "%05d.jpg", i)))
                }
            }
            if i % 15 == 0 {
                report("Fotogrammi \(i)/\(count)")
                await Task.yield()
            }
        }
        cue("tap", Cut.tap)
        cue("rare", heroLand + 0.1)
        if guest != nil {
            cue("sfx", Cut.guest, ["file": "Sounds/fox-in.m4a", "volume": 0.7])
            cue("sfx", Cut.guest + 1.0, ["file": "Sounds/v-deer.m4a", "volume": 0.8])
            cue("sfx", Cut.welcome + 0.1, ["file": "Sounds/rare.m4a", "volume": 0.45])
        } else {
            cue("animals", Cut.doneEnd + 0.6)
        }
        if let data = try? JSONSerialization.data(withJSONObject: ["fps": fps, "frames": count, "cues": cues], options: .prettyPrinted) {
            try? data.write(to: dir.appending(path: "cues.json"))
        }
        report("Fatto: \(count) fotogrammi\n\(dir.path)")
        print("AD FRAMES \(count) -> \(dir.path)")
    }





    // MARK: - Chiusura generica delle drama ads

    /// La stessa abitudine fatta ogni giorno per 90 giorni, con la prima pianta messa in diretta al giorno 1.
    private func outroHabit() async -> Habit {
        let N = OutroCut.days
        let base = baseHabit(id: "ad-outro", title: "Today's habit", answers: (0..<(N + 8)).map { Double($0) + 0.4 })
        // Il ciliegio d'oro non serve: lo si manda oltre la fine, e la prima pianta diventa quella in diretta.
        var h = await growthHabit(base, show: .sunny, heroDay: Double(N + 60), until: Double(N) - 0.5, spread: Double(N) - 8)
        h.placements = h.placements.map { p in var q = p; if q.id == heroID { q.id = "ad-gold" }; return q }
        if let i = h.placements.indices.min(by: { h.placements[$0].at < h.placements[$1].at }) {
            h.placements[i].id = heroID
            h.placements[i].at = at(1.9)
        }
        h.placements.sort { $0.at < $1.at }
        return h
    }

    func runOutro(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-outro")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let N = OutroCut.days

        report("Simulo \(N) giorni…")
        let h = await outroHabit()
        var days: [Int: World] = [:]
        days[1] = await world(h, day: 1.45)
        for d in 2...N { days[d] = await world(h, day: Double(d) + 0.45) }
        let planted = await world(h, day: 2.0)
        var wanted: [(String, () -> ArtImage)] = []
        for d in 1...N { wanted += WorldScene.wantedTextures(for: days[d]!) }
        wanted += WorldScene.wantedTextures(for: planted)
        _ = Textures.pack(wanted)
        func clockTo(_ w: World) { Clock.offset = w.now.timeIntervalSinceNow }
        defer { Clock.offset = 0 }
        clockTo(days[1]!)

        var grow = shot(days[1]!, sky: .clear, hour: 10.5)
        let near = framing(days[4]!, sky: .clear, hour: 10.5, drop: 0.1)
        let far = framing(days[N]!, sky: .clear, hour: 10.5)
        (grow.camPos, grow.camScale) = near
        grow.scene.apply(days[1]!, animated: false)
        warm(&grow)

        let heroEl = planted.elements.first { $0.id == heroID }
        let heroPoint = heroEl.map { Iso.point($0.x, $0.y) }
        let heroTile = h.placements.first { $0.id == heroID }.map { TileKey(x: $0.x, y: $0.y) }

        let limit = UserDefaults.standard.integer(forKey: "adFrames")
        let count = limit > 0 ? limit : Int(OutroCut.total * fps)
        var shownDay = 1
        var dropped = false, landed = false
        var lastNote = 0
        // Il mix della chiusura: musica bassa che sfuma prima della sigla del logo, così non si sovrappongono;
        // scala e animali sotto la musica, non sopra.
        cue("sfx", 0, ["file": "Music/forest.m4a", "volume": 0.3, "length": OutroCut.animalsEnd + 0.3, "fade": 1.0])
        cue("tap", OutroCut.tap)
        cue("sfx", OutroCut.drop, ["file": "Sounds/seed-fall.m4a", "volume": 0.45])
        cue("sfx", OutroCut.land, ["file": "Sounds/seed-land.m4a", "volume": 0.45])
        cue("sfx", OutroCut.growEnd + 0.3, ["file": "Sounds/fox-in.m4a", "volume": 0.25])
        cue("sfx", OutroCut.animalsEnd, ["file": "Sounds/title.m4a", "volume": 0.6])

        for i in 0..<count {
            let t = Double(i) / fps
            // La telecamera: vicina sulla casella del primo albero, poi si allarga con l'isola che cresce.
            if t < OutroCut.growFrom {
                grow.camPos = near.0
                grow.camScale = near.1
                if let hp = heroPoint {
                    let inZ = ease((t - 0.1) / 0.9), outZ = ease((t - OutroCut.land - 0.3) / 0.9)
                    let Z = 1 + 1.4 * inZ * (1 - outZ)
                    let k0 = near.1
                    let target = CGPoint(x: hp.x, y: hp.y - 40 * k0 / Z)
                    let w = (Z - 1) / 1.4
                    grow.camPos = CGPoint(x: near.0.x + (target.x - near.0.x) * w, y: near.0.y + (target.y - near.0.y) * w)
                    grow.camScale = k0 / Z
                }
            } else {
                let zp = ease((t - OutroCut.growFrom) / (OutroCut.growEnd - OutroCut.growFrom + 0.3))
                grow.camPos = CGPoint(x: near.0.x + (far.0.x - near.0.x) * zp, y: near.0.y + (far.0.y - near.0.y) * zp)
                grow.camScale = near.1 * pow(far.1 / near.1, zp)
            }
            if t >= OutroCut.drop && !dropped, let hk = heroTile {
                dropped = true
                grow.scene.playSeedDrop(at: hk, scale: 4.0, height: 260 * (grow.camScale ?? 1)) {}
            }
            if t >= OutroCut.land && !landed {
                landed = true
                clockTo(planted)
                grow.scene.apply(planted, animated: true)
            }
            if t >= OutroCut.growFrom && t < OutroCut.growEnd {
                let p = min(1, (t - OutroCut.growFrom) / (OutroCut.growEnd - OutroCut.growFrom - 0.2))
                let d = max(2, min(N, Int((2 + Double(N - 2) * pow(p, 0.9)).rounded())))
                if d != shownDay {
                    shownDay = d
                    clockTo(days[d]!)
                    grow.scene.apply(days[d]!, animated: true)
                    let note = 1 + Int(Double(d - 2) / Double(N - 2) * 15)
                    if note > lastNote { lastNote = note; cue("sfx", t, ["file": "Sounds/step-\(note).m4a", "volume": 0.16]) }
                }
            }
            grow.clock += 1 / fps
            let img = render(&grow)
            let zoom: CGFloat = t < OutroCut.growFrom ? 1.05 : 1.05 + 0.3 * ease((t - OutroCut.growFrom) / 1.2) + 0.08 * ease((t - OutroCut.growEnd) / 1.8)
            let fx = heroTile.map { onScreen(Iso.point(Double($0.x), Double($0.y)), grow.scene) }
            let frame = compose(grow.scene, img, t: t, zoom: zoom, focus: CGPoint(x: 0.5, y: 0.54),
                                dim: t >= OutroCut.animalsEnd, dimFrom: OutroCut.animalsEnd) {
                ZStack {
                    if let fx, t < OutroCut.growFrom { dropFX(t: t, land: OutroCut.land, at: fx.0, scale: fx.1) }
                    outroOverlay(t: t, day: shownDay)
                }
            }
            autoreleasepool {
                let r = ImageRenderer(content: frame.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                if let jpg = r.uiImage?.jpegData(compressionQuality: 0.93) {
                    try? jpg.write(to: dir.appending(path: String(format: "%05d.jpg", i)))
                }
            }
            if i % 15 == 0 {
                report("Fotogrammi \(i)/\(count)")
                await Task.yield()
            }
        }
        if let data = try? JSONSerialization.data(withJSONObject: ["fps": fps, "frames": count, "cues": cues], options: .prettyPrinted) {
            try? data.write(to: dir.appending(path: "cues.json"))
        }
        report("Fatto: \(count) fotogrammi\n\(dir.path)")
        print("AD FRAMES \(count) -> \(dir.path)")
    }

    @ViewBuilder private func outroOverlay(t: Double, day: Int) -> some View {
        let N = OutroCut.days
        ZStack(alignment: .top) {
            if t < OutroCut.animalsEnd {
                let line = t < OutroCut.growFrom ? "One small habit." : t < OutroCut.growEnd ? "Show up every day…" : "…and watch it grow 🌱"
                let from = t < OutroCut.growFrom ? 0 : t < OutroCut.growEnd ? OutroCut.growFrom : OutroCut.growEnd
                let gold = day >= N
                let beat = gold ? spring((t - OutroCut.growEnd + 0.2) / 0.5) : 0
                VStack(spacing: 6) {
                    headline(line, size: 30)
                        .opacity(ease((t - from) / 0.25))
                        .scaleEffect(0.9 + 0.1 * spring((t - from) / 0.45))
                    Text("DAY \(day)")
                        .font(.system(size: 64, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(gold
                            ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xFFF3C4), Theme.gold], startPoint: .top, endPoint: .bottom))
                            : AnyShapeStyle(Color.white))
                        .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.55), radius: 0, y: 3)
                        .shadow(color: gold ? Theme.gold.opacity(0.7) : .clear, radius: 18)
                        .scaleEffect(1 + 0.18 * beat * (1 - min(1, max(0, t - OutroCut.growEnd) / 1)))
                }
                .padding(.top, 96)
            }
            if t < OutroCut.growFrom {
                doneCard(t: t, cardIn: OutroCut.cardIn, tap: OutroCut.tap, cardOut: OutroCut.cardOut,
                         icon: "✅", title: "Today's habit", sub: "Day 1")
            } else if t >= OutroCut.growEnd + 0.3 && t < OutroCut.animalsEnd {
                toast("🦊 New friends moved in!", t: t, from: OutroCut.growEnd + 0.3).padding(.top, 420)
            }
            if t >= OutroCut.animalsEnd {
                endCard(t: t, from: OutroCut.animalsEnd)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    /// `-adCut stills`: l'isola della chiusura in quattro momenti lontani tra loro, più la tempesta, a 1080×1920 senza
    /// testi: sono i riferimenti dello schermo del telefono nei cartoni.
    func runStills(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-stills")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        report("Simulo…")
        let h = await outroHabit()
        // Uno schermo per ogni momento in cui il telefono compare nel cartone, col cielo di quell'ora:
        // la notte di Capodanno (vuota, poi il primo albero), l'alba degli allenamenti, la tempesta del giorno 10,
        // il tramonto con l'isola folta, e il finale: l'isola piena sotto l'aurora, la notte magica o l'arcobaleno.
        let shots: [(String, Double?, Sky, Double, Bool)] = [
            ("1-night-empty", 1.45, .starfall, 23.5, false),
            ("2-night-first-tree", 2.0, .fireflies, 23.5, false),
            ("3-dawn-growing", 12.45, .mist, 6.8, false),
            ("4-storm", 12.45, .thunder, 16, true),
            ("5-sunset-lush", 45.45, .blaze, 19.3, false),
            ("6-full-aurora", nil, .aurora, 23.5, false),
            ("6-full-magic", nil, .magic, 23, false),
            ("6-full-rainbow", nil, .rainbow, 11, false),
        ]
        for (name, day, sky, hour, isStorm) in shots {
            report(name)
            var w: World
            if let day { w = await world(h, day: day) } else { w = await sim(.sunny) }
            if isStorm { w.storm = 3; w.wither = 0.26; w.weather = .rain }
            Clock.offset = day == nil ? 0 : w.now.timeIntervalSinceNow
            _ = Textures.pack(WorldScene.wantedTextures(for: w))
            let (scene, img) = still(w, sky: sky, hour: hour, drop: 0)
            // Stretta sull'isola: nello schermo del telefono dei cartoni deve riempire il riquadro.
            let v = compose(scene, img, t: 1, zoom: 1.28, focus: CGPoint(x: 0.5, y: 0.43), rain: isStorm ? 0.9 : 0) { EmptyView() }
            let r = ImageRenderer(content: v.frame(width: size.width, height: size.height).clipped())
            r.scale = scale
            if let png = r.uiImage?.pngData() { try? png.write(to: dir.appending(path: name + ".png")) }
        }
        Clock.offset = 0
        report("Fatto\n\(dir.path)")
        print("AD STILLS -> \(dir.path)")
    }

    // MARK: - Video di anteprima dell'App Store

    /// `-adCut preview`: il video di anteprima (886×1920, tra 15 e 30 s). Le nuvole dell'onboarding si aprono
    /// sull'isola vuota, il primo seme piantato con "Done", i giorni che corrono fino a un'isola piena di animali,
    /// la tempesta di quando salti, gli altri mondi e il logo.
    func runPreview(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-preview")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let N = OutroCut.days
        // Dopo `o` secondi di nuvole partono i tempi della chiusura (OutroCut), poi tempesta, mondi e logo.
        // Prima, come nell'onboarding: le nuvole si aprono su un'isola già piena, di giorno, con l'arcobaleno.
        // Dopo `H` secondi un altro passaggio di nuvole porta all'isola vuota, e da lì partono i tempi della chiusura.
        let H = 4.8
        let o = H
        let A = o + OutroCut.animalsEnd, S = A + 3.2, Wd = S + 4.0, total = Wd + 2.8
        let heroShow = Showcase.rainbow
        let heroWorld = await sim(heroShow)
        var hero: Shot?
        var heroDone = false

        report("Simulo \(N) giorni…")
        let h = await outroHabit()
        var days: [Int: World] = [:]
        days[1] = await world(h, day: 1.45)
        for d in 2...N { days[d] = await world(h, day: Double(d) + 0.45) }
        let planted = await world(h, day: 2.0)
        var wanted: [(String, () -> ArtImage)] = []
        for d in 1...N { wanted += WorldScene.wantedTextures(for: days[d]!) }
        wanted += WorldScene.wantedTextures(for: planted)
        _ = Textures.pack(wanted)
        func clockTo(_ w: World) { Clock.offset = w.now.timeIntervalSinceNow }
        defer { Clock.offset = 0 }
        clockTo(days[1]!)

        var stormy = days[N]!
        stormy.storm = 3
        stormy.wither = 0.26
        stormy.weather = .rain
        // Tutti i mondi, compresi i due nuovi (Villaggio e Villaggio di Babbo Natale): devono sembrare tanti, e in arrivo.
        let shows = [Showcase.zen, .arctic, .village, .savanna, .prehistoric, .santa, .farm, .magic]
        var worldStates: [World] = []
        for show in shows {
            let sh = show.habit
            _ = Island.order(seed: sh.seed)
            worldStates.append(await Task.detached(priority: .userInitiated) { Sim.run(sh) }.value)
        }

        var grow = shot(days[1]!, sky: .clear, hour: 10.5)
        let near = framing(days[4]!, sky: .clear, hour: 10.5, drop: 0.1)
        let far = framing(days[N]!, sky: .clear, hour: 10.5)
        (grow.camPos, grow.camScale) = near
        grow.scene.apply(days[1]!, animated: false)
        warm(&grow)

        let heroEl = planted.elements.first { $0.id == heroID }
        let heroPoint = heroEl.map { Iso.point($0.x, $0.y) }
        let heroTile = h.placements.first { $0.id == heroID }.map { TileKey(x: $0.x, y: $0.y) }

        let limit = UserDefaults.standard.integer(forKey: "adFrames")
        let count = limit > 0 ? limit : Int(total * fps)
        var shownDay = 1
        var dropped = false, landed = false
        var lastNote = 0
        let foxImage = animalByID["fox"].map { AnimalArt.portrait($0, scale: 8) }
        var storm: Shot?
        var worlds: [Int: Shot] = [:]
        var lastWorld = -1
        var growBack = false
        cue("sfx", 0, ["file": "Sounds/cloud-1.m4a", "volume": 0.5])
        cue("sfx", H - 0.75, ["file": "Sounds/cloud-2.m4a", "volume": 0.4])
        cue("sfx", 0, ["file": "Music/forest.m4a", "volume": 0.3, "length": A + 0.3, "fade": 1.0])
        cue("tap", o + OutroCut.tap)
        cue("sfx", o + OutroCut.drop, ["file": "Sounds/seed-fall.m4a", "volume": 0.45])
        cue("sfx", o + OutroCut.land, ["file": "Sounds/seed-land.m4a", "volume": 0.45])
        cue("sfx", o + OutroCut.growEnd + 0.3, ["file": "Sounds/fox-in.m4a", "volume": 0.25])

        for i in 0..<count {
            let t = Double(i) / fps
            let tt = t - o
            var frame: AnyView
            if t < H {
                if hero == nil {
                    Clock.offset = 0
                    var s = shot(heroWorld, sky: heroShow.sky, hour: heroShow.hour)
                    warm(&s)
                    hero = s
                }
                hero!.clock += 1 / fps
                let img = render(&hero!)
                frame = AnyView(compose(hero!.scene, img, t: t, zoom: 1.36 + 0.1 * (t / H), focus: CGPoint(x: 0.5, y: 0.5)) {
                    ZStack {
                        heroText(heroShow, t: t)
                        if t < 2.4 { previewClouds(t: t) }
                        if t > H - 0.75 { cloudCover(t - (H - 0.75)) }
                    }
                })
            } else if t < A {
                if !heroDone {
                    // L'isola piena ha rifatto l'atlante delle texture: quella vuota riprende le sue.
                    heroDone = true
                    clockTo(days[1]!)
                    grow.scene.apply(days[1]!, animated: false)
                    warm(&grow)
                }
                if tt < OutroCut.growFrom {
                    grow.camPos = near.0
                    grow.camScale = near.1
                    if let hp = heroPoint {
                        let inZ = ease((tt - 0.1) / 0.9), outZ = ease((tt - OutroCut.land - 0.3) / 0.9)
                        let Z = 1 + 1.4 * inZ * (1 - outZ)
                        let k0 = near.1
                        let target = CGPoint(x: hp.x, y: hp.y - 40 * k0 / Z)
                        let w = (Z - 1) / 1.4
                        grow.camPos = CGPoint(x: near.0.x + (target.x - near.0.x) * w, y: near.0.y + (target.y - near.0.y) * w)
                        grow.camScale = k0 / Z
                    }
                } else {
                    let zp = ease((tt - OutroCut.growFrom) / (OutroCut.growEnd - OutroCut.growFrom + 0.3))
                    grow.camPos = CGPoint(x: near.0.x + (far.0.x - near.0.x) * zp, y: near.0.y + (far.0.y - near.0.y) * zp)
                    grow.camScale = near.1 * pow(far.1 / near.1, zp)
                }
                if tt >= OutroCut.drop && !dropped, let hk = heroTile {
                    dropped = true
                    grow.scene.playSeedDrop(at: hk, scale: 4.0, height: 260 * (grow.camScale ?? 1)) {}
                }
                if tt >= OutroCut.land && !landed {
                    landed = true
                    clockTo(planted)
                    grow.scene.apply(planted, animated: true)
                }
                if tt >= OutroCut.growFrom && tt < OutroCut.growEnd {
                    let p = min(1, (tt - OutroCut.growFrom) / (OutroCut.growEnd - OutroCut.growFrom - 0.2))
                    let d = max(2, min(N, Int((2 + Double(N - 2) * pow(p, 0.9)).rounded())))
                    if d != shownDay {
                        shownDay = d
                        clockTo(days[d]!)
                        grow.scene.apply(days[d]!, animated: true)
                        let note = 1 + Int(Double(d - 2) / Double(N - 2) * 15)
                        if note > lastNote { lastNote = note; cue("sfx", t, ["file": "Sounds/step-\(note).m4a", "volume": 0.16]) }
                    }
                }
                grow.clock += 1 / fps
                let img = render(&grow)
                let zoom: CGFloat = tt < OutroCut.growFrom ? 1.05 : 1.05 + 0.3 * ease((tt - OutroCut.growFrom) / 1.2) + 0.08 * ease((tt - OutroCut.growEnd) / 1.8)
                let fx = heroTile.map { onScreen(Iso.point(Double($0.x), Double($0.y)), grow.scene) }
                frame = AnyView(compose(grow.scene, img, t: t, zoom: zoom, focus: CGPoint(x: 0.5, y: 0.54)) {
                    ZStack {
                        if let fx, tt >= 0, tt < OutroCut.growFrom { dropFX(t: tt, land: OutroCut.land, at: fx.0, scale: fx.1) }
                        if tt >= 0 { outroOverlay(t: tt, day: shownDay) }
                        if t < H + 1.5 { cloudThrough(t - H) }
                    }
                })
            } else if t < S {
                if lastWorld != -2 {
                    lastWorld = -2
                    clockTo(stormy)
                    cue("storm", t)
                    var s = shot(stormy, sky: .thunder, hour: 16)
                    warm(&s)
                    storm = s
                }
                storm!.clock += 1 / fps
                let img = render(&storm!)
                let zoom = 1.08 + 0.06 * ((t - A) / 3)
                // Chi parla è la volpe, disegnata grande sotto l'isola col suo fumetto (come Luna nell'ad della palestra).
                frame = AnyView(compose(storm!.scene, img, t: t, zoom: zoom, focus: CGPoint(x: 0.5, y: 0.55), rain: 0.8) {
                    ZStack(alignment: .top) {
                        caption("Skip a day…\nstorms roll in ⛈️", t: t, from: A)
                        if t >= A + 0.9 { speech(t: t, from: A + 0.9, animal: foxImage) }
                    }
                    .frame(width: size.width, height: size.height, alignment: .top)
                })
            } else if t < Wd {
                let k = min(shows.count - 1, Int((t - S) / ((Wd - S) / Double(shows.count))))
                if k != lastWorld {
                    lastWorld = k
                    Clock.offset = 0
                    cue("whoosh", t, ["n": k])
                    var s = shot(worldStates[k], sky: shows[k].sky, hour: shows[k].hour)
                    warm(&s)
                    worlds[k] = s
                }
                worlds[k]!.clock += 1 / fps
                let img = render(&worlds[k]!)
                // Da vicino: i mondi passano in fretta, devono riempire lo schermo.
                let wz = 1.42 + 0.05 * ((t - S).truncatingRemainder(dividingBy: (Wd - S) / Double(shows.count)) / ((Wd - S) / Double(shows.count)))
                frame = AnyView(compose(worlds[k]!.scene, img, t: t, zoom: wz, focus: CGPoint(x: 0.5, y: 0.47)) {
                    ZStack(alignment: .top) { caption("So many worlds.\nNew ones keep coming ✨", t: t, from: S, pop: false) }
                        .frame(width: size.width, height: size.height, alignment: .top)
                })
            } else {
                if !growBack {
                    growBack = true
                    cue("end", t)
                    clockTo(days[N]!)
                    grow.scene.apply(days[N]!, animated: false)
                    (grow.camPos, grow.camScale) = far
                }
                grow.clock += 1 / fps
                let img = render(&grow)
                frame = AnyView(compose(grow.scene, img, t: t, zoom: 1.35, focus: CGPoint(x: 0.5, y: 0.54), dim: true, dimFrom: Wd) {
                    // Siamo già sull'App Store: solo il logo e la frase, senza pulsanti né inviti a scaricare.
                    ZStack(alignment: .top) { previewEnd(t: t, from: Wd) }
                        .frame(width: size.width, height: size.height, alignment: .top)
                })
            }
            autoreleasepool {
                let r = ImageRenderer(content: frame.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                if let jpg = r.uiImage?.jpegData(compressionQuality: 0.93) {
                    try? jpg.write(to: dir.appending(path: String(format: "%05d.jpg", i)))
                }
            }
            if i % 15 == 0 {
                report("Fotogrammi \(i)/\(count)")
                await Task.yield()
            }
        }
        if let data = try? JSONSerialization.data(withJSONObject: ["fps": fps, "frames": count, "cues": cues], options: .prettyPrinted) {
            try? data.write(to: dir.appending(path: "cues.json"))
        }
        report("Fatto: \(count) fotogrammi\n\(dir.path)")
        print("AD FRAMES \(count) -> \(dir.path)")
    }

    /// Le scritte della prima scena, come nella prima schermata dell'onboarding e nella prima immagine dell'App Store:
    /// titolo con la tessera del cielo, frase, etichetta dell'evento e, in basso, il logo. Entrano una dopo l'altra
    /// appena le nuvole si sono aperte.
    private func heroText(_ show: Showcase, t: Double) -> some View {
        func pop(_ from: Double) -> Double { ease((t - from) / 0.45) }
        let colors = IntroView.colors(show.sky)
        let tile = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return ZStack {
            LinearGradient(stops: [.init(color: Color(hex: 0x123E5C, opacity: 0.38), location: 0), .init(color: .clear, location: 0.36),
                                   .init(color: .clear, location: 0.7), .init(color: Color(hex: 0x123E5C, opacity: 0.34), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .opacity(pop(0.9))
            VStack(spacing: 0) {
                VStack(spacing: 2) {
                    Text(L("Fai crescere"))
                    HStack(spacing: 10) {
                        Text(L("la tua"))
                        tile.fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                            .overlay(tile.stroke(.white.opacity(0.65), lineWidth: 1.5))
                            .overlay {
                                Image(systemName: show.sky.icon)
                                    .font(.system(size: 21, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .frame(width: 58, height: 44)
                            .rotationEffect(.degrees(-6))
                            .shadow(color: colors[1].opacity(0.5), radius: 10, y: 4)
                            .scaleEffect(0.3 + 0.7 * pop(1.35))
                        Text(L("isola."))
                    }
                }
                .font(.cozy(38, .bold))
                .foregroundStyle(.white)
                .shadow(color: Color(hex: 0x10202A, opacity: 0.35), radius: 12, y: 3)
                .opacity(pop(1.1))
                .offset(y: 18 * (1 - pop(1.1)))
                Text(L("Un'abitudine al giorno,\nun mondo che cresce."))
                    .font(.cozy(17, .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .shadow(color: Color(hex: 0x10202A, opacity: 0.35), radius: 8, y: 2)
                    .padding(.top, 12)
                    .opacity(pop(1.3))
                HStack(spacing: 6) {
                    Image(systemName: show.sky.icon).font(.system(size: 12, weight: .bold))
                    Text(L(show.title)).font(.cozy(13, .bold))
                    if let tier = show.tier { TierTag(tier: tier).padding(.leading, 2) }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color(hex: 0x10202A, opacity: 0.22)))
                .overlay(Capsule().stroke(.white.opacity(0.4), lineWidth: 1))
                .padding(.top, 16)
                .opacity(pop(1.5))
                .scaleEffect(0.9 + 0.1 * pop(1.5))
                Spacer()
                IsleLogo(floating: false)
                    .scaleEffect(0.82 + 0.18 * pop(1.0))
                    .opacity(pop(1.0))
                    .padding(.bottom, 58)
            }
            .padding(.top, 78)
        }
        .frame(width: size.width, height: size.height)
    }

    /// Un passaggio di nuvole tra due scene: prima coprono (`cloudCover`), poi ci si vola dentro (`cloudThrough`).
    private func cloudCover(_ u: Double) -> some View {
        CloudLayer(pass: CloudPass(cover: Date().addingTimeInterval(-u), through: nil, first: false))
            .frame(width: size.width, height: size.height)
    }

    private func cloudThrough(_ u: Double) -> some View {
        let now = Date()
        return CloudLayer(pass: CloudPass(cover: now.addingTimeInterval(-(0.75 + u)), through: now.addingTimeInterval(-u), first: false))
            .frame(width: size.width, height: size.height)
    }

    /// La chiusura del video di anteprima: logo e frase, niente pulsante.
    private func previewEnd(t: Double, from: Double) -> some View {
        let a = spring((t - from - 0.1) / 0.6)
        let b = spring((t - from - 0.45) / 0.6)
        return VStack(spacing: 16) {
            HStack(spacing: 10) {
                IsleMark(size: 70)
                Text("Isle")
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, Color(hex: 0xFFF1D6)], startPoint: .top, endPoint: .bottom))
            }
            .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.4), radius: 12, y: 4)
            .scaleEffect(0.7 + 0.3 * a)
            .opacity(min(1, a * 1.5))
            headline("Grow your island,\none habit a day.", size: 28)
                .opacity(min(1, b * 1.5))
                .offset(y: (1 - b) * 20)
        }
        .padding(.top, 130)
    }

    /// L'animale che parla: disegnato grande sotto l'isola, col fumetto accanto e una piccola punta verso di lui.
    @ViewBuilder private func speech(t: Double, from: Double, animal: UIImage?) -> some View {
        let p = spring((t - from) / 0.5)
        let q = spring((t - from - 0.25) / 0.5)
        let a = min(1, (t - from) / 0.12)
        let bob = sin((t - from) * 3.2) * 3
        ZStack {
            if let animal {
                Image(uiImage: animal)
                    .resizable().interpolation(.high).scaledToFit()
                    .frame(width: 230, height: 230)
                    .shadow(color: Color(hex: 0x10202A, opacity: 0.35), radius: 10, y: 6)
                    .scaleEffect(0.5 + 0.5 * p, anchor: .bottom)
                    .opacity(a)
                    .position(x: size.width * 0.33, y: size.height * 0.80 + bob)
            }
            Text("Come back, or I'll\nhave to leave! 🥺")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white))
                .background(alignment: .bottomLeading) {
                    // La punta del fumetto, verso l'animale.
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: 26))
                        path.addLine(to: CGPoint(x: 26, y: 0))
                        path.addLine(to: CGPoint(x: 34, y: 16))
                        path.closeSubpath()
                    }
                    .fill(.white)
                    .frame(width: 34, height: 26)
                    .offset(x: -10, y: 8)
                }
                .shadow(color: Color(hex: 0x10202A, opacity: 0.25), radius: 14, y: 6)
                .scaleEffect(0.5 + 0.5 * q, anchor: .bottomLeading)
                .opacity(min(1, (t - from - 0.25) / 0.12))
                .position(x: size.width * 0.70, y: size.height * 0.735)
        }
        .frame(width: size.width, height: size.height)
    }

    /// Le nuvole della prima schermata dell'onboarding: coprono tutto col logo sopra, poi ci si vola dentro.
    /// `CloudLayer` legge l'orologio: le date si calcolano all'indietro da adesso, un fotogramma alla volta.
    private func previewClouds(t: Double) -> some View {
        let fly = 0.55
        let now = Date()
        let pass = CloudPass(cover: now.addingTimeInterval(-(1.4 + t)), through: t >= fly ? now.addingTimeInterval(-(t - fly)) : nil, first: true)
        let a = 1 - ease((t - fly) / 0.45)
        return ZStack {
            CloudLayer(pass: pass)
            HStack(spacing: 10) {
                IsleMark(size: 64)
                Text("Isle")
                    .font(.system(size: 60, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: 0x2B4A63))
            }
            .scaleEffect(1 + 0.25 * ease((t - fly) / 0.6))
            .opacity(a)
            .offset(y: -size.height * 0.08)
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Sfondi della schermata "Novità"

    /// `-adCut wnstill`: i due sfondi fissi della schermata "Novità" (WhatsNew.swift), uno per mondo nuovo.
    /// L'isola intera sta nella parte alta, sotto il titolo e sopra la scheda con le novità.
    func runWhatsNewStills(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-wnstill")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let sz = CGSize(width: 360, height: 780)
        size = sz
        let shots: [(String, Showcase, Sky, Double, Double)] = [
            ("whatsnew-village", .village, .clear, 18.5, 0),
            ("whatsnew-santa", Self.eventVillage, .aurora, 21.2, 0.45),
        ]
        for (name, show, sky, hour, lift) in shots {
            report(name)
            let w = await sim(show)
            Clock.offset = 0
            _ = Textures.pack(WorldScene.wantedTextures(for: w))
            var s = shot(w, sky: sky, hour: hour)
            // Più piccola dell'inquadratura normale e spostata in alto: sotto ci va la scheda.
            let k = s.scene.cam.xScale * 0.72
            let c = Iso.point(0, 0)
            (s.camPos, s.camScale) = (CGPoint(x: c.x, y: c.y - sz.height * k * 0.20), k)
            for _ in 0..<Int(6 * fps) { s.clock += 1 / fps; _ = render(&s, size: sz, sk: 4) }
            let img = render(&s, size: sz, sk: 4)
            let v = ZStack {
                SkyView(scene: s.scene, time: 5003)
                if let img {
                    Image(uiImage: UIImage(cgImage: img, scale: 4, orientation: .up))
                        .resizable()
                        .colorMultiply(Color(uiColor: s.scene.light.color.mix(.white, CGFloat(lift))))
                }
            }
            let r = ImageRenderer(content: v.frame(width: sz.width, height: sz.height).clipped())
            r.scale = 3
            if let jpg = r.uiImage?.jpegData(compressionQuality: 0.88) { try? jpg.write(to: dir.appending(path: name + ".jpg")) }
            // Lo stesso sfondo in movimento per 9 secondi: nell'app parte dall'immagine fissa, che è il suo primo fotogramma.
            let clip = dir.appending(path: name)
            try? FileManager.default.createDirectory(at: clip, withIntermediateDirectories: true)
            for f in 0..<Int(9 * fps) {
                if f > 0 { s.clock += 1 / fps }
                let frame = f == 0 ? img : render(&s, size: sz, sk: 4)
                autoreleasepool {
                    let fv = ZStack {
                        SkyView(scene: s.scene, time: 5003 + Double(f) / fps)
                        if let frame {
                            Image(uiImage: UIImage(cgImage: frame, scale: 4, orientation: .up))
                                .resizable()
                                .colorMultiply(Color(uiColor: s.scene.light.color.mix(.white, CGFloat(lift))))
                        }
                    }
                    let fr = ImageRenderer(content: fv.frame(width: sz.width, height: sz.height).clipped())
                    fr.scale = 3
                    if let jpg = fr.uiImage?.jpegData(compressionQuality: 0.97) {
                        try? jpg.write(to: clip.appending(path: String(format: "f%05d.jpg", f)))
                    }
                }
                if f % 30 == 0 { report("\(name) \(f)"); await Task.yield() }
            }
            await Task.yield()
        }
        try? "done".write(to: dir.appending(path: "done.txt"), atomically: true, encoding: .utf8)
        report("Fatto\n\(dir.path)")
    }

    // MARK: - Evento in-app di Natale

    /// Il villaggio dell'evento: più fitto dell'isola d'esempio dell'app, con gli edifici simbolo stretti intorno
    /// al grande albero (casa di Babbo Natale dietro, officina e rimessa ai lati, giostra e bancarelle davanti).
    private static let eventVillage: Showcase = {
        func s(_ id: String, _ u: Double, _ v: Double, rare: Bool = false) -> Showcase.Spot { Showcase.Spot(species: id, u: u, v: v, rare: rare) }
        func k(_ id: String, rare: Bool = false) -> Showcase.Kind { Showcase.Kind(species: id, rare: rare) }
        return Showcase(id: "santa-event", sky: .aurora, hour: 21.2, title: "Notte della vigilia", plan: [
            s("greattree", 0, 0), s("giftpile", 0.5, 0.5), s("giftpile", -0.5, 0.5, rare: true),
            s("santahouse", 0, -2), s("toyworkshop", -2, -1), s("sleighshed", 2, -1),
            s("gingerhouse", -1.5, -2.5, rare: true), s("gingerhouse", 1.5, -2.5), s("icepalace", -3, -3), s("polarstar", 3, -3),
            s("reindeerstable", 3.5, 0.5), s("postoffice", -3.5, 0.5), s("cookieoven", -1.5, 1.5), s("gingerhouse", 1.5, 1.5),
            s("icecarousel", 0, 2), s("icerink", -3, 2), s("chestnutstall", 3, 2),
            s("lightfir", -1, -3), s("lightfir", 1, -3, rare: true), s("lightfir", -4, -1), s("lightfir", 4, -1, rare: true),
            s("lightfir", -2.5, 3.5), s("lightfir", 2.5, 3.5, rare: true),
            s("elftent", -4.5, 1.5), s("elftent", 4.5, 1.5, rare: true), s("snowman", -1, 3), s("snowman", 1, 3, rare: true),
            s("cocoafire", -0.5, 3.5), s("letterbox", -2.5, 0.5), s("icepond", 4, 3), s("giftpile", 0.5, 3.5),
        ], fill: Showcase.Fill(back: [k("lightfir"), k("littlefir"), k("lightfir", rare: true), k("elftent")],
                               side: [k("lightfir"), k("gingerhouse"), k("elftent"), k("snowman"), k("littlefir")],
                               front: [k("giftpile"), k("snowman"), k("cocoafire"), k("giftpile", rare: true), k("lightfir")]), land: .santa)
    }()

    /// `-adCut event`: le immagini dell'evento in-app dell'App Store per il Villaggio di Babbo Natale.
    /// Scheda 16:9 (3840×2160) e pagina 9:16 (2160×3840), senza testo né logo, come chiede Apple.
    /// Tre cieli tra cui scegliere: la vigilia al crepuscolo, l'aurora, le stelle cadenti.
    func runEvent(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-event")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        report("Simulo il Villaggio di Babbo Natale…")
        let w = await sim(Self.eventVillage)
        Clock.offset = 0
        _ = Textures.pack(WorldScene.wantedTextures(for: w))
        let skies: [(String, Sky, Double)] = [("aurora", .aurora, 21.2)]
        let formats: [(String, CGSize, CGFloat, CGPoint)] = [
            ("card-16x9", CGSize(width: 640, height: 360), 0.125, CGPoint(x: 0, y: -0.2)),
            ("page-9x16", CGSize(width: 360, height: 640), 0.27, CGPoint(x: 0, y: 0.2)),
        ]
        for (fname, sz, zoom, focus) in formats {
            size = sz
            for (sname, sky, hour) in skies {
                report("\(fname) \(sname)")
                var s = shot(w, sky: sky, hour: hour)
                // Da vicino, sul grande albero al centro del villaggio: l'isola intera a queste misure è un puntino.
                let k = s.scene.cam.xScale * zoom
                let c = Iso.point(Double(focus.x), Double(focus.y))
                (s.camPos, s.camScale) = (CGPoint(x: c.x, y: c.y + sz.height * k * 0.06), k)
                // Qualche secondo in più: la neve deve aver riempito tutto il cielo.
                for _ in 0..<Int(6 * fps) { s.clock += 1 / fps; _ = render(&s, size: sz, sk: 6) }
                let img = render(&s, size: sz, sk: 6)
                let v = ZStack {
                    SkyView(scene: s.scene, time: 5003)
                    if let img {
                        Image(uiImage: UIImage(cgImage: img, scale: 6, orientation: .up))
                            .resizable()
                            // La notte dell'app è scura: per una vetrina la schiariamo, le luci restano calde.
                            .colorMultiply(Color(uiColor: s.scene.light.color.mix(.white, 0.45)))
                    }
                }
                let r = ImageRenderer(content: v.frame(width: sz.width, height: sz.height).clipped())
                r.scale = 6
                if let png = r.uiImage?.pngData() { try? png.write(to: dir.appending(path: "\(fname)-\(sname).png")) }
                await Task.yield()
            }
        }
        report("Fatto\n\(dir.path)")
        print("AD EVENT -> \(dir.path)")
        try? "done".write(to: dir.appending(path: "done.txt"), atomically: true, encoding: .utf8)
    }

    // MARK: - Banner animato dell'App Store

    /// `-adCut header`: il banner della pagina App Store, animato e in loop perfetto (16:9, 3840×2160, 30 fps).
    /// Tutto il movimento è periodico sulla durata, così l'ultimo fotogramma si attacca al primo.
    func runHeader(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-header")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let loop = 16.0
        let n = Int(loop * fps)
        let whale = animalByID["skywhale"].map { sp in (0..<4).map { AnimalArt.skyWhale(sp.look, frame: $0).image } } ?? []
        let only = UserDefaults.standard.integer(forKey: "adFrame")
        for f in 0..<n {
            if only > 0 && f != only { continue }
            if f % 30 == 0 { report("Banner \(f)/\(n)") ; await Task.yield() }
            let v = HeaderFrame(t: Double(f) / fps, loop: loop, whale: whale)
            let r = ImageRenderer(content: v.frame(width: 1920, height: 1080).clipped())
            r.scale = 2
            if let img = r.uiImage, let jpg = img.jpegData(compressionQuality: 0.95) {
                try? jpg.write(to: dir.appending(path: String(format: "f%05d.jpg", f)))
            }
        }
        report("Fatto\n\(dir.path)")
        print("AD HEADER -> \(dir.path)")
    }

    // MARK: - Post per la pagina Facebook

    /// `-postSquare YES`: i post quadrati (1080×1080) invece che 4:5.
    private var square: Bool { UserDefaults.standard.bool(forKey: "postSquare") }
    private var postH: CGFloat { square ? 360 : 450 }

    /// Un fotogramma fermo di un'isola, assestato, con la telecamera sull'isola intera.
    private func still(_ w: World, sky: Sky, hour: Double, drop: CGFloat = 0.1) -> (WorldScene, CGImage?) {
        var s = shot(w, sky: sky, hour: hour)
        (s.camPos, s.camScale) = framing(w, sky: sky, hour: hour, drop: drop)
        warm(&s)
        return (s.scene, render(&s))
    }

    private func sim(_ show: Showcase) async -> World {
        let h = show.habit
        _ = Island.order(seed: h.seed)
        return await Task.detached(priority: .userInitiated) { Sim.run(h) }.value
    }

    /// Salva una vista come PNG a 1080 di larghezza.
    private func save<V: View>(_ v: V, _ name: String, in dir: URL, height: CGFloat? = nil) {
        let height = height ?? postH
        let r = ImageRenderer(content: v.frame(width: 360, height: height).clipped())
        r.scale = 3
        if let png = r.uiImage?.pngData() { try? png.write(to: dir.appending(path: name)) }
    }

    /// L'isola che riempie un post 4:5: la scena è 9:16, la spostiamo perché l'isola stia nel riquadro.
    /// `center`: dove mettere il centro dell'isola nel riquadro, da 0 (in alto) a 1 (in basso).
    private func isleBack(_ scene: WorldScene, _ img: CGImage?, zoom: CGFloat = 1.1, center: CGFloat = 0.6, height: CGFloat? = nil,
                          rain: Double = 0) -> some View {
        let height = height ?? postH
        return compose(scene, img, t: 1, zoom: zoom, focus: CGPoint(x: 0.5, y: 0.55), rain: rain) { EmptyView() }
            .frame(width: 360, height: 640)
            // L'isola sta a circa 310 punti su 640; lo zoom la sposta intorno al fuoco (352), e il riquadro taglia al centro.
            .offset(y: height * center - (352 + (310 - 352) * zoom) + (640 - height) / 2)
            .frame(width: 360, height: height, alignment: .center)
            .clipped()
    }

    private func brandTag() -> some View {
        HStack(spacing: 6) {
            IsleMark(size: 22)
            Text("Isle").font(.system(size: 18, weight: .heavy, design: .rounded)).foregroundStyle(.white)
        }
        .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.4), radius: 6, y: 2)
    }

    func runPosts(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: square ? "posts-square" : "posts")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        report("Simulo i mondi…")
        let forest = await sim(.sunny), magic = await sim(.magic), arctic = await sim(.arctic)
        let savanna = await sim(.savanna), prehistoric = await sim(.prehistoric), zen = await sim(.zen), farm = await sim(.farm)
        let rainbow = await sim(.rainbow)

        // Prova: l'isola intera, per misurare dove sta.
        if UserDefaults.standard.bool(forKey: "postProbe") {
            let (s, img) = still(zen, sky: Showcase.zen.sky, hour: Showcase.zen.hour)
            save(compose(s, img, t: 1, zoom: 1, focus: CGPoint(x: 0.5, y: 0.55)) { EmptyView() }, "probe-zen.png", in: dir, height: 640)
            let (s2, img2) = still(forest, sky: Showcase.sunny.sky, hour: Showcase.sunny.hour)
            save(compose(s2, img2, t: 1, zoom: 1, focus: CGPoint(x: 0.5, y: 0.55)) { EmptyView() }, "probe-forest.png", in: dir, height: 640)
            report("probe"); return
        }

        // 1. Meet Isle.
        report("Post 1…")
        do {
            let (s, img) = still(forest, sky: Showcase.sunny.sky, hour: Showcase.sunny.hour)
            save(ZStack(alignment: .top) {
                isleBack(s, img, zoom: 1.0, center: 0.66)
                VStack(spacing: 8) {
                    brandTag()
                    headline("Your habits,\ngrown into an island.", size: square ? 26 : 30)
                }
                .padding(.top, 34)
            }, "01-meet-isle.png", in: dir)
        }

        // 2. Come funziona, 3 slide.
        report("Post 2…")
        do {
            let (s, img) = still(magic, sky: Showcase.magic.sky, hour: Showcase.magic.hour)
            let guestSp = animalByID["rabbit"] ?? animalByID[magic.residents.first!.species]!
            let guest = Resident(id: "post", species: guestSp.id, name: "Luna", trait: .sleepy, arrived: Date(), homeX: 0, homeY: 0)
            let light = speciesByID["lighttree"]!
            let slides: [(String, String, AnyView)] = [
                ("1", "Check in every day", AnyView(questionCard(t: 0))),
                ("2", "Every check-in = a seed 🌱", AnyView(seedSheet(t: D.sheetIn + 0.8, plantSp: light).scaleEffect(square ? 0.8 : 1, anchor: .bottom).frame(width: 360, height: postH, alignment: .bottom))),
                ("3", "Animals move in 🦊", AnyView(animalCard(guest: guest, sp: guestSp))),
            ]
            for (i, slide) in slides.enumerated() {
                save(ZStack(alignment: .top) {
                    isleBack(s, img, zoom: 1.0, center: 0.52)
                    VStack(spacing: 4) {
                        Text(slide.0).font(.system(size: 46, weight: .black, design: .rounded)).foregroundStyle(Theme.gold)
                            .shadow(color: .black.opacity(0.3), radius: 6, y: 2)
                        headline(slide.1, size: 26)
                    }
                    .padding(.top, 26)
                    VStack { Spacer(); if i != 1 { slide.2 } }
                        .padding(.horizontal, 16).padding(.bottom, 22)
                        .frame(width: 360, height: postH)
                    if i == 1 { slide.2 }
                }, "02-how-it-works-\(i + 1).png", in: dir)
            }
        }

        // 3. I sei mondi, una slide per mondo.
        report("Post 3…")
        let worlds: [(Showcase, World, String, String)] = [
            (.sunny, forest, "Forest", "Oaks, cherry trees, deer and fireflies"),
            (.arctic, arctic, "Arctic", "Snow, auroras, seals and polar bears"),
            (.savanna, savanna, "Savanna", "Acacias, baobabs, zebras and lions"),
            (.prehistoric, prehistoric, "Prehistoric", "Giant ferns, amber and baby dinosaurs"),
            (.zen, zen, "Zen garden", "Koi, lanterns and red pandas"),
            (.farm, farm, "Farm", "Orchards, harvests and a golden hen"),
        ]
        var thumbs: [(String, CGImage?, WorldScene)] = []
        for (i, w) in worlds.enumerated() {
            let (s, img) = still(w.1, sky: w.0.sky, hour: w.0.hour)
            thumbs.append((w.2, img, s))
            save(ZStack(alignment: .top) {
                isleBack(s, img, zoom: 1.0, center: 0.66)
                VStack(spacing: 6) {
                    Text("\(i + 1)/6").font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 10).padding(.vertical, 4).background(Capsule().fill(.black.opacity(0.25)))
                    headline(w.2, size: square ? 32 : 36)
                    Text(w.3).font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.45), radius: 5, y: 2)
                }
                .padding(.top, 28)
            }, "03-worlds-\(i + 1).png", in: dir)
        }

        // 4. Leggenda della settimana: la volpe a nove code.
        report("Post 4…")
        do {
            let (s, img) = still(magic, sky: Showcase.magic.sky, hour: Showcase.magic.hour)
            let fox = animalByID["ninetail"]!
            save(ZStack(alignment: .top) {
                isleBack(s, img, zoom: 1.0, center: 0.3)
                Color(hex: 0x120E2A, opacity: 0.5)
                VStack(spacing: 10) {
                    Text("LEGEND SPOTLIGHT").font(.system(size: 14, weight: .heavy, design: .rounded)).tracking(2).foregroundStyle(Theme.gold)
                    Image(uiImage: AnimalArt.portrait(fox, scale: 6)).resizable().scaledToFit().frame(height: square ? 120 : 190)
                        .shadow(color: Color(hex: 0xFFD27A).opacity(0.6), radius: 24)
                    headline(fox.name, size: 32)
                    RarityBadge(rarity: .legendary)
                    Text("“\(fox.blurb)”").font(.system(size: 17, weight: .medium, design: .serif)).italic()
                        .foregroundStyle(.white).multilineTextAlignment(.center).padding(.horizontal, 30)
                    Text("Lured by stone lanterns 🏮").font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .padding(.top, 30)
            }, "04-legend-nine-tailed-fox.png", in: dir)
        }

        // 5. Quale mondo sceglieresti?
        report("Post 5…")
        save(ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0x8FD3E6), Color(hex: 0xE9F6F2)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 10) {
                Text("Which world would\nyou pick? 👇").font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink).multilineTextAlignment(.center).padding(.top, 22)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Array(thumbs.enumerated()), id: \.offset) { i, th in
                        ZStack(alignment: .topLeading) {
                            self.compose(th.2, th.1, t: 1, zoom: 1.5, focus: CGPoint(x: 0.5, y: 0.55)) { EmptyView() }
                                .frame(width: 360, height: 640).scaleEffect(self.square ? 0.26 : 0.31).frame(width: 108, height: self.square ? 112 : 150).clipped()
                            Text("\(i + 1)").font(.system(size: 16, weight: .black, design: .rounded)).foregroundStyle(.white)
                                .frame(width: 26, height: 26).background(Circle().fill(Theme.ink.opacity(0.75))).padding(6)
                        }
                        .overlay(alignment: .bottom) {
                            Text(th.0).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(.white)
                                .padding(.vertical, 4).frame(maxWidth: .infinity).background(Theme.ink.opacity(0.45))
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                .padding(.horizontal, 14)
                Text("Tell us in the comments").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(Theme.ink.opacity(0.6))
            }
        }, "05-which-world.png", in: dir)

        // 6. Tempesta e arcobaleno.
        report("Post 6…")
        do {
            var stormy = forest
            stormy.storm = 4; stormy.wither = 0.38; stormy.weather = .rain
            let (s1, i1) = still(stormy, sky: .thunder, hour: 16)
            let (s2, i2) = still(rainbow, sky: Showcase.rainbow.sky, hour: Showcase.rainbow.hour)
            let half: (WorldScene, CGImage?, String, Bool) -> AnyView = { sc, im, label, rain in
                AnyView(ZStack(alignment: .top) {
                    self.isleBack(sc, im, zoom: 1.0, center: 0.62, height: self.postH / 2, rain: rain ? 1 : 0)
                    self.headline(label, size: 24).padding(.top, 12)
                })
            }
            save(VStack(spacing: 0) {
                half(s1, i1, "Skip your habit… ⛈️", true)
                half(s2, i2, "…show up, and it blooms 🌈", false)
            }, "06-storm-and-rainbow.png", in: dir)
        }

        // 7. Sfondo per il telefono: l'artico con l'aurora, 9:16.
        report("Post 7…")
        do {
            let (s, img) = still(arctic, sky: Showcase.arctic.sky, hour: Showcase.arctic.hour, drop: 0.02)
            save(ZStack(alignment: .bottom) {
                compose(s, img, t: 1, zoom: 1.55, focus: CGPoint(x: 0.5, y: 0.5)) { EmptyView() }
                brandTag().opacity(0.85).padding(.bottom, 30)
            }, "07-wallpaper-aurora.png", in: dir, height: 640)
        }

        // 8. Il consiglio con la scienza dietro.
        report("Post 8…")
        do {
            let (s, img) = still(zen, sky: Showcase.zen.sky, hour: Showcase.zen.hour)
            save(VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: square ? 7 : 12) {
                    Text("HABIT TIP").font(.system(size: 13, weight: .heavy, design: .rounded)).tracking(2).foregroundStyle(Theme.deep)
                    Text("Decide **when** and **where** you'll do it.")
                        .font(.system(size: square ? 21 : 26, weight: .bold, design: .serif)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Across 94 studies, people who planned the exact moment of a new habit were far more likely to actually do it.")
                        .font(.system(size: square ? 12.5 : 14)).foregroundStyle(Theme.ink.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Try: “After dinner, I'll read 10 pages on the couch.”")
                        .font(.system(size: square ? 12.5 : 14, weight: .semibold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(square ? 8 : 10).background(RoundedRectangle(cornerRadius: 12).fill(.white))
                    Text("Gollwitzer & Sheeran, 2006").font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 22).padding(.top, square ? 18 : 26)
                .frame(width: 360, height: postH * 0.67, alignment: .topLeading)
                .background(Color(hex: 0xF6F1E7))
                isleBack(s, img, zoom: 1.0, center: 0.75, height: postH * 0.33)
            }, "08-habit-tip.png", in: dir)
        }

        report("Fatto: post in\n\(dir.path)")
    }

    // MARK: - Demo dell'app: un'isola curata, l'interfaccia vera, un dito che tocca

    /// `-adHabit gym`: la stessa demo con la palestra invece della lettura.
    private var gym: Bool { UserDefaults.standard.string(forKey: "adHabit") == "gym" }
    /// `-adHabit takeout`: un'abitudine da smettere, con la domanda della sera e il dito su "No" (per i cartoni).
    private var takeout: Bool { UserDefaults.standard.string(forKey: "adHabit") == "takeout" }
    /// `-adNoCaption YES`: la demo senza le didascalie dei passi, da mettere nel telefono dei cartoni.
    private var noCaption: Bool { UserDefaults.standard.bool(forKey: "adNoCaption") }

    private enum D {
        static let tapDone = 1.15, cardSwap = 1.4, tapPlant = 2.15, sheetIn = 2.4, tapCard = 3.25
        static let sheetOut = 3.5, tapTile = 4.3, toast = 4.75, arrive = 5.8, banner = 6.3
        static let tapAnimal = 9.0, cardIn = 9.15, end = 11.4, total = 13.6
    }

    func runDemo(show name: String, _ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-demo-\(name)\(gym ? "-gym" : takeout ? "-takeout" : "")\(noCaption ? "-clean" : "")")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let show: Showcase = name == "aurora" ? .arctic : .magic
        let plantID = name == "aurora" ? "icecastle" : "lighttree"

        report("Preparo l'isola…")
        var h = show.habit
        h.title = "Reading"
        _ = Island.order(seed: h.seed)
        let t0 = Clock.now
        let base = h
        let w0 = await Task.detached(priority: .userInitiated) { Sim.run(base, until: t0) }.value

        // Una casella libera davanti, sul sentiero: lì si pianta il seme.
        let taken = Set(w0.elements.map(\.tile))
        let candidates = [TileKey(x: 4, y: 4), TileKey(x: 3, y: 3), TileKey(x: 5, y: 5), TileKey(x: 4, y: 5), TileKey(x: 5, y: 4),
                          TileKey(x: 3, y: 4), TileKey(x: 4, y: 3), TileKey(x: 2, y: 2), TileKey(x: 6, y: 6)]
        let tile = candidates.first { w0.tiles[$0] != nil && !taken.contains($0) } ?? TileKey(x: 4, y: 4)
        h.placements.append(Placement(id: "demo-plant", species: plantID, rare: true, x: tile.x, y: tile.y, at: t0.addingTimeInterval(300)))
        let planted = h
        let w1 = await Task.detached(priority: .userInitiated) { Sim.run(planted, until: t0.addingTimeInterval(600)) }.value

        // Un ospite nuovo, che arriva camminando: una copia di un animale con il nome.
        let named = w1.residents.filter { animalByID[$0.species]?.named == true }
        let pick = named.first { ["fox", "deer", "rabbit", "squirrel", "hedgehog", "owl", "arcticfox", "seal", "fawn"].contains($0.species) } ?? named.first ?? w1.residents[0]
        let guest = Resident(id: "demo-guest", species: pick.species, name: name == "aurora" ? "Snowball" : "Luna", trait: pick.trait,
                             arrived: t0.addingTimeInterval(900), homeID: pick.homeID, homeX: pick.homeX, homeY: pick.homeY, lure: pick.lure)
        var w2 = w1
        w2.residents.append(guest)
        w2.now = t0.addingTimeInterval(1000)
        let sp = animalByID[guest.species]!
        let plantSp = speciesByID[plantID]!

        _ = Textures.pack(WorldScene.wantedTextures(for: w2))
        // Dove l'app mette davvero la pianta: lì si accende la casella e lì tocca il dito.
        let probe = WorldScene.makeShowcase(size: size, sky: show.sky, hour: show.hour)
        probe.apply(w1, animated: false)
        func find<N: SKNode>(_ root: SKNode, _ type: N.Type, _ ok: (N) -> Bool) -> N? {
            for c in root.children {
                if let n = c as? N, ok(n) { return n }
                if let n = find(c, type, ok) { return n }
            }
            return nil
        }
        let plantPoint: CGPoint = {
            // Le piante stanno nel punto del loro elemento, non nell'angolo della casella.
            if let e = w1.elements.first(where: { $0.id == "demo-plant" }) { return Iso.point(e.x, e.y) }
            guard let n = find(probe, ElementNode.self, { $0.el.id == "demo-plant" }) else { return Iso.point(Double(tile.x), Double(tile.y)) }
            return n.parent.map { probe.convert(n.position, from: $0) } ?? n.position
        }()
        var isle = shot(w0, sky: show.sky, hour: show.hour)
        (isle.camPos, isle.camScale) = framing(w0, sky: show.sky, hour: show.hour, drop: 0.1)
        isle.scene.apply(w0, animated: false)
        warm(&isle)

        let limit = UserDefaults.standard.integer(forKey: "adFrames")
        let count = limit > 0 ? limit : Int(D.total * fps)
        var stage = 0
        cue("music", 0, ["file": "Music/forest.m4a", "volume": 0.4])
        cue("sfx", D.tapDone, ["file": "Sounds/done.m4a", "volume": 0.6])
        cue("sfx", D.tapPlant, ["file": "Sounds/pick-1.m4a", "volume": 0.5])
        cue("sfx", D.tapCard, ["file": "Sounds/pick-3.m4a", "volume": 0.5])
        cue("sfx", D.tapTile, ["file": "Sounds/seed-land.m4a", "volume": 0.6])
        cue("sfx", D.tapTile + 0.12, ["file": "Sounds/seed-grow.m4a", "volume": 0.5])
        cue("sfx", D.toast, ["file": "Sounds/rare.m4a", "volume": 0.5])
        cue("sfx", D.arrive, ["file": "Sounds/fox-in.m4a", "volume": 0.6])
        cue("sfx", D.arrive + 1.0, ["file": "Sounds/v-\(guest.species).m4a", "volume": 0.7])
        cue("sfx", D.cardIn + 0.1, ["file": "Sounds/v-\(guest.species).m4a", "volume": 0.7])
        cue("sfx", D.end, ["file": "Sounds/title.m4a", "volume": 0.8])

        var animalAt = CGPoint(x: size.width / 2, y: size.height * 0.5)
        for i in 0..<count {
            let t = Double(i) / fps
            if stage == 0 && t >= D.tapTile { stage = 1; isle.scene.apply(w1, animated: true) }
            if stage == 1 && t >= D.arrive { stage = 2; isle.scene.apply(w2, animated: true) }

            isle.clock += 1 / fps
            let img = render(&isle)
            /// Dove cade un punto della scena, prima dello zoom.
            func raw(_ p: CGPoint) -> CGPoint {
                let k = isle.scene.cam.xScale, c = isle.scene.cam.position
                return CGPoint(x: (p.x - c.x) / k + size.width / 2, y: size.height / 2 - (p.y - c.y) / k)
            }
            // Lo zoom: l'isola grande, poi sulla casella del seme, poi sull'animale che arriva.
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let tileRaw = raw(plantPoint)
            let onTile = ease((t - D.sheetOut) / 0.6) * (1 - ease((t - D.arrive + 0.4) / 0.8))
            let onAnimal = ease((t - D.arrive + 0.4) / 0.8)
            let zoom: CGFloat = 1.22 + 0.5 * onTile + 0.2 * onAnimal
            let focus = CGPoint(x: center.x + (tileRaw.x - center.x) * onTile, y: center.y + (tileRaw.y - center.y) * onTile)
            func screen(_ p: CGPoint) -> CGPoint {
                let s = raw(p)
                return CGPoint(x: focus.x + (s.x - focus.x) * zoom, y: focus.y + (s.y - focus.y) * zoom)
            }
            let tileAt = screen(plantPoint)
            let tileScale = zoom / isle.scene.cam.xScale
            if t < D.tapAnimal, let n = find(isle.scene, AnimalNode.self, { $0.info.id == "demo-guest" }) {
                let p = n.parent.map { isle.scene.convert(n.position, from: $0) } ?? n.position
                animalAt = screen(CGPoint(x: p.x, y: p.y + 10))
            }
            let counts = (plants: w2.elements.filter { if case .plant = $0.kind { return true } else { return false } }.count,
                          animals: (t >= D.arrive ? w2 : w1).residents.count)

            let frame = ZStack(alignment: .top) {
                compose(isle.scene, img, t: t, zoom: zoom, focus: CGPoint(x: focus.x / size.width, y: focus.y / size.height),
                        dim: t >= D.end, dimFrom: D.end) { EmptyView() }
                if t < D.end {
                    demoChrome(t: t, plants: counts.plants, animals: counts.animals, skyName: show.sky.name, tileAt: tileAt, tileScale: tileScale,
                               plantSp: plantSp, guest: guest, sp: sp, animalAt: animalAt)
                } else {
                    endCard(t: t, from: D.end)
                }
            }

            autoreleasepool {
                let r = ImageRenderer(content: frame.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                if let jpg = r.uiImage?.jpegData(compressionQuality: 0.93) {
                    try? jpg.write(to: dir.appending(path: String(format: "%05d.jpg", i)))
                }
            }
            if i % 15 == 0 { report("Fotogrammi \(i)/\(count)"); await Task.yield() }
        }
        if let data = try? JSONSerialization.data(withJSONObject: ["fps": fps, "frames": count, "cues": cues], options: .prettyPrinted) {
            try? data.write(to: dir.appending(path: "cues.json"))
        }
        report("Fatto: \(count) fotogrammi\n\(dir.path)")
    }

    /// L'interfaccia dell'isola come nell'app, più le didascalie dei passi e il dito.
    @ViewBuilder private func demoChrome(t: Double, plants: Int, animals: Int, skyName: String, tileAt: CGPoint, tileScale: CGFloat,
                                         plantSp: Species, guest: Resident, sp: AnimalSpecies, animalAt: CGPoint) -> some View {
        let W = size.width, Hh = size.height
        ZStack(alignment: .top) {
            // Didascalia del passo, in alto.
            if !noCaption { Group {
                if t < D.cardSwap { stepCaption(gym ? "Worked out? Tap Done 💪" : "Read today? Tap Done 📖", t: t, from: 0.15) }
                else if t < D.sheetOut { stepCaption("Every check-in = a seed 🌱", t: t, from: D.cardSwap) }
                else if t < D.arrive { stepCaption("Plant it on your island ✨", t: t, from: D.sheetOut) }
                else if t < D.cardIn { stepCaption("Animals move in 🦊", t: t, from: D.arrive) }
                else { stepCaption("Each one has a name & a story 💛", t: t, from: D.cardIn) }
            }
            .padding(.top, 62) }

            // La casella accesa dove piantare.
            if t >= D.sheetOut && t < D.tapTile + 0.2 {
                let pulse = 0.55 + 0.45 * sin((t - D.sheetOut) * 7)
                Diamond()
                    .stroke(.white.opacity(0.95), lineWidth: 2)
                    .background(Diamond().fill(.white.opacity(0.25 * pulse)))
                    .frame(width: 64 * tileScale, height: 32 * tileScale)
                    .position(tileAt)
            }

            // Scintille dove spunta la pianta.
            if t >= D.tapTile && t < D.tapTile + 1.0 {
                sparkles(t: t - D.tapTile).position(tileAt)
            }

            // In basso: la domanda, poi il seme, poi dove piantarlo.
            VStack {
                Spacer()
                if t < D.cardSwap {
                    questionCard(t: t)
                } else if t < D.sheetIn + 0.05 {
                    plantButton(t: t)
                } else if t >= D.sheetOut && t < D.tapTile {
                    whereCard(plantSp: plantSp)
                } else if t >= D.toast && t < D.arrive {
                    toast("✨ Rare \(plantSp.displayName(rare: true))!", t: t, from: D.toast)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 26)
            .frame(width: W, height: Hh)

            // Il foglio dei semi.
            if t >= D.sheetIn && t < D.sheetOut + 0.3 {
                seedSheet(t: t, plantSp: plantSp)
            }

            // L'avviso dell'arrivo, come in cima all'isola.
            if t >= D.banner && t < D.cardIn {
                HStack(spacing: 10) {
                    Image(systemName: "leaf.fill").foregroundStyle(Theme.green)
                    Text("\(guest.name) arrived, a \(sp.name).").font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .surface(18)
                .padding(.horizontal, 16)
                .padding(.top, 150)
                .opacity(min(1, (t - D.banner) / 0.2))
                .offset(y: (1 - spring((t - D.banner) / 0.5)) * -20)
            }

            // La scheda dell'animale.
            if t >= D.cardIn {
                VStack { Spacer(); animalCard(guest: guest, sp: sp) }
                    .padding(.horizontal, 14).padding(.bottom, 24)
                    .frame(width: W, height: Hh)
                    .offset(y: (1 - spring((t - D.cardIn) / 0.55)) * 260)
            }

            // Il dito.
            ForEach([(D.tapDone, takeout ? CGPoint(x: W / 2, y: Hh - 150) : CGPoint(x: W - 70, y: Hh - 56)), (D.tapPlant, CGPoint(x: W / 2, y: Hh - 56)),
                     (D.tapCard, CGPoint(x: W * 0.29, y: Hh - 175)), (D.tapTile, tileAt), (D.tapAnimal, animalAt)], id: \.0) { tap in
                self.finger(t: t, at: tap.0, point: tap.1)
            }
        }
        .frame(width: W, height: Hh, alignment: .top)
    }

    private func sparkles(t: Double) -> some View {
        let p = min(1, t / 1.0)
        return ZStack {
            ForEach(0..<16, id: \.self) { k in
                let a = Double(k) / 16 * 2 * .pi + Double(k % 3) * 0.2
                let r = 14 + 70 * self.ease(p) * (0.7 + 0.3 * Double(k % 4) / 3)
                Image(systemName: "sparkle")
                    .font(.system(size: CGFloat(10 + (k % 3) * 4), weight: .bold))
                    .foregroundStyle(k % 2 == 0 ? Theme.gold : .white)
                    .offset(x: cos(a) * r, y: sin(a) * r * 0.75 - 30 * p)
                    .opacity(1 - p)
            }
            Circle().stroke(.white.opacity(0.9 * (1 - p)), lineWidth: 3)
                .frame(width: 30 + 120 * ease(p), height: (30 + 120 * ease(p)) * 0.6)
        }
    }

    private func stepCaption(_ s: String, t: Double, from: Double) -> some View {
        let p = spring((t - from) / 0.4)
        return headline(s, size: 25)
            .scaleEffect(0.9 + 0.1 * p)
            .opacity(min(1, (t - from) / 0.15))
            .padding(.horizontal, 16)
    }

    private func finger(t: Double, at: Double, point: CGPoint) -> some View {
        let dt = t - at
        let visible = dt > -0.3 && dt < 0.45
        let press = dt >= 0 && dt < 0.12
        return ZStack {
            if dt >= 0 && dt < 0.45 {
                Circle().stroke(.white.opacity(0.8 * (1 - dt / 0.45)), lineWidth: 2.5)
                    .frame(width: 34 + 50 * dt / 0.45, height: 34 + 50 * dt / 0.45)
            }
            Circle().fill(.white.opacity(0.55)).frame(width: 34, height: 34)
                .overlay(Circle().stroke(.black.opacity(0.15), lineWidth: 1))
                .scaleEffect(press ? 0.8 : 1)
        }
        .opacity(visible ? min(1, (dt + 0.3) / 0.15) * (dt > 0.25 ? max(0, 1 - (dt - 0.25) / 0.2) : 1) : 0)
        .position(point)
    }

    @ViewBuilder private func questionCard(t: Double) -> some View {
        if takeout { quitCard(t: t) } else { buildCard(t: t) }
    }

    /// La domanda della sera di un'abitudine da smettere, come in WorldView.mainAction.
    private func quitCard(t: Double) -> some View {
        let pressed = t >= D.tapDone && t < D.tapDone + 0.12
        return Card {
            VStack(spacing: 12) {
                Text("Did you order takeout today?").font(.cozy(21, .bold)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                Text("No")
                    .font(.cozy(17, .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(AccentFill().clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.75), lineWidth: 1.5))
                    .shadow(color: Color(hex: 0x7A5CFF).opacity(0.35), radius: 12, y: 6)
                    .scaleEffect(pressed ? 0.97 : 1)
                Text("Yes")
                    .font(.cozy(16, .semibold)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .surface()
            }
        }
    }

    private func buildCard(t: Double) -> some View {
        let pressed = t >= D.tapDone && t < D.tapDone + 0.12
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(gym ? "Did you work out today?" : "Did you read today?").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
                Label("Bonus seed in 3 days", systemImage: "sparkles").font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.gold.mix(with: Theme.ink, by: 0.25))
            }
            Spacer(minLength: 0)
            Label("Done", systemImage: "checkmark")
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(AccentFill().clipShape(Capsule()))
                .overlay(Capsule().stroke(.white.opacity(0.75), lineWidth: 1))
                .shadow(color: Color(hex: 0x7A5CFF).opacity(0.3), radius: 8, y: 4)
                .scaleEffect(pressed ? 0.92 : 1)
        }
        .padding(.leading, 18).padding(.trailing, 8).padding(.vertical, 9)
        .surface(18)
    }

    private func plantButton(t: Double) -> some View {
        let p = spring((t - D.cardSwap) / 0.45)
        let pressed = t >= D.tapPlant && t < D.tapPlant + 0.12
        return VStack(spacing: 10) {
            Text(takeout ? "A good day! The island grows." : "Done! The island grows.").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ink)
                .padding(.horizontal, 12).padding(.vertical, 6).surface(12)
            HStack(spacing: 8) {
                Image(uiImage: Thumbs.seed).resizable().scaledToFit().frame(width: 20, height: 20)
                Text("Plant your seed").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(AccentFill().clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)))
            .scaleEffect(pressed ? 0.95 : 1)
        }
        .scaleEffect(0.9 + 0.1 * p).opacity(min(1, p * 1.5))
    }

    private func seedSheet(t: Double, plantSp: Species) -> some View {
        let inP = spring((t - D.sheetIn) / 0.5)
        let outP = ease((t - D.sheetOut) / 0.3)
        let picked = t >= D.tapCard
        let other = speciesByID[plantSp.id == "lighttree" ? "wisteria" : "snowfir"] ?? plantSp
        return VStack(alignment: .leading, spacing: 10) {
            Capsule().fill(Theme.muted.opacity(0.4)).frame(width: 40, height: 5).frame(maxWidth: .infinity)
            Text("What will you plant?").font(.system(size: 24, weight: .bold)).foregroundStyle(Theme.ink)
            Text("You have a seed. Pick what grows.").font(.system(size: 14)).foregroundStyle(Theme.muted)
            HStack(spacing: 12) {
                seedCard(plantSp, rare: true, highlight: picked)
                seedCard(other, rare: false, highlight: false)
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Theme.cream))
        .frame(width: size.width, height: size.height, alignment: .bottom)
        .offset(y: (1 - inP) * 340 + outP * 340)
    }

    private func seedCard(_ s: Species, rare: Bool, highlight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(uiImage: Thumbs.plant(s.id, rare: rare)).resizable().scaledToFit()
                .frame(height: 74).frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color(hex: 0xE8EFE6)))
            Text(s.displayName(rare: rare)).font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            RarityBadge(rarity: s.rarity, compact: true)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(highlight ? Theme.gold : .clear, lineWidth: 3))
        .scaleEffect(highlight ? 0.97 : 1)
    }

    private func whereCard(plantSp: Species) -> some View {
        HStack(spacing: 12) {
            Image(uiImage: Thumbs.plant(plantSp.id, rare: true)).resizable().scaledToFit().frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Where do you want to plant it?").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
                Text("Tap a lit tile.").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(14).surface(20)
    }

    private func animalCard(guest: Resident, sp: AnimalSpecies) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    Image(uiImage: Thumbs.animal(sp, known: true)).resizable().scaledToFit().frame(width: 64, height: 64)
                        .background(Theme.cream, in: Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text(guest.name).font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.ink)
                        HStack(spacing: 6) {
                            Chip(text: sp.name, color: Theme.deep)
                            Chip(text: guest.trait.label(feminine: sp.feminine), color: Theme.peach)
                        }
                    }
                }
                Label("Just arrived", systemImage: "eye.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.deep)
                Text(sp.blurb).font(.system(size: 15)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Terza ad: "Normal habit tracker vs. mine"

    func runVs(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-vs")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        report("Simulo l'artico…")
        let base = baseHabit(id: "ad-vs", title: "Read", land: .arctic)
        let h = await growthHabit(base, show: .arctic, late: [64.55])
        var days: [Int: World] = [:]
        for d in 1...72 { days[d] = await world(h, day: Double(d) + 0.45) }
        let heroWorld = await world(h, day: 64.6)

        var wanted: [(String, () -> ArtImage)] = []
        for d in 1...72 { wanted += WorldScene.wantedTextures(for: days[d]!) }
        wanted += WorldScene.wantedTextures(for: heroWorld)
        _ = Textures.pack(wanted)
        func clockTo(_ w: World) { Clock.offset = w.now.timeIntervalSinceNow }
        defer { Clock.offset = 0 }

        let sky = Sky.aurora, hour = 23.5
        clockTo(days[1]!)
        var isle = shot(days[1]!, sky: sky, hour: hour)
        let near = framing(days[6]!, sky: sky, hour: hour, drop: 0.08)
        let far = framing(days[72]!, sky: sky, hour: hour)
        isle.scene.apply(days[1]!, animated: false)
        (isle.camPos, isle.camScale) = near
        warm(&isle)

        let limit = UserDefaults.standard.integer(forKey: "adFrames")
        let count = limit > 0 ? limit : Int(VsCut.total * fps)
        var shownDay = 1
        var heroDone = false
        var lastTicks = 0

        cue("music", 0, ["file": "Music/arctic.m4a", "volume": 0.42])
        cue("sfx", VsCut.splitEnd, ["file": "Sounds/cloud-2.m4a", "volume": 0.6, "length": 1.2, "fade": 0.5])
        cue("sfx", VsCut.hero, ["file": "Sounds/seed-land.m4a", "volume": 0.55])
        cue("sfx", VsCut.hero + 0.2, ["file": "Sounds/rare.m4a", "volume": 0.5])
        cue("sfx", VsCut.animals + 0.3, ["file": "Sounds/fox-in.m4a", "volume": 0.6])
        cue("sfx", VsCut.animals + 0.9, ["file": "Sounds/v-seal.m4a", "volume": 0.7])
        cue("sfx", VsCut.animals + 1.7, ["file": "Sounds/v-arcticfox.m4a", "volume": 0.6])
        cue("sfx", VsCut.animals + 2.5, ["file": "Sounds/v-polarbear.m4a", "volume": 0.6])
        cue("sfx", VsCut.end, ["file": "Sounds/title.m4a", "volume": 0.8])

        for i in 0..<count {
            let t = Double(i) / fps
            let ticks = min(VsCut.ticks, max(0, Int((t - VsCut.firstTick) / VsCut.tickGap) + 1))
            if ticks > lastTicks {
                // Sopra un clic spento, sotto una nota che sale.
                cue("sfx", t, ["file": "Sounds/pick-0.m4a", "volume": 0.3])
                cue("sfx", t + 0.02, ["file": "Sounds/step-\(min(16, 1 + ticks * 15 / VsCut.ticks)).m4a", "volume": 0.45])
                lastTicks = ticks
            }

            // L'isola segue le spunte: 21 spunte, 60 giorni.
            var target = shownDay
            if t < VsCut.splitEnd {
                target = max(1, min(60, 1 + ticks * 59 / VsCut.ticks))
            } else if t >= VsCut.animals && t < VsCut.end {
                target = 65 + Int((t - VsCut.animals) / (VsCut.end - VsCut.animals) * 7)
            }
            if t >= VsCut.hero && !heroDone {
                heroDone = true
                clockTo(heroWorld)
                isle.scene.apply(heroWorld, animated: true)
            }
            if target != shownDay && target <= 72 {
                shownDay = target
                clockTo(days[target]!)
                isle.scene.apply(days[target]!, animated: true)
            }

            let zp = ease(t / (VsCut.splitEnd + 0.4))
            isle.camPos = CGPoint(x: near.0.x + (far.0.x - near.0.x) * zp, y: near.0.y + (far.0.y - near.0.y) * zp)
            isle.camScale = near.1 * pow(far.1 / near.1, zp)
            isle.clock += 1 / fps
            let img = render(&isle)

            // Lo schermo diviso si chiude e l'isola prende tutto.
            let open = ease((t - VsCut.splitEnd) / (VsCut.splitGone - VsCut.splitEnd))
            let split: CGFloat = 300 * (1 - open)
            let zoom: CGFloat = t < VsCut.animals ? 1 : 1 + 0.3 * ease((t - VsCut.animals) / 2.6)
            let frame = vsFrame(isle.scene, img, t: t, split: split, open: open, zoom: zoom, ticks: ticks, day: shownDay)

            autoreleasepool {
                let r = ImageRenderer(content: frame.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                if let jpg = r.uiImage?.jpegData(compressionQuality: 0.93) {
                    try? jpg.write(to: dir.appending(path: String(format: "%05d.jpg", i)))
                }
            }
            if i % 15 == 0 {
                report("Fotogrammi \(i)/\(count)")
                await Task.yield()
            }
        }
        if let data = try? JSONSerialization.data(withJSONObject: ["fps": fps, "frames": count, "cues": cues], options: .prettyPrinted) {
            try? data.write(to: dir.appending(path: "cues.json"))
        }
        report("Fatto: \(count) fotogrammi\n\(dir.path)")
    }

    private func vsFrame(_ scene: WorldScene, _ img: CGImage?, t: Double, split: CGFloat, open: Double,
                         zoom: CGFloat, ticks: Int, day: Int) -> some View {
        // Nella metà di sotto l'isola è più piccola e scesa al centro della sua metà.
        let s = 0.92 + 0.08 * open
        let dy = 140 * (1 - open)
        return ZStack(alignment: .top) {
            ZStack {
                SkyView(scene: scene, time: 5000 + t)
                if let img {
                    Image(uiImage: UIImage(cgImage: img, scale: skScale, orientation: .up))
                        .resizable()
                        .colorMultiply(Color(uiColor: scene.light.color))
                        .scaleEffect(s * zoom, anchor: UnitPoint(x: 0.5, y: 0.52))
                        .offset(y: dy)
                }
                LinearGradient(stops: [.init(color: Color(hex: 0x0E2236, opacity: 0.38), location: 0),
                                       .init(color: .clear, location: 0.36),
                                       .init(color: .clear, location: 0.7),
                                       .init(color: Color(hex: 0x0E2236, opacity: 0.3), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                if t >= VsCut.end { Color(hex: 0x0E2236, opacity: 0.38 * ease((t - VsCut.end) / 0.5)) }
            }
            .frame(width: size.width, height: size.height)
            .mask(alignment: .top) {
                Rectangle().padding(.top, split)
            }

            if split > 1 {
                // Il pannello scivola via verso l'alto, intero.
                boringPanel(t: t, ticks: ticks, height: 300, fade: open)
                    .offset(y: split - 300)
                // Le etichette delle due metà.
                chip("🏝️ Mine", dark: true)
                    .padding(.top, split + 12)
                    .frame(width: size.width, alignment: .leading)
                    .padding(.leading, 14)
                    .opacity(1 - open)
            }
            vsText(t: t, split: split)
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    private func chip(_ s: String, dark: Bool) -> some View {
        Text(s)
            .font(.system(size: 14, weight: .heavy, design: .rounded))
            .foregroundStyle(dark ? .white : Color(hex: 0x6B7078))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(dark ? Color.black.opacity(0.35) : Color(hex: 0xE3E4E8)))
    }

    /// L'app di abitudini qualunque: grigia, piatta, solo spunte.
    private func boringPanel(t: Double, ticks: Int, height: CGFloat, fade: Double) -> some View {
        let rows = [("📖", "Read"), ("💪", "Gym"), ("💧", "Water")]
        let dayN = min(60, 1 + ticks * 59 / VsCut.ticks)
        return ZStack(alignment: .top) {
            Color(hex: 0xF1F2F4)
            VStack(alignment: .leading, spacing: 10) {
                Spacer().frame(height: 128)
                HStack {
                    chip("😐 Normal habit tracker", dark: false)
                    Spacer()
                    Text("Day \(dayN)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x9097A0))
                        .monospacedDigit()
                }
                VStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { r in
                        HStack(spacing: 8) {
                            Text(rows[r].0).font(.system(size: 15)).grayscale(1).opacity(0.7)
                            Text(rows[r].1)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color(hex: 0x6B7078))
                                .frame(width: 52, alignment: .leading)
                            ForEach(0..<7, id: \.self) { c in
                                let filled = c * 3 + r < ticks
                                ZStack {
                                    Circle().stroke(Color(hex: 0xC9CCD1), lineWidth: 1.5)
                                    if filled {
                                        Circle().fill(Color(hex: 0xA3A8AF))
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .frame(width: 22, height: 22)
                            }
                        }
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(.white))
            }
            .padding(.horizontal, 16)
        }
        .frame(width: size.width, height: height, alignment: .top)
        .clipped()
        .saturation(1 - fade)
        .opacity(1 - fade * 0.4)
    }

    @ViewBuilder private func vsText(t: Double, split: CGFloat) -> some View {
        if t < VsCut.splitEnd {
            // Sopra la metà chiara: testo scuro.
            Text(t < VsCut.swap ? "Normal habit tracker\nvs. mine 👀" : "Same habits.\nVery different vibe.")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.top, 52)
                .frame(width: size.width)
        } else if t < VsCut.animals {
            caption("Every check-in\ngrows your island 🌱", t: t, from: VsCut.splitEnd + 0.3)
            if t >= VsCut.hero + 0.3 { toast("✨ A rare plant just bloomed!", t: t, from: VsCut.hero + 0.3).padding(.top, 440) }
        } else if t < VsCut.end {
            caption("Animals move in.\nAuroras show up ✨", t: t, from: VsCut.animals)
            if t >= VsCut.animals + 1.2 { toast("🦭 New neighbors moved in!", t: t, from: VsCut.animals + 1.2).padding(.top, 450) }
        } else {
            endCard(t: t, from: VsCut.end, tagline: "The habit tracker you'll\nactually want to open.")
        }
    }

    // MARK: - Immagini-checklist: una lista utile con un'isola e un animale

    private struct ListCard {
        let id: String, title: String, items: [String], footer: String
        let show: Showcase, animal: String
        let top: UInt32, bottom: UInt32
    }

    private let listCards = [
        ListCard(id: "sunday-reset", title: "It's Sunday, which means it's time to reset your week:",
                 items: ["Tidy your room for 10 minutes", "Plan 3 easy meals", "Read 10 pages", "Take a slow walk", "Text someone you love"],
                 footer: "Every one plants a seed on your island 🌱", show: .sunny, animal: "fox", top: 0xFFE7C2, bottom: 0xFFC9A8),
        ListCard(id: "monday-tiny", title: "It's Monday. Tiny habits only:",
                 items: ["Drink a glass of water", "Make your bed", "10 minutes outside", "Read 5 pages", "Phone out of the bedroom"],
                 footer: "Tiny counts. Your island grows anyway 🌿", show: .savanna, animal: "deer", top: 0xDFF3E3, bottom: 0xB9E3C6),
        ListCard(id: "evening-reset", title: "Your 20-minute evening reset:",
                 items: ["Dishes done", "Lay out tomorrow's clothes", "Skincare", "Read 10 pages", "Lights off by 11"],
                 footer: "Check in before bed. Wake up to new animals 🦉", show: .zen, animal: "owl", top: 0xE6E0FF, bottom: 0xC7BCF5),
        ListCard(id: "stuck-habits", title: "Habits that finally stuck for me:",
                 items: ["Reading before bed", "Gym 3 times a week", "Water as soon as I wake up", "No phone for the first 30 minutes"],
                 footer: "Because skipping a day means a storm on my island 😭", show: .magic, animal: "rabbit", top: 0xFFE0EC, bottom: 0xF7BFD6),
        ListCard(id: "island-taught", title: "Things my little island taught me:",
                 items: ["Small beats big", "Missing one day is okay", "Missing a week is a storm", "Consistency can be cozy"],
                 footer: "One habit a day. A whole world grows 🏝️", show: .arctic, animal: "arcticfox", top: 0xDDF0FA, bottom: 0xB4DCF0),
        ListCard(id: "weekend-reset", title: "Your weekend reset checklist:",
                 items: ["Laundry", "Clean out the fridge", "Fresh sheets", "Plan the week", "One thing just for you"],
                 footer: "Every check-in plants a seed 🌱", show: .farm, animal: "hedgehog", top: 0xFFF1C9, bottom: 0xF6D98E),
    ]

    func runLists(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "lists")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for card in listCards {
            report("Preparo \(card.id)…")
            let w = await sim(card.show)
            let isle = Thumbs.isle(w)
            let pet = (animalByID[card.animal] ?? allAnimals[0]).map { AnimalArt.portrait($0, scale: 4) }
            for (suffix, height) in [("4x5", 450.0), ("9x16", 640.0)] {
                save(listView(card, isle: isle, pet: pet, height: height), "\(card.id)-\(suffix).png", in: dir, height: height)
            }
        }
        report("Fatto: liste in\n\(dir.path)")
        print("LISTS DONE -> \(dir.path)")
    }

    private func listView(_ c: ListCard, isle: UIImage?, pet: UIImage?, height: CGFloat) -> some View {
        let tall = height > 500
        return ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(hex: c.top), Color(hex: c.bottom)], startPoint: .top, endPoint: .bottom)
            // Puntini leggeri, come la carta di un quaderno.
            Canvas { ctx, sz in
                var y: CGFloat = 8
                while y < sz.height {
                    var x: CGFloat = 8
                    while x < sz.width {
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2.2, height: 2.2)), with: .color(Theme.ink.opacity(0.08)))
                        x += 16
                    }
                    y += 16
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    IsleMark(size: 18)
                    Text("Isle").font(.system(size: 14, weight: .heavy, design: .rounded)).foregroundStyle(Theme.ink.opacity(0.7))
                }
                .padding(.top, tall ? 58 : 20)
                Text(c.title)
                    .font(.system(size: tall ? 27 : 23, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, tall ? 12 : 8)
                VStack(alignment: .leading, spacing: tall ? 11 : 6) {
                    ForEach(Array(c.items.enumerated()), id: \.offset) { i, item in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(i + 1).").font(.system(size: tall ? 18 : 15.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.green)
                            Text(item).font(.system(size: tall ? 18 : 15.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.ink.opacity(0.88))
                        }
                    }
                }
                .padding(.top, tall ? 20 : 12)
                Text(c.footer)
                    .font(.system(size: tall ? 15 : 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, tall ? 18 : 10)
                Spacer(minLength: 0)
                // In basso: l'animale sopra il bottone a sinistra, l'isola a destra.
                HStack(alignment: .bottom, spacing: 0) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let pet {
                            Image(uiImage: pet).resizable().scaledToFit().frame(width: tall ? 104 : 74, height: tall ? 104 : 74)
                                .shadow(color: Color(hex: 0x10202A, opacity: 0.18), radius: 6, y: 3)
                        }
                        Text("Are you in? 🌱")
                            .font(.system(size: tall ? 19 : 16, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .fixedSize()
                            .padding(.horizontal, 15)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(Theme.green))
                            .shadow(color: Color(hex: 0x10202A, opacity: 0.2), radius: 8, y: 4)
                    }
                    Spacer(minLength: 0)
                    if let isle {
                        Image(uiImage: isle).resizable().scaledToFit().frame(width: tall ? 196 : 170)
                            .offset(x: tall ? 0 : 10)
                    }
                }
                .padding(.bottom, tall ? 74 : 16)
            }
            .frame(width: 316, height: height, alignment: .topLeading)
            .padding(.horizontal, 22)
        }
        .frame(width: 360, height: height)
    }

    // MARK: - Tutte le abitudini: ogni abitudine ha la sua isola

    private enum HabitsCut {
        /// Ogni abitudine dura `seg` secondi; poi la home con le tre isole e il finale.
        static let seg = 3.2
        static let homeAt = 9.6
        static let endAt = 12.9
        static let total = 15.9
    }

    private struct Lane {
        let icon: String, title: String, caption: String
        let land: Habitat, show: Showcase
        let music: String, call: String
        /// Il suono di fondo del mondo, sotto la musica.
        var bed: String { "bed-\(land.rawValue)-\(show.hour >= 19 || show.hour < 6 ? "night" : "day")" }
    }

    private let lanes = [
        Lane(icon: "📖", title: "Read 10 pages", caption: "Read every day →\na forest grows 🦊",
             land: .forest, show: .sunny, music: "Music/forest.m4a", call: "v-fox"),
        Lane(icon: "💪", title: "Go to the gym", caption: "Hit the gym →\na savanna wakes up 🦓",
             land: .savanna, show: .savanna, music: "Music/savanna.m4a", call: "v-zebra"),
        Lane(icon: "🧘", title: "Meditate", caption: "Meditate →\na zen garden glows 🏮",
             land: .zen, show: .zen, music: "Music/zen.m4a", call: "v-crane"),
    ]

    private var habitsHook: String {
        UserDefaults.standard.string(forKey: "adHook")?.replacingOccurrences(of: "|", with: "\n")
            ?? "Every habit you keep\ngrows its own island 🏝️"
    }

    func runHabits(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-habits" + (UserDefaults.standard.string(forKey: "adTag").map { "-" + $0 } ?? ""))
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // Sessanta giorni per ogni abitudine, uno per fotogramma utile.
        var lanesDays: [[Int: World]] = []
        for (k, lane) in lanes.enumerated() {
            report("Simulo \(lane.title)…")
            let h = await growthHabit(baseHabit(id: "ad-habit-\(k)", title: lane.title, land: lane.land), show: lane.show)
            var days: [Int: World] = [:]
            for d in 1...60 { days[d] = await world(h, day: Double(d) + 0.45) }
            lanesDays.append(days)
        }
        // Le foto delle tre isole per la home, prima che le inquadrature si dividano l'atlante.
        let thumbs = lanesDays.map { Thumbs.isle($0[60]!) }

        func clockTo(_ w: World) { Clock.offset = w.now.timeIntervalSinceNow }
        defer { Clock.offset = 0 }

        let limit = UserDefaults.standard.integer(forKey: "adFrames")
        let count = limit > 0 ? limit : Int(HabitsCut.total * fps)
        var current = -1
        var isle: Shot?
        var shownDay = 0
        var near = (CGPoint.zero, CGFloat(1)), far = (CGPoint.zero, CGFloat(1))

        // Una musica sola per tutta l'ad; sotto, il fondo di ogni mondo e i versi degli animali.
        cue("music", 0, ["file": "Music/intro.m4a", "volume": 0.45])
        for (k, lane) in lanes.enumerated() {
            let from = Double(k) * HabitsCut.seg
            let length = k == lanes.count - 1 ? HabitsCut.homeAt - from + 0.4 : HabitsCut.seg + 0.4
            cue("sfx", from, ["file": "Sounds/\(lane.bed).m4a", "volume": 0.4, "length": length, "fade": 0.5])
            if k > 0 { cue("whoosh", from, ["n": k]) }
            cue("sfx", from + 1.2, ["file": "Sounds/seed-grow.m4a", "volume": 0.35])
            cue("sfx", from + HabitsCut.seg - 0.7, ["file": "Sounds/\(lane.call).m4a", "volume": 0.6])
        }
        for j in 0..<lanes.count { cue("sfx", HabitsCut.homeAt + 0.35 + Double(j) * 0.4, ["file": "Sounds/seed-land.m4a", "volume": 0.45]) }
        cue("end", HabitsCut.endAt)

        for i in 0..<count {
            let t = Double(i) / fps
            let k = min(lanes.count - 1, Int(t / HabitsCut.seg))
            let lane = lanes[k]
            let days = lanesDays[k]

            if k != current {
                // Una scena per abitudine, preparata solo quando tocca a lei: le texture sono le sue.
                current = k
                var wanted: [(String, () -> ArtImage)] = []
                for d in 1...60 { wanted += WorldScene.wantedTextures(for: days[d]!) }
                _ = Textures.pack(wanted)
                clockTo(days[1]!)
                var s = shot(days[1]!, sky: lane.show.sky, hour: lane.show.hour)
                near = framing(days[6]!, sky: lane.show.sky, hour: lane.show.hour, drop: 0.08)
                far = framing(days[60]!, sky: lane.show.sky, hour: lane.show.hour, drop: 0.1)
                (s.camPos, s.camScale) = near
                s.scene.apply(days[1]!, animated: false)
                warm(&s)
                isle = s
                shownDay = 1
            }

            // L'isola cresce dal giorno 1 al 60 dentro la sua parte, e la telecamera si allarga.
            let local = t - Double(k) * HabitsCut.seg
            if t < HabitsCut.homeAt {
                let p = min(1, local / (HabitsCut.seg - 0.45))
                let d = max(1, min(60, Int((1 + 59 * pow(p, 0.85)).rounded())))
                if d != shownDay {
                    shownDay = d
                    clockTo(days[d]!)
                    isle!.scene.apply(days[d]!, animated: true)
                }
                let zp = ease(min(1, local / (HabitsCut.seg - 0.3)))
                isle!.camPos = CGPoint(x: near.0.x + (far.0.x - near.0.x) * zp, y: near.0.y + (far.0.y - near.0.y) * zp)
                isle!.camScale = near.1 * pow(far.1 / near.1, zp)
            }

            isle!.clock += 1 / fps
            let img = render(&isle!)
            let dim = t >= HabitsCut.homeAt
            // L'isola un po' più grande mentre cresce, come nelle storie; nella home torna intera sotto le card.
            let zoom: CGFloat = t < HabitsCut.homeAt ? 1.2 : 1.2 - 0.2 * ease((t - HabitsCut.homeAt) / 0.6)
            let frame = compose(isle!.scene, img, t: t, zoom: zoom, focus: CGPoint(x: 0.5, y: 0.5), dim: dim, dimFrom: HabitsCut.homeAt) {
                habitsOverlay(t: t, k: k, day: shownDay, thumbs: thumbs)
            }
            autoreleasepool {
                let r = ImageRenderer(content: frame.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                if let jpg = r.uiImage?.jpegData(compressionQuality: 0.93) {
                    try? jpg.write(to: dir.appending(path: String(format: "%05d.jpg", i)))
                }
            }
            if i % 15 == 0 {
                report("Fotogrammi \(i)/\(count)")
                await Task.yield()
            }
        }
        if let data = try? JSONSerialization.data(withJSONObject: ["fps": fps, "frames": count, "cues": cues], options: .prettyPrinted) {
            try? data.write(to: dir.appending(path: "cues.json"))
        }
        report("Fatto: \(count) fotogrammi\n\(dir.path)")
        print("AD FRAMES \(count) -> \(dir.path)")
    }

    @ViewBuilder private func habitsOverlay(t: Double, k: Int, day: Int, thumbs: [UIImage?]) -> some View {
        ZStack(alignment: .top) {
            if t < HabitsCut.homeAt {
                let from = Double(k) * HabitsCut.seg
                if k == 0 && !clean {
                    // L'aggancio c'è già al primo fotogramma.
                    headline(habitsHook, size: 31).padding(.top, 96).padding(.horizontal, 16)
                } else {
                    caption(lanes[k].caption, t: t, from: from)
                }
                habitChip(lanes[k], day: day, t: t, from: from)
            } else if t < HabitsCut.endAt {
                caption("One island\nfor every habit 🏝️", t: t, from: HabitsCut.homeAt)
                VStack(spacing: 12) {
                    ForEach(0..<lanes.count, id: \.self) { j in
                        self.homeCard(self.lanes[j], thumb: thumbs[j], t: t, from: HabitsCut.homeAt + 0.35 + Double(j) * 0.4)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 220)
            } else {
                endCard(t: t, from: HabitsCut.endAt, tagline: "The habit tracker\nyou'll actually open.")
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    /// L'abitudine in onda, in basso, con il contatore dei giorni che corre.
    private func habitChip(_ lane: Lane, day: Int, t: Double, from: Double) -> some View {
        let p = spring((t - from) / 0.45)
        return HStack(spacing: 10) {
            Text(lane.icon).font(.system(size: 24)).fixedSize()
            Text(lane.title).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                .lineLimit(1).fixedSize()
            Spacer(minLength: 0)
            Text("Day \(day)")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(day >= 60 ? Theme.gold : Theme.green))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white))
        .shadow(color: Color(hex: 0x10202A, opacity: 0.22), radius: 14, y: 6)
        .padding(.horizontal, 22)
        .scaleEffect(0.8 + 0.2 * p)
        .opacity(min(1, (t - from) / 0.15))
        .padding(.top, 530)
    }

    /// Una riga della home: la foto dell'isola, l'abitudine, i giorni di fila.
    private func homeCard(_ lane: Lane, thumb: UIImage?, t: Double, from: Double) -> some View {
        let p = spring((t - from) / 0.5)
        return HStack(spacing: 12) {
            Group {
                if let thumb { Image(uiImage: thumb).resizable().scaledToFit() } else { Color.clear }
            }
            .frame(width: 78, height: 58)
            VStack(alignment: .leading, spacing: 3) {
                Text("\(lane.icon) \(lane.title)").font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink).lineLimit(1).fixedSize()
                Text("60 days in a row 🔥").font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.55))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white))
        .shadow(color: Color(hex: 0x10202A, opacity: 0.22), radius: 12, y: 6)
        .offset(x: (1 - p) * 60)
        .opacity(t < from ? 0 : min(1, (t - from) / 0.15))
    }

    // MARK: - Seconda ad: "My island after I skipped the gym"

    /// I testi della storia: palestra (savana) o lettura (foresta). `-adHabit read`, `-adHook "riga 1|riga 2"`,
    /// `-adClean YES` senza aggancio (lo fa una reazione davanti), `-adTag x` per la cartella.
    private struct Story {
        let read: Bool
        var land: Habitat { read ? .forest : .savanna }
        var show: Showcase { read ? .sunny : .savanna }
        var title: String { read ? "Read 10 pages" : "Go to the gym" }
        var icon: String { read ? "📖" : "💪" }
        var hook: String
        var calm: String { read ? "One chapter.\nThat's all it takes 🌈" : "One workout.\nThat's all it takes 🌈" }
        var seed: String { read ? "Every page\nplants a seed 🌱" : "Every workout\nplants a seed 🌱" }
        var back: String { read ? "🦊 They came back!" : "🦓 They came back!" }
        var music: String { read ? "Music/forest.m4a" : "Music/savanna.m4a" }
        var calls: [String] { read ? ["v-fox", "v-deer", "v-hedgehog"] : ["v-zebra", "v-giraffe", "v-elephant"] }
        let custom: Bool

        static var current: Story {
            let d = UserDefaults.standard
            let read = d.string(forKey: "adHabit") == "read"
            let given = d.string(forKey: "adHook")?.replacingOccurrences(of: "|", with: "\n")
            let base = read ? "I skipped reading for a week…\nlook at my island 😭" : "My island after I skipped\nthe gym all week 😭"
            return Story(read: read, hook: given ?? base, custom: given != nil)
        }
    }
    private var story: Story { Story.current }

    func runGym(_ report: @escaping (String) -> Void) async {
        let dir = URL.documentsDirectory.appending(path: "ad-gym" + (UserDefaults.standard.string(forKey: "adTag").map { "-" + $0 } ?? ""))
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        report("Simulo la palestra…")
        // Palestra ogni giorno fino al 69, poi niente fino al ritorno, poi di nuovo ogni giorno.
        var answers = (0...GymCut.lastGood).map { Double($0) + 0.4 }
        answers.append(GymCut.comeback)
        answers += (75..<90).map { Double($0) + 0.4 }
        let base = baseHabit(id: "ad-gym", title: story.title, land: story.land, answers: answers)
        // Tre piante si piantano in diretta, dopo il ritorno.
        // Una pianta sola si pianta in diretta dopo il ritorno, e si vede cadere da vicino.
        // È un albero raro (si illumina d'oro), non un ciuffo d'erba nascosto dietro gli animali.
        var h = await growthHabit(base, show: story.show)
        // L'albero piantato in diretta: nella lettura l'ultimo, nella savana quello più davanti (niente lo copre).
        let trees = h.placements.indices.filter { speciesByID[h.placements[$0].species]?.kind == .tree && h.placements[$0].id != heroID }
        let pick = story.read ? trees.last : trees.max { (h.placements[$0].x + h.placements[$0].y) < (h.placements[$1].x + h.placements[$1].y) }
        if let i = pick {
            h.placements[i].at = at(77.5)
            h.placements[i].rare = true
            h.placements.sort { $0.at < $1.at }
        }
        let livePlant = h.placements.first { abs($0.at.timeIntervalSince(at(77.5))) < 60 }

        // Gli istanti dell'isola, in giorni.
        let stormStart = 72.9, stormLeave = 73.5, stormWorse = 74.3
        let backDays = stride(from: GymCut.comeback + 0.05, through: 76.9, by: 0.25).map { $0 }
        let growDays = stride(from: 77.0, through: 80.0, by: 0.2).map { $0 }
        var states: [Double: World] = [:]
        for d in backDays + growDays { states[d] = await world(h, day: d) }

        // La tempesta la decide il copione: subito forte, poi gli animali se ne vanno a ondate.
        var calm = await world(h, day: 72.0)
        calm.storm = 4
        calm.wither = 0.38
        calm.weather = .rain
        // Il coniglio Luna: resta per tutta la storia, anche nella tempesta.
        let bunnyID = "ad-bunny"
        var luna: Resident?
        if bunny {
            let ref = calm.residents.first { $0.species == "rabbit" }
                ?? calm.residents.first { animalByID[$0.species]?.home == .ground } ?? calm.residents[0]
            let r = Resident(id: bunnyID, species: "rabbit", name: "Luna", trait: ref.trait, arrived: at(40),
                             homeID: ref.homeID, homeX: ref.homeX, homeY: ref.homeY, lure: ref.lure)
            // L'unico coniglio dell'isola: così si capisce subito chi parla.
            calm.residents.removeAll { $0.species == "rabbit" || $0.species == "blackrabbit" }
            calm.residents.append(r)
            luna = r
        }
        let ids = calm.residents.map(\.id).filter { $0 != bunnyID }
        let firstWave = Set(ids.enumerated().filter { $0.offset % 2 == 0 }.map(\.element))
        let gone = Set(ids.enumerated().filter { $0.offset % 5 != 0 }.map(\.element))
        var s1 = calm
        s1.residents.removeAll { firstWave.contains($0.id) }
        var s2 = calm
        s2.residents.removeAll { gone.contains($0.id) }
        s2.storm = 5
        s2.wither = 0.5
        states[stormStart] = calm
        states[stormLeave] = s1
        states[stormWorse] = s2

        // Al ritorno chi era scappato rientra a scaglioni, camminando da fuori.
        let back = calm.residents.filter { gone.contains($0.id) }
        for d in backDays + growDays {
            var w = states[d]!
            let here = Set(w.residents.map(\.id))
            if let luna {
                w.residents.removeAll { ($0.species == "rabbit" || $0.species == "blackrabbit") && $0.id != bunnyID }
                if !here.contains(bunnyID) { w.residents.append(luna) }
            }
            for (k, r) in back.enumerated() where !here.contains(r.id) {
                var r = r
                r.arrived = at(GymCut.comeback + 0.15 + Double(k) * 0.06)
                r.left = nil
                if r.arrived <= w.now { w.residents.append(r) }
            }
            states[d] = w
        }
        let final = states[growDays.last!]!

        var wanted: [(String, () -> ArtImage)] = []
        for w in states.values { wanted += WorldScene.wantedTextures(for: w) }
        _ = Textures.pack(wanted)
        func clockTo(_ w: World) { Clock.offset = w.now.timeIntervalSinceNow }
        defer { Clock.offset = 0 }

        let hour = 15.5
        clockTo(states[stormStart]!)
        var isle = shot(states[stormStart]!, sky: .thunder, hour: hour)
        (isle.camPos, isle.camScale) = framing(final, sky: .clear, hour: hour)
        isle.scene.apply(states[stormStart]!, animated: false)
        warm(&isle)

        let limit = UserDefaults.standard.integer(forKey: "adFrames")
        let count = limit > 0 ? limit : Int(GymCut.total * fps)
        var shown = stormStart
        var calmed = false
        var bunnyFocus: CGPoint?
        // Quando la pianta in diretta compare (il giorno 77,6 dei growDays) e quando parte il seme.
        let growSpan = GymCut.seedEnd - GymCut.backEnd - 0.4
        let liveLand = GymCut.backEnd + 3.0 / Double(growDays.count) * growSpan
        let liveDrop = liveLand - 0.75
        let camIn = liveDrop - 0.8
        let liveEl = livePlant.flatMap { lp in final.elements.first { $0.id == lp.id } }
        let livePoint = liveEl.map { Iso.point($0.x, $0.y) }
        let gymBase = (isle.camPos!, isle.camScale!)
        var camStart: (CGPoint, CGFloat)?
        var liveDropped = false
        if livePoint != nil {
            cue("sfx", liveDrop, ["file": "Sounds/seed-fall.m4a", "volume": 0.6])
            cue("sfx", liveLand, ["file": "Sounds/seed-land.m4a", "volume": 0.6])
            cue("sfx", liveLand + 0.55, ["file": "Sounds/seed-grow.m4a", "volume": 0.5])
        }
        var bunnyBase: (CGPoint, CGFloat)?
        cue("sfx", 0, ["file": "Sounds/rain-heavy.m4a", "volume": 0.8, "length": GymCut.calm + 0.4, "fade": 0.6])
        cue("sfx", 0, ["file": "Sounds/wind.m4a", "volume": 0.5, "length": GymCut.calm + 0.4, "fade": 0.6])
        cue("sfx", 0.25, ["file": "Sounds/thunder-1.m4a", "volume": 0.9, "length": 3.0, "fade": 0.8])
        cue("sfx", GymCut.leaveAt, ["file": "Sounds/leave.m4a", "volume": 0.8])
        if bunny {
            cue("sfx", 0.55, ["file": "Sounds/v-rabbit.m4a", "volume": 0.8])
            cue("sfx", GymCut.calm + 1.6, ["file": "Sounds/v-rabbit.m4a", "volume": 0.8])
        }
        cue("sfx", GymCut.worseAt, ["file": "Sounds/thunder-3.m4a", "volume": 0.9, "length": 2.4, "fade": 0.6])
        cue("sfx", GymCut.tap, ["file": "Sounds/done.m4a", "volume": 0.6])
        cue("sfx", GymCut.calm, ["file": "Sounds/rainbow.m4a", "volume": 0.7])
        cue("music", GymCut.calm, ["file": story.music, "volume": 0.5])
        cue("sfx", 7.2, ["file": "Sounds/fox-in.m4a", "volume": 0.6])
        for (k, call) in story.calls.enumerated() {
            cue("sfx", [7.9, 8.9, 9.7][k], ["file": "Sounds/\(call).m4a", "volume": 0.65])
        }
        cue("sfx", GymCut.seedEnd, ["file": "Sounds/title.m4a", "volume": 0.8])

        for i in 0..<count {
            let t = Double(i) / fps

            // Lo stato dell'isola a questo istante.
            var target = stormStart
            if t >= GymCut.leaveAt { target = stormLeave }
            if t >= GymCut.worseAt { target = stormWorse }
            if t >= GymCut.calm && t < GymCut.backEnd {
                let p = (t - GymCut.calm) / (GymCut.backEnd - GymCut.calm)
                target = backDays[min(backDays.count - 1, Int(p * Double(backDays.count)))]
            } else if t >= GymCut.backEnd {
                let p = (t - GymCut.backEnd) / (GymCut.seedEnd - GymCut.backEnd - 0.4)
                target = growDays[min(growDays.count - 1, Int(p * Double(growDays.count)))]
            }
            if target != shown {
                if t >= GymCut.calm && !calmed {
                    calmed = true
                    isle.scene.forcedSky = .rainbow
                }
                shown = target
                let w = states[target]!
                clockTo(w)
                isle.scene.apply(w, animated: true)
            }

            // Vicini agli animali che se ne vanno, poi ci si allarga sull'isola rinata.
            let zoom: CGFloat
            if t < GymCut.leaveEnd {
                zoom = 1.12 + 0.2 * ease(t / GymCut.leaveEnd)
            } else if t < GymCut.backEnd {
                zoom = 1.32 - 0.08 * ease((t - GymCut.leaveEnd) / 3)
            } else {
                zoom = 1.24 - 0.24 * ease((t - GymCut.backEnd) / 3.5)
            }
            // Con il coniglio: la telecamera vicina a Luna finché c'è la tempesta, poi si allarga sull'isola.
            var focus = CGPoint(x: 0.5, y: 0.52)
            var zoomNow = zoom
            var lunaAt: CGPoint?
            let lunaNode = bunny ? findNode(isle.scene, AnimalNode.self, { $0.info.id == bunnyID }) : nil
            if let n = lunaNode, livePoint == nil || t < camIn {
                let p = n.parent.map { isle.scene.convert(n.position, from: $0) } ?? n.position
                if bunnyFocus == nil { bunnyFocus = p; bunnyBase = (isle.camPos!, isle.camScale!) }
                let Z = t < GymCut.calm ? 4.6 + 0.3 * ease(t / GymCut.calm)
                    : t < GymCut.backEnd ? 4.9 - 3.2 * ease((t - GymCut.calm) / 2.5)
                    : 1.7 - 0.7 * ease((t - GymCut.backEnd) / 3)
                let (b, k0) = bunnyBase!
                let f = bunnyFocus!
                let w = min(1, (Z - 1) / 1.5)
                // Luna un po' sotto il centro: sopra c'è il fumetto.
                let target = CGPoint(x: f.x, y: f.y + 40 * k0 / Z)
                isle.camPos = CGPoint(x: b.x + (target.x - b.x) * w, y: b.y + (target.y - b.y) * w)
                isle.camScale = k0 / Z
                zoomNow = 1
                focus = CGPoint(x: 0.5, y: 0.5)
            }
            // Il seme che cade: la telecamera va sulla casella, poi si allarga sull'isola rinata.
            if let lp = livePoint, t >= camIn {
                if camStart == nil { camStart = (isle.camPos!, isle.camScale.map { gymBase.1 / $0 }.map { $0 > 1.01 ? $0 : zoom } ?? zoom) }
                let (sp, z0) = camStart!
                let outFrom = liveLand + 1.5
                let wIn = ease((t - camIn) / 0.8)
                let wOut = t < outFrom ? 0 : ease((t - outFrom) / (GymCut.seedEnd - outFrom))
                let Z = (z0 + (3.8 - z0) * wIn) * (1 - wOut) + 1 * wOut
                let mid = CGPoint(x: sp.x + (lp.x - sp.x) * wIn, y: sp.y + (lp.y - sp.y) * wIn)
                isle.camPos = CGPoint(x: mid.x + (gymBase.0.x - mid.x) * wOut, y: mid.y + (gymBase.0.y - mid.y) * wOut)
                isle.camScale = gymBase.1 / Z
                zoomNow = 1
                focus = CGPoint(x: 0.5, y: 0.5)
            }
            if t >= liveDrop && !liveDropped, let lp = livePlant {
                liveDropped = true
                isle.scene.playSeedDrop(at: TileKey(x: lp.x, y: lp.y), scale: 4.0, height: 260 * (isle.camScale ?? 1)) {}
            }
            isle.clock += 1 / fps
            let img = render(&isle)
            if let n = lunaNode {
                let p = n.parent.map { isle.scene.convert(n.position, from: $0) } ?? n.position
                let k = isle.scene.cam.xScale, c = isle.scene.cam.position
                lunaAt = CGPoint(x: (p.x - c.x) / k + size.width / 2, y: size.height / 2 - (p.y + 8 - c.y) / k)
            }
            let liveFX = t >= camIn ? livePlant.map { onScreen(Iso.point(Double($0.x), Double($0.y)), isle.scene) } : nil
            let rain = t < GymCut.calm ? 1 : max(0, 1 - (t - GymCut.calm) / 0.5)
            // Due lampi, sugli stessi istanti dei tuoni.
            let flash = [0.25, GymCut.worseAt].map { s in t >= s ? max(0, 1 - (t - s) / 0.22) : 0 }.max() ?? 0
            let frame = compose(isle.scene, img, t: t, zoom: zoomNow, focus: focus,
                                dim: t >= GymCut.seedEnd, dimFrom: GymCut.seedEnd, rain: rain, flash: flash) {
                ZStack {
                    if let fx = liveFX { dropFX(t: t, land: liveLand, at: fx.0, scale: fx.1) }
                    gymOverlay(t: t, lunaAt: lunaAt)
                }
            }

            autoreleasepool {
                let r = ImageRenderer(content: frame.frame(width: size.width, height: size.height).clipped())
                r.scale = scale
                if let jpg = r.uiImage?.jpegData(compressionQuality: 0.93) {
                    try? jpg.write(to: dir.appending(path: String(format: "%05d.jpg", i)))
                }
            }
            if i % 15 == 0 {
                report("Fotogrammi \(i)/\(count)")
                await Task.yield()
            }
        }
        if let data = try? JSONSerialization.data(withJSONObject: ["fps": fps, "frames": count, "cues": cues], options: .prettyPrinted) {
            try? data.write(to: dir.appending(path: "cues.json"))
        }
        report("Fatto: \(count) fotogrammi\n\(dir.path)")
    }

    /// Dove cade un punto della scena sullo schermo, con la telecamera di questo fotogramma (senza zoom dell'immagine).
    private func onScreen(_ p: CGPoint, _ scene: WorldScene) -> (CGPoint, CGFloat) {
        let k = scene.cam.xScale, c = scene.cam.position
        return (CGPoint(x: (p.x - c.x) / k + size.width / 2, y: size.height / 2 - (p.y - c.y) / k), 1 / k)
    }

    /// Il seme che arriva, come nella demo: la casella si accende prima, poi un lampo di scintille quando tocca terra.
    @ViewBuilder private func dropFX(t: Double, land: Double, at p: CGPoint, scale: CGFloat) -> some View {
        if t >= land - 1.3 && t < land + 0.15 {
            let pulse = 0.55 + 0.45 * sin((t - land) * 8)
            Diamond()
                .stroke(.white.opacity(0.95), lineWidth: 3)
                .background(Diamond().fill(.white.opacity(0.35 * pulse)))
                .frame(width: 64 * scale, height: 32 * scale)
                .shadow(color: Theme.gold.opacity(0.8), radius: 10)
                .opacity(min(1, (t - land + 1.3) / 0.25))
                .position(p)
        }
        if t >= land && t < land + 1.1 {
            sparkles(t: (t - land) / 1.1 * 1.0).scaleEffect(1.6).position(x: p.x, y: p.y - 10)
        }
    }

    /// Un nodo della scena, cercato in profondità.
    private func findNode<N: SKNode>(_ root: SKNode, _ type: N.Type, _ ok: (N) -> Bool) -> N? {
        for c in root.children {
            if let n = c as? N, ok(n) { return n }
            if let n = findNode(c, type, ok) { return n }
        }
        return nil
    }

    /// I giorni senza l'abitudine che corrono sotto l'aggancio fisso: 1, 2… 7.
    private func skipCounter(t: Double) -> some View {
        let n = 1 + Int(6 * min(1, t / (GymCut.hookEnd - 0.3)))
        return VStack(spacing: 0) {
            Text("DAY \(n)")
                .font(.system(size: 60, weight: .black, design: .rounded)).monospacedDigit()
                .foregroundStyle(.white)
                .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.55), radius: 0, y: 3)
            Text(story.read ? "no reading ❌" : "no gym ❌")
                .font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.55), radius: 0, y: 2)
        }
    }

    @ViewBuilder private func gymOverlay(t: Double, lunaAt: CGPoint? = nil) -> some View {
        ZStack(alignment: .top) {
            // L'aggancio fisso in alto (format Tipple): resta fino alla chiusura.
            if pin && t < GymCut.seedEnd {
                headline(story.hook, size: 29).padding(.top, 84).padding(.horizontal, 16)
                if t < GymCut.hookEnd { skipCounter(t: t).padding(.top, 196) }
            }
            // Luna che parla, sopra la sua testa.
            if let p = lunaAt, t >= 0.5, t < GymCut.cardIn - 0.05 {
                bubble(t: t, from: 0.5)
                    .position(x: min(max(p.x, 125), size.width - 125), y: max(p.y - 115, 160))
            }
            if let p = lunaAt, t < GymCut.backEnd {
                Text("🐰 Luna")
                    .font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Capsule().fill(.white))
                    .shadow(color: Color(hex: 0x10202A, opacity: 0.25), radius: 8, y: 3)
                    .position(x: p.x, y: p.y + 34)
                    .opacity(min(1, t / 0.3) * (1 - ease((t - GymCut.backEnd + 0.5) / 0.5)))
            }
            Group { gymSteps(t: t) }.padding(.top, pin && t < GymCut.seedEnd ? 150 : 0)
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    @ViewBuilder private func gymSteps(t: Double) -> some View {
        ZStack(alignment: .top) {
            if t < GymCut.hookEnd {
                // L'aggancio è già lì al primo fotogramma: niente dissolvenza. Senza, se c'è una reazione davanti.
                if !clean && !noCaption {
                    headline(story.hook, size: story.custom ? 33 : 29)
                        .padding(.top, story.custom ? 96 : 104)
                        .padding(.horizontal, 16)
                }
            } else if t < GymCut.calm {
                if !noCaption && !pin { caption("They actually leave. 💔", t: t, from: GymCut.hookEnd) }
                if !bunny && t >= GymCut.hookEnd + 0.4 && t < GymCut.cardIn - 0.05 {
                    bubble(t: t, from: GymCut.hookEnd + 0.4).padding(.top, pin ? 250 : 400)
                }
                doneCard(t: t, cardIn: GymCut.cardIn, tap: GymCut.tap, cardOut: GymCut.cardOut,
                         icon: story.icon, title: story.title, sub: "Today")
            } else if t < GymCut.backEnd {
                if !noCaption && !pin { caption(story.calm, t: t, from: GymCut.calm) }
                if t < GymCut.cardOut + 0.4 {
                    doneCard(t: t, cardIn: GymCut.cardIn, tap: GymCut.tap, cardOut: GymCut.cardOut,
                             icon: story.icon, title: story.title, sub: "Today")
                }
                if t >= GymCut.calm + 1.6 {
                    toast(bunny ? "🐰 Luna stayed! 💛" : story.back, t: t, from: GymCut.calm + 1.6).padding(.top, pin ? 280 : 430)
                }
            } else if t < GymCut.seedEnd {
                if !noCaption && !pin { caption(story.seed, t: t, from: GymCut.backEnd) }
            } else {
                endCard(t: t, from: GymCut.seedEnd)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    private func cue(_ name: String, _ t: Double, _ extra: [String: Any] = [:]) {
        var c = extra
        c["name"] = name
        c["t"] = t
        cues.append(c)
    }

    private func warm(_ s: inout Shot) {
        for _ in 0..<Int(2 * fps) {
            s.clock += 1 / fps
            _ = render(&s)
        }
    }

    // MARK: disegno

    private func render(_ s: inout Shot) -> CGImage? { render(&s, size: size, sk: skScale) }

    private func render(_ s: inout Shot, size: CGSize, sk: CGFloat) -> CGImage? {
        let w = Int(size.width * sk), h = Int(size.height * sk)
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false)
        desc.usage = [.renderTarget, .shaderRead]
        desc.storageMode = .private
        let row = (w * 4 + 255) / 256 * 256
        guard let tex = device.makeTexture(descriptor: desc),
              let buffer = device.makeBuffer(length: row * h, options: .storageModeShared),
              let cb = queue.makeCommandBuffer() else { return nil }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = tex
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.colorAttachments[0].storeAction = .store
        s.renderer.update(atTime: s.clock)
        if let p = s.camPos, let k = s.camScale {
            s.scene.cam.removeAllActions()
            s.scene.cam.position = p
            s.scene.cam.setScale(k)
        }
        s.renderer.render(withViewport: CGRect(x: 0, y: 0, width: w, height: h), commandBuffer: cb, renderPassDescriptor: pass)
        if let blit = cb.makeBlitCommandEncoder() {
            blit.copy(from: tex, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(), sourceSize: MTLSize(width: w, height: h, depth: 1),
                      to: buffer, destinationOffset: 0, destinationBytesPerRow: row, destinationBytesPerImage: row * h)
            blit.endEncoding()
        }
        cb.commit()
        cb.waitUntilCompleted()
        let data = Data(bytes: buffer.contents(), count: row * h)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: row,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    private func compose<O: View>(_ scene: WorldScene, _ img: CGImage?, t: Double, zoom: CGFloat, focus: CGPoint,
                                  dim: Bool = false, dimFrom: Double = Cut.worldsEnd, rain: Double = 0, flash: Double = 0,
                                  @ViewBuilder overlay: () -> O) -> some View {
        ZStack {
            Color(hex: 0xA0D9E5)
            ZStack {
                SkyView(scene: scene, time: 5000 + t)
                if let img {
                    Image(uiImage: UIImage(cgImage: img, scale: skScale, orientation: .up))
                        .resizable()
                        .colorMultiply(Color(uiColor: scene.light.color))
                }
            }
            .scaleEffect(zoom, anchor: UnitPoint(x: focus.x, y: focus.y))
            if rain > 0 { rainLayer(t: t, amount: rain) }
            if flash > 0 { Color.white.opacity(0.6 * flash) }
            // Il testo bianco resta leggibile su qualsiasi cielo.
            LinearGradient(stops: [.init(color: Color(hex: 0x0E2236, opacity: 0.38), location: 0),
                                   .init(color: .clear, location: 0.36),
                                   .init(color: .clear, location: 0.7),
                                   .init(color: Color(hex: 0x0E2236, opacity: 0.3), location: 1)],
                           startPoint: .top, endPoint: .bottom)
            if dim { Color(hex: 0x0E2236, opacity: 0.38 * ease((t - dimFrom) / 0.5)) }
            overlay()
        }
    }

    /// Pioggia fitta in diagonale, sempre uguale per lo stesso istante.
    private func rainLayer(t: Double, amount: Double) -> some View {
        Canvas { ctx, sz in
            func frac(_ x: Double) -> Double { x - floor(x) }
            for k in 0..<170 {
                let r1 = frac(sin(Double(k) * 12.9898) * 43758.5453)
                let r2 = frac(sin(Double(k) * 78.233) * 12345.678)
                let speed = 1.5 + r2 * 0.9
                let y = frac(r2 + t * speed) * (sz.height + 80) - 40
                let x = frac(r1 + y / sz.height * 0.1) * (sz.width + 40) - 20
                var p = Path()
                p.move(to: CGPoint(x: x, y: y))
                p.addLine(to: CGPoint(x: x - 6, y: y + 20 + r1 * 10))
                ctx.stroke(p, with: .color(.white.opacity((0.18 + 0.2 * r2) * amount)), lineWidth: 1.2)
            }
        }
    }

    // MARK: testi e interfaccia

    @ViewBuilder private func overlay(t: Double, day: Int) -> some View {
        ZStack(alignment: .top) {
            if let h = runHook, t >= Cut.holdEnd, t < (runDays == nil ? Cut.stormEnd : Cut.animalsEnd) {
                headline(h, size: 29).padding(.top, 96)
            }
            if t < Cut.holdEnd {
                hook(t: t, day: day)
            } else if runDays != nil && t >= Cut.animalsEnd {
                endCard(t: t, from: Cut.animalsEnd)
            } else if t < Cut.doneEnd {
                if !clean { caption("Read today →\nplant a seed 🌱", t: t, from: Cut.holdEnd) }
                doneCard(t: t, sub: "Day \((runDays ?? 60) + 1)")
                if t >= Cut.toastIn && (runDays == nil || t < Cut.welcome) {
                    toast(runDays == nil ? "✨ Rare golden cherry!" : "✨ Rare White cherry!", t: t, from: Cut.toastIn).padding(.top, 395)
                }
                if runDays != nil && t >= Cut.welcome { guestCard(t: t) }
            } else if t < Cut.animalsEnd {
                if !clean { caption("Your plants bring\nanimals to life 🦊", t: t, from: Cut.doneEnd) }
                if runDays != nil { guestCard(t: t) }
                else if t >= Cut.doneEnd + 1.4 { toast("🦌 New neighbors moved in!", t: t, from: Cut.doneEnd + 1.4).padding(.top, 420) }
            } else if t < Cut.stormEnd {
                if !clean { caption("Skip your reading…\nstorms roll in ⛈️", t: t, from: Cut.animalsEnd) }
                if t >= Cut.animalsEnd + 0.9 { bubble(t: t, from: Cut.animalsEnd + 0.9).padding(.top, 330) }
            } else if t < Cut.worldsEnd {
                if !clean { caption("6 worlds.\n300+ animals to collect.", t: t, from: Cut.stormEnd, pop: false) }
            } else {
                endCard(t: t)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    /// La scheda di benvenuto dell'app (WelcomeCard): chi è arrivato e quale pianta l'ha attirato.
    private func guestCard(t: Double) -> some View {
        let sp = animalByID["whitedeer"]!
        let lure = Lure(species: "cherry", rare: true, evolved: false, mature: false, day: (runDays ?? 21) + 1)
        let p = spring((t - Cut.welcome) / 0.55)
        // A metà schermo, non in fondo: nei Reels e nelle Storie l'ultimo terzo è coperto da didascalia e pulsante.
        return VStack {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        Image(uiImage: Thumbs.animal(sp, known: true)).resizable().scaledToFit()
                            .padding(8).frame(width: 70, height: 70)
                            .background(Theme.rarity(.rare).opacity(0.2), in: Circle())
                            .scaleEffect(0.4 + 0.6 * p)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(Lf(sp.feminine ? "È arrivata %@!" : "È arrivato %@!", "Snow"))
                                .font(.cozy(22, .bold)).foregroundStyle(Theme.ink)
                            Text(Lf(sp.feminine ? "Una %@, attirata %@." : "Un %@, attirato %@.", sp.name, lure.text))
                                .font(.cozy(15, .semibold)).foregroundStyle(Theme.ink.opacity(0.75))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "leaf.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.green)
                            .frame(width: 26, height: 26).background(Theme.green.opacity(0.15), in: Circle())
                        Text(L("Ogni pianta attira certi animali. Nel Sentiero vedi quali.")).font(.cozy(14)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14)
            .offset(y: (1 - p) * 300)
            .opacity(min(1, (t - Cut.welcome) / 0.15))
            Spacer()
        }
        .padding(.top, 276)
        .frame(width: size.width, height: size.height)
    }

    private func headline(_ s: String, size: CGFloat) -> some View {
        Text(s)
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineSpacing(-2)
            .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.55), radius: 0, x: 0, y: 2.5)
            .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.35), radius: 10, y: 4)
    }

    private func caption(_ s: String, t: Double, from: Double, pop: Bool = true) -> some View {
        let p = ease((t - from) / 0.28)
        return headline(s, size: 31)
            .scaleEffect(pop ? 0.86 + 0.14 * spring((t - from) / 0.45) : 1)
            .opacity(p)
            .padding(.top, 104)
            .padding(.horizontal, 20)
    }

    /// `-adHook "riga 1|riga 2"` sul timelapse della lettura: un titolo in prima persona, fisso in alto fino alla chiusura
    /// (formato "What 3 sober nights did to my fox's camp" di Tipple). Va con `-adClean YES`, che toglie le didascalie dei passi.
    private var runHook: String? {
        UserDefaults.standard.string(forKey: "adHook")?.replacingOccurrences(of: "|", with: "\n")
    }

    /// I primi tre secondi: la domanda e il contatore che corre.
    private func hook(t: Double, day: Int) -> some View {
        let done = t >= Cut.growEnd
        let beat = done ? spring((t - Cut.growEnd) / 0.5) : 0
        return VStack(spacing: 6) {
            if let h = runHook { headline(h, size: 29) } else if !clean { headline("60 days of reading,\nvisualized 📚", size: 31) }
            Text("DAY \(day)")
                .font(.system(size: 64, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(done
                    ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xFFF3C4), Theme.gold], startPoint: .top, endPoint: .bottom))
                    : AnyShapeStyle(Color.white))
                .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.55), radius: 0, y: 3)
                .shadow(color: done ? Theme.gold.opacity(0.7) : .clear, radius: 18)
                .scaleEffect(1 + 0.18 * beat * (1 - min(1, (t - Cut.growEnd) / 1)))
        }
        .padding(.top, clean && runHook == nil ? 120 : 96)
    }

    /// La card dell'abitudine con il bottone "Done": entra, viene toccata, esce.
    private func doneCard(t: Double, cardIn: Double = Cut.cardIn, tap: Double = Cut.tap, cardOut: Double = Cut.cardOut,
                          icon: String = "📖", title: String = "Read 10 pages", sub: String = "Day 61") -> some View {
        let inP = spring((t - cardIn) / 0.5)
        let outP = ease((t - cardOut) / 0.35)
        let tapped = t >= tap
        let press = t >= tap && t < tap + 0.14
        return HStack(spacing: 12) {
            Text(icon).font(.system(size: 26)).fixedSize()
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                    .lineLimit(1).fixedSize()
                Text(sub).font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundStyle(Theme.ink.opacity(0.5))
            }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Image(systemName: tapped ? "checkmark" : "leaf.fill").font(.system(size: 15, weight: .heavy))
                Text(tapped ? "Done!" : "Done").font(.system(size: 17, weight: .heavy, design: .rounded))
                    .lineLimit(1).fixedSize()
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .background(Capsule().fill(tapped ? Theme.gold : Theme.green))
            .scaleEffect(press ? 0.88 : 1)
            .overlay { if t >= tap && t < tap + 0.6 { ripple(t - tap) } }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
        .shadow(color: Color(hex: 0x10202A, opacity: 0.22), radius: 16, y: 8)
        .padding(.horizontal, 16)
        .offset(y: (1 - inP) * 260 + outP * 300)
        .opacity(t < cardIn ? 0 : 1)
        .padding(.top, 360)
    }

    private func ripple(_ dt: Double) -> some View {
        let p = dt / 0.6
        return Circle()
            .stroke(.white.opacity(0.9 * (1 - p)), lineWidth: 3)
            .frame(width: 30 + 70 * p, height: 30 + 70 * p)
    }

    private func toast(_ s: String, t: Double, from: Double) -> some View {
        let p = spring((t - from) / 0.5)
        return Text(s)
            .font(.system(size: 18, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Capsule().fill(.white))
            .overlay(Capsule().stroke(Theme.gold.opacity(0.8), lineWidth: 2))
            .shadow(color: Color(hex: 0x10202A, opacity: 0.2), radius: 14, y: 6)
            .scaleEffect(0.6 + 0.4 * p)
            .opacity(min(1, (t - from) / 0.15))
    }

    private func bubble(t: Double, from: Double, text: String = "Come back, or I'll\nhave to leave! 🥺") -> some View {
        let p = spring((t - from) / 0.5)
        return Text(text)
            .font(.system(size: 20, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white))
            .rotationEffect(.degrees(-4))
            .shadow(color: Color(hex: 0x10202A, opacity: 0.25), radius: 14, y: 6)
            .scaleEffect(0.5 + 0.5 * p)
            .opacity(min(1, (t - from) / 0.12))
    }

    private func endCard(t: Double, from: Double = Cut.worldsEnd, tagline: String = "Grow your island,\none habit a day.") -> some View {
        let a = spring((t - from - 0.1) / 0.6)
        let b = spring((t - from - 0.45) / 0.6)
        let c = spring((t - from - 0.85) / 0.6)
        let pulse = 1 + 0.035 * sin(max(0, t - from - 1.4) * 5)
        return VStack(spacing: 14) {
            HStack(spacing: 10) {
                IsleMark(size: 62)
                Text("Isle")
                    .font(.system(size: 58, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, Color(hex: 0xFFF1D6)], startPoint: .top, endPoint: .bottom))
            }
            .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.4), radius: 12, y: 4)
            .scaleEffect(0.7 + 0.3 * a)
            .opacity(min(1, a * 1.5))
            headline(tagline, size: 27)
                .opacity(min(1, b * 1.5))
                .offset(y: (1 - b) * 20)
            Spacer().frame(height: 150)
            VStack(spacing: 8) {
                Text("Start your island")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 34)
                    .padding(.vertical, 17)
                    .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0x6DBA63), Theme.green], startPoint: .top, endPoint: .bottom)))
                    .overlay(Capsule().stroke(.white.opacity(0.6), lineWidth: 2))
                    .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.35), radius: 14, y: 6)
                    .scaleEffect(pulse)
                Text("on the App Store")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .shadow(color: Color(hex: 0x0B1A2A, opacity: 0.5), radius: 4, y: 1)
            }
            .scaleEffect(0.7 + 0.3 * c)
            .opacity(min(1, c * 1.5))
        }
        .padding(.top, 120)
    }

    // MARK: curve

    private func ease(_ x: Double) -> Double {
        let p = min(1, max(0, x))
        return 1 - pow(1 - p, 3)
    }

    /// Un rimbalzo leggero: supera di poco e torna.
    private func spring(_ x: Double) -> Double {
        let p = min(1, max(0, x))
        return 1 - pow(2, -9 * p) * cos(p * .pi * 2.6)
    }
}

private extension Date {
    /// Le 8 del mattino di quel giorno: le risposte cadono sempre nello stesso giorno di calendario.
    var startOfDayish: Date { Clock.calendar.startOfDay(for: self).addingTimeInterval(8 * 3600) }
}
#endif

#if DEBUG
/// Una casella dell'isola vista dall'alto: un rombo.
private struct Diamond: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.midY))
        p.closeSubpath()
        return p
    }
}
#endif


#if DEBUG
// MARK: - Il fotogramma del banner

/// Il cielo viola del banner dell'App Store: aurora che ondeggia, stelle che brillano, la luna, il logo,
/// la Balena del cielo che attraversa e una stella cadente. `t` va da 0 a `loop` e torna uguale.
private struct HeaderFrame: View {
    let t: Double
    let loop: Double
    let whale: [UIImage]

    /// Una fase che fa `k` giri interi nel loop: ogni seno costruito così si richiude.
    private func ph(_ k: Double) -> Double { 2 * .pi * k * t / loop }

    private struct Dot { let x, y, r, k, o: Double; let warm: Bool }
    private static let dots: [Dot] = (0..<95).map { i in
        var g = RNG("hdr\(i)")
        let y: Double = g.range(0.02, 0.98)
        return Dot(x: g.range(0.01, 0.99), y: y, r: g.range(0.9, 2.6) * (y < 0.6 ? 1 : 0.8), k: Double(Int(g.range(2, 9))), o: g.range(0, 6.28), warm: g.range(0, 1) < 0.7)
    }

    var body: some View {
        ZStack {
            LinearGradient(stops: [.init(color: Color(hex: 0x1E1740), location: 0), .init(color: Color(hex: 0x33265A), location: 0.38),
                                   .init(color: Color(hex: 0x4A3160), location: 0.7), .init(color: Color(hex: 0x5E3D63), location: 1)],
                           startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in aurora(ctx, size) }.blendMode(.screen)
            Canvas { ctx, size in stars(ctx, size) }
            Canvas { ctx, size in shooting(ctx, size) }
            whaleLayer
            moon
            logo
        }
        .frame(width: 1920, height: 1080)
    }

    private func aurora(_ ctx: GraphicsContext, _ size: CGSize) {
        var ctx = ctx
        ctx.addFilter(.blur(radius: 30))
        let bands: [(UInt32, Double, Double, Double, Double)] = [
            (0x5FE8C8, 0.17, 0.20, 1, 0.0), (0x58C8E8, 0.23, 0.17, -1, 1.9), (0xA98CFF, 0.30, 0.16, 1, 3.6), (0x7A6BE0, 0.36, 0.12, -1, 5.0),
        ]
        for (hex, baseY, depthY, dir, off) in bands {
            let base = size.height * baseY, depth = size.height * depthY
            var top: [CGPoint] = []
            for k in 0...64 {
                let u = Double(k) / 64
                let y = base + sin(u * 6.5 + dir * ph(1) + off) * size.height * 0.07
                    + sin(u * 15 - dir * ph(2) + off * 2) * size.height * 0.026
                    + sin(u * 3 + ph(1) * 0.0 + off) * size.height * 0.02
                top.append(CGPoint(x: size.width * (u * 1.1 - 0.05), y: y))
            }
            var p = Path()
            p.move(to: top[0])
            for q in top.dropFirst() { p.addLine(to: q) }
            for q in top.reversed() {
                let u = q.x / size.width
                p.addLine(to: CGPoint(x: q.x, y: q.y + depth * (0.72 + 0.28 * sin(u * 23 + dir * ph(3) + off))))
            }
            p.closeSubpath()
            let c = Color(hex: hex)
            let a = 0.52 + 0.18 * sin(ph(2) + off)
            ctx.fill(p, with: .linearGradient(Gradient(stops: [.init(color: c.opacity(0), location: 0), .init(color: c.opacity(a), location: 0.22),
                                                               .init(color: c.opacity(a * 0.45), location: 0.6), .init(color: c.opacity(0), location: 1)]),
                                             startPoint: CGPoint(x: 0, y: base - size.height * 0.06), endPoint: CGPoint(x: 0, y: base + depth)))
        }
        // I raggi verticali che danno all'aurora l'aria di una tenda.
        var rays = ctx
        rays.addFilter(.blur(radius: 10))
        for i in 0..<26 {
            var g = RNG("ray\(i)")
            let x0: Double = g.range(0, 1), w: Double = g.range(10, 34), k = Double(Int(g.range(1, 4))), o: Double = g.range(0, 6.28)
            let x = size.width * (x0 + 0.012 * sin(ph(1) + o))
            let a = 0.07 + 0.08 * (0.5 + 0.5 * sin(ph(k) + o))
            let r = CGRect(x: x, y: size.height * 0.13, width: w, height: size.height * 0.3)
            rays.fill(Path(r), with: .linearGradient(Gradient(colors: [Color(hex: 0x8FF5DA).opacity(0), Color(hex: 0x8FF5DA).opacity(a), Color(hex: 0xB9A2FF).opacity(0)]),
                                                     startPoint: CGPoint(x: 0, y: r.minY), endPoint: CGPoint(x: 0, y: r.maxY)))
        }
    }

    private func stars(_ ctx: GraphicsContext, _ size: CGSize) {
        for d in Self.dots {
            let a = 0.35 + 0.65 * (0.5 + 0.5 * sin(ph(d.k) + d.o))
            let c = d.warm ? Color(hex: 0xFFE2B0) : Color(hex: 0xFFF6E6)
            let p = CGPoint(x: d.x * size.width, y: d.y * size.height)
            let halo = d.r * 3.4
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - halo, y: p.y - halo, width: halo * 2, height: halo * 2)), with: .color(c.opacity(0.08 * a)))
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - d.r, y: p.y - d.r, width: d.r * 2, height: d.r * 2)), with: .color(c.opacity(a)))
        }
    }

    /// Una stella cadente a metà loop, lontana dal logo.
    private func shooting(_ ctx: GraphicsContext, _ size: CGSize) {
        let u = (t - loop * 0.62) / 0.9
        guard u > 0, u < 1 else { return }
        let from = CGPoint(x: size.width * 0.20, y: size.height * 0.10), to = CGPoint(x: size.width * 0.36, y: size.height * 0.30)
        let head = CGPoint(x: from.x + (to.x - from.x) * u, y: from.y + (to.y - from.y) * u)
        let tailU = max(0, u - 0.28)
        let tail = CGPoint(x: from.x + (to.x - from.x) * tailU, y: from.y + (to.y - from.y) * tailU)
        var p = Path(); p.move(to: tail); p.addLine(to: head)
        let a = sin(u * .pi)
        ctx.stroke(p, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF2D9).opacity(0), Color(hex: 0xFFF2D9).opacity(a)]), startPoint: tail, endPoint: head),
                   style: StrokeStyle(lineWidth: 4, lineCap: .round))
        ctx.fill(Path(ellipseIn: CGRect(x: head.x - 5, y: head.y - 5, width: 10, height: 10)), with: .color(Color(hex: 0xFFF6E6).opacity(a)))
    }

    /// La Balena del cielo attraversa da sinistra a destra, bassa, una volta per loop: entra ed esce fuori campo.
    @ViewBuilder private var whaleLayer: some View {
        if !whale.isEmpty {
            let u = t / loop
            let x = 1920 * (-0.16 + 1.32 * u)
            let y = 1080 * 0.70 + sin(ph(3)) * 22
            let frame = whale[Int(t * 5) % whale.count]
            Image(uiImage: frame)
                .resizable().interpolation(.high)
                .frame(width: 430, height: 430 * frame.size.height / max(1, frame.size.width))
                .rotationEffect(.degrees(sin(ph(3) + 1.2) * 3))
                .shadow(color: Color(hex: 0xB9A2FF, opacity: 0.5), radius: 30)
                .opacity(0.92)
                .position(x: x, y: y)
        }
    }

    private var moon: some View {
        let glow = 0.5 + 0.5 * sin(ph(2))
        return ZStack {
            Circle().fill(RadialGradient(colors: [Color(hex: 0xFFD98A, opacity: 0.38 + 0.10 * glow), Color(hex: 0xFFD98A, opacity: 0)], center: .center, startRadius: 4, endRadius: 150))
                .frame(width: 300, height: 300)
            // Falce: un disco chiaro con un morso del colore del cielo.
            Circle().fill(LinearGradient(colors: [Color(hex: 0xFFF0C4), Color(hex: 0xFFC978)], startPoint: .top, endPoint: .bottom))
                .frame(width: 84, height: 84)
                .mask {
                    ZStack {
                        Rectangle().fill(.white)
                        Circle().fill(.black).frame(width: 78, height: 78).offset(x: 24, y: -14)
                    }
                    .compositingGroup().luminanceToAlpha()
                }
        }
        .position(x: 1920 * 0.77, y: 1080 * 0.30 + sin(ph(1)) * 6)
    }

    private var logo: some View {
        let bob = sin(ph(2)) * 7
        return HStack(spacing: 22) {
            IsleMark(size: 150).offset(y: bob)
            Text("Isle")
                .font(.system(size: 132, weight: .heavy, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.white, Color(hex: 0xFFEBC8)], startPoint: .top, endPoint: .bottom))
        }
        .shadow(color: Color(hex: 0x0B0820, opacity: 0.45), radius: 22, y: 8)
        .position(x: 1920 * 0.50, y: 1080 * 0.34)
    }
}
#endif
