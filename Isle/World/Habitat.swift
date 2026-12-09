import Foundation

/// I mondi tra cui scegliere: ognuno ha le sue zone, le sue piante, i suoi animali e il suo terreno.
/// Gli id di piante e animali sono unici fra tutti i mondi, così le ricerche per id restano globali.
enum Habitat: String, CaseIterable, Identifiable {
    case forest, prehistoric, savanna, arctic, zen, farm, village, santa

    var id: String { rawValue }

    var name: String {
        switch self {
        case .forest: return L("Foresta")
        case .prehistoric: return L("Isola preistorica")
        case .savanna: return L("Savana")
        case .arctic: return L("Terre dei ghiacci")
        case .zen: return L("Giardino zen")
        case .farm: return L("Fattoria")
        case .village: return L("Villaggio")
        case .santa: return L("Villaggio di Babbo Natale")
        }
    }

    var blurb: String {
        switch self {
        case .forest: return L("Querce, ciliegi, cervi, lucciole.")
        case .prehistoric: return L("Felci giganti, ambra e dinosauri cuccioli.")
        case .savanna: return L("Acacie, baobab, zebre e leoni.")
        case .arctic: return L("Neve, aurora, foche e orsi polari.")
        case .zen: return L("Bambù, carpe koi, lanterne e panda rossi.")
        case .farm: return L("Frutteti, mulini, mucche e galline.")
        case .village: return L("Capanne, botteghe, la piazza e il campanile.")
        case .santa: return L("Neve, pan di zenzero, elfi e renne.")
        }
    }

    /// Si può scegliere solo un mondo che ha già piante e animali.
    var ready: Bool { !species.isEmpty }

    var phases: [Phase] {
        switch self {
        case .forest: return forestPhases
        case .prehistoric: return prehistoricPhases
        case .savanna: return savannaPhases
        case .arctic: return arcticPhases
        case .zen: return zenPhases
        case .farm: return farmPhases
        case .village: return villagePhases
        case .santa: return santaPhases
        }
    }

    var species: [Species] {
        switch self {
        case .forest: return forestSpecies
        case .prehistoric: return prehistoricSpecies
        case .savanna: return savannaSpecies
        case .arctic: return arcticSpecies
        case .zen: return zenSpecies
        case .farm: return farmSpecies
        case .village: return villageSpecies
        case .santa: return santaSpecies
        }
    }

    var flora: [Flora] {
        switch self {
        case .forest: return forestFlora
        case .prehistoric: return prehistoricFlora
        case .savanna: return savannaFlora
        case .arctic: return arcticFlora
        case .zen: return zenFlora
        case .farm: return farmFlora
        case .village: return villageFlora
        case .santa: return santaFlora
        }
    }

    var animals: [AnimalSpecies] {
        switch self {
        case .forest: return forestAnimals
        case .prehistoric: return prehistoricAnimals
        case .savanna: return savannaAnimals
        case .arctic: return arcticAnimals
        case .zen: return zenAnimals
        case .farm: return farmAnimals
        case .village: return villageAnimals
        case .santa: return santaAnimals
        }
    }

    func phase(for day: Int) -> Phase { phases.last { day >= $0.from } ?? phases[0] }

    /// La specie dello stagno con cui nasce l'isola.
    var source: String {
        switch self {
        case .forest: return "source"
        case .prehistoric: return "source-pre"
        case .savanna: return "source-sav"
        case .arctic: return "source-arc"
        case .zen: return "source-zen"
        case .farm: return "source-farm"
        case .village: return "source-village"
        case .santa: return "source-santa"
        }
    }

    var sourceName: String {
        switch self {
        case .forest: return L("Stagno sorgente")
        case .prehistoric: return L("Pozza dell'ambra")
        case .savanna: return L("Oasi sorgente")
        case .arctic: return L("Sorgente calda")
        case .zen: return L("Vasca di pietra")
        case .farm: return L("Fontanile")
        case .village: return L("Lavatoio")
        case .santa: return L("Fontana ghiacciata")
        }
    }

    /// Il cratere guarito: in ogni mondo diventa acqua, ma un'acqua diversa.
    var healedCrater: String {
        switch self {
        case .forest: return L("Il cratere è guarito: ora è un laghetto di ninfee.")
        case .prehistoric: return L("Il cratere è guarito: ora è una sorgente calda. Questa volta non si estingue nessuno.")
        case .savanna: return L("Il cratere è guarito: ora è una pozza dove gli animali vengono a bere.")
        case .arctic: return L("Il meteorite ha sciolto il ghiaccio: ora è una sorgente termale.")
        case .zen: return L("Il cratere è guarito: ora è un laghetto di fiori di loto.")
        case .farm: return L("Il cratere è guarito: ora è uno stagno dove le anatre fanno il bagno.")
        case .village: return L("Il cratere è guarito: ora è il laghetto del paese.")
        case .santa: return L("Il meteorite ha sciolto la neve: ora è una pozza calda dove tutti si scaldano le zampe.")
        }
    }

    /// L'animale di riserva se le prime due piante non ne attirano nessuno.
    var firstGuest: String {
        switch self {
        case .forest: return "rabbit"
        case .prehistoric: return "compsognathus"
        case .savanna: return "dikdik"
        case .arctic: return "arctichare"
        case .zen: return "pika"
        case .farm: return "hen"
        case .village: return "cat"
        case .santa: return "snowbunny"
        }
    }

    /// Le lucciole di sola atmosfera che si accendono ogni notte.
    var nightFly: String? {
        switch self {
        case .forest, .savanna, .zen, .farm, .village: return "firefly"
        case .prehistoric: return "glowbeetle"
        case .arctic, .santa: return nil
        }
    }

    /// Dove la pioggia e i temporali arrivano come neve e bufere.
    var snowy: Bool { self == .arctic || self == .santa }

    /// L'isola d'esempio della scelta del mondo: composta a mano, sempre uguale.
    var showcase: Showcase {
        switch self {
        case .forest: return .magic
        case .prehistoric: return .prehistoric
        case .savanna: return .savanna
        case .arctic: return .arctic
        case .zen: return .zen
        case .farm: return .farm
        case .village: return .village
        case .santa: return .santa
        }
    }

    var terrain: Terrain {
        switch self {
        case .forest:
            return Terrain(top: [0x8DC56A, 0x88C066, 0x93CA6F, 0x86BE62],
                           left: [0xC99A66, 0xA77A52, 0x6E8C8A], right: [0xA97B52, 0x87603F, 0x557775], grit: 0x7A5A3E,
                           rock: [0x7E5A52, 0x644452, 0x4A3244], rockDark: 0x2A1C30, rockLit: 0xF2C9B0, surface: .grass)
        case .prehistoric:
            return Terrain(top: [0x8FBF5A, 0x86B754, 0x97C462, 0x80B250],
                           left: [0xE2C58E, 0x8A6A5A, 0x4A3E46], right: [0xC8A874, 0x6E5248, 0x3A3038], grit: 0x3A2E30,
                           rock: [0x5A4446, 0x463238, 0x30242C], rockDark: 0x180F16, rockLit: 0xFFA05A, surface: .fern)
        case .savanna:
            return Terrain(top: [0xDDBE68, 0xD6B660, 0xE2C470, 0xD2B05A],
                           left: [0xD9844A, 0xB4633A, 0x7E5A50], right: [0xBE6E3E, 0x97502E, 0x664644], grit: 0x7A3A22,
                           rock: [0xA0603E, 0x84483A, 0x5E3434], rockDark: 0x3A1A1A, rockLit: 0xFFD2A0, surface: .dry)
        case .arctic:
            return Terrain(top: [0xF3F7FB, 0xEDF3F9, 0xF6F9FC, 0xE9F0F7],
                           left: [0xCFE4F2, 0x9DBFDA, 0x6E8EB0], right: [0xB2D0E6, 0x80A6C6, 0x56769A], grit: 0x5A7A9E,
                           rock: [0x7A8CAA, 0x5C6C8E, 0x404C6C], rockDark: 0x1E2640, rockLit: 0xD8F0FF, surface: .snow)
        case .zen:
            return Terrain(top: [0x9CC47A, 0x96BE74, 0xA2CA80, 0x90B86E],
                           left: [0xB89A74, 0x8A7460, 0x5E6670], right: [0x9C805E, 0x725E4C, 0x4A525C], grit: 0x5A4A3E,
                           rock: [0x7A7A84, 0x5E5E6A, 0x44444E], rockDark: 0x22222A, rockLit: 0xF2D8C8, surface: .moss)
        case .farm:
            return Terrain(top: [0x9ACB5E, 0x94C558, 0xA2D266, 0x8EBF54],
                           left: [0xC8945A, 0x9A6A44, 0x6A5444], right: [0xAA7A4A, 0x7E5636, 0x564034], grit: 0x6A4A2E,
                           rock: [0x8A6A54, 0x6E5244, 0x523C34], rockDark: 0x2A1C18, rockLit: 0xFFD8A8, surface: .meadow)
        case .village:
            return Terrain(top: [0xA6CC6E, 0xA0C668, 0xAED276, 0x9AC062],
                           left: [0xC2A47A, 0x94785A, 0x6A5A50], right: [0xA4885E, 0x7A6248, 0x564840], grit: 0x6E5A44,
                           rock: [0x8E8478, 0x706860, 0x524C4A], rockDark: 0x2A2624, rockLit: 0xFFE2B8, surface: .meadow)
        case .santa:
            return Terrain(top: [0xF6F9FC, 0xF0F5FA, 0xF9FBFD, 0xECF2F8],
                           left: [0xD6E6F2, 0xA8C2DA, 0x7A8EAE], right: [0xBAD2E6, 0x8CA8C4, 0x62769A], grit: 0x6A82A2,
                           rock: [0x7A6A7A, 0x5E5066, 0x44384E], rockDark: 0x221A2E, rockLit: 0xFFE2C8, surface: .snow)
        }
    }
}

extension Habitat {
    /// Nei due villaggi si costruisce invece di piantare, e ci vivono abitanti: cambiano le parole, non le regole.
    var built: Bool { self == .village || self == .santa }

    /// La stessa frase, con le parole del villaggio dove servono. Si usa così: `L(land.word("Piante"))`.
    func word(_ key: String) -> String { built ? (builtWords[key] ?? key) : key }
}

extension AnimalSpecies {
    /// Il mondo in cui vive questa specie.
    var land: Habitat { Habitat.allCases.first { h in h.animals.contains { $0.id == id } } ?? .forest }
}

private let builtWords: [String: String] = [
    "È spuntato qualcosa di raro: %@.": "È comparso qualcosa di raro: %@.",
    "Spuntato da solo il giorno %d": "Comparso da solo il giorno %d",
    "Le piante che cercava non bastavano più": "Gli edifici che cercava non bastavano più",
    "Semi e animali": "Semi e abitanti",
    "Scegli tu cosa piantare. Ogni pianta attira animali diversi: la quercia porta scoiattoli, i fiori portano conigli. Più l'isola cresce, più animali ci stanno.": "Scegli tu cosa costruire. Ogni edificio attira abitanti diversi: chi ci vive, chi ci lavora e qualche animale curioso. Più l'isola cresce, più abitanti ci stanno.",
    "Ogni tanto un seme sboccia in una variante rara. È l'unico modo per attirare gli animali rari: chissà chi arriverà.": "Ogni tanto un seme diventa una variante rara. È l'unico modo per attirare gli abitanti rari: chissà chi arriverà.",
    "Hai %d semi per cominciare. Piantali e guarda cosa succede.": "Hai %d semi per cominciare. Usali e guarda cosa succede.",
    "Pianta i primi semi": "Usa i primi semi",
    "Ogni pianta attira certi animali. Nel Sentiero vedi quali.": "Ogni edificio attira certi abitanti. Nel Sentiero vedi quali.",
    "A volte un seme diventa una variante rara: è l'unico modo per attirare gli animali rari.": "A volte un seme diventa una variante rara: è l'unico modo per attirare gli abitanti rari.",
    "Pianta il tuo seme": "Usa il tuo seme",
    "Pianta i tuoi %d semi": "Usa i tuoi %d semi",
    "Hai un seme. Se non lo pianti entro domani, lo pianta il vento.": "Hai un seme. Se non lo usi entro domani, ci pensa il vento.",
    "Gli animali si riparano e non ne arrivano di nuovi.": "Gli abitanti si riparano e non ne arrivano di nuovi.",
    "Alcuni animali se ne vanno e il Sentiero si ferma.": "Alcuni abitanti se ne vanno e il Sentiero si ferma.",
    "Gli animali se ne vanno tutti.": "Gli abitanti se ne vanno tutti.",
    "Una pianta": "Un edificio",
    "Fino a %d piante": "Fino a %d edifici",
    "Un animale lascerebbe l'isola": "Un abitante lascerebbe l'isola",
    "Fino a %d animali lascerebbero l'isola": "Fino a %d abitanti lascerebbero l'isola",
    "rare.m": "built.rare.m",
    "rare.f": "built.rare.f",
    "Piante": "Edifici",
    "Animali": "Abitanti",
    "1 pianta": "1 edificio",
    "%d piante": "%d edifici",
    "1 animale": "1 abitante",
    "%d animali": "%d abitanti",
    "Piantato da te il giorno %d": "Costruito da te il giorno %d",
    "%@ che pianti, dopo %d giorni": "%@ che costruisci, dopo %d giorni",
    "Animale da scoprire": "Abitante da scoprire",
    "Rendono l'isola viva, ma non contano tra i suoi animali.": "Rendono l'isola viva, ma non contano tra i suoi abitanti.",
    "Ancora nessuno. Pianta fiori e alberi: i primi visitatori arrivano presto.": "Ancora nessuno. Costruisci le prime case: i primi abitanti arrivano presto.",
    "Cosa pianti?": "Cosa costruisci?",
    "Dove vuoi piantare %@?": "Dove vuoi costruire %@?",
    "Attira un animale Speciale: %@": "Attira un abitante Speciale: %@",
    "%@ %@ che pianti %@ dopo %d giorni": "%@ %@ che costruisci %@ dopo %d giorni",
    "Ha cominciato a piovere. Gli animali cercano riparo.": "Ha cominciato a piovere. Gli abitanti cercano riparo.",
    "Pioggia e vento: %d animale se n'è andato.": "Pioggia e vento: %d abitante se n'è andato.",
    "Pioggia e vento: %d animali se ne sono andati.": "Pioggia e vento: %d abitanti se ne sono andati.",
]

/// I colori della terra di un mondo: la superficie delle caselle, i loro fianchi e la roccia sotto l'isola.
struct Terrain {
    enum Surface { case grass, fern, dry, snow, moss, meadow }
    let top: [UInt32]
    let left: [UInt32]
    let right: [UInt32]
    let grit: UInt32
    let rock: [UInt32]
    let rockDark: UInt32
    let rockLit: UInt32
    let surface: Surface
}

let allSpecies: [Species] = Habitat.allCases.flatMap(\.species)
let allAnimals: [AnimalSpecies] = Habitat.allCases.flatMap(\.animals)
let allFlora: [Flora] = Habitat.allCases.flatMap(\.flora)

let evolutions: [String: Evolution] = [forestEvolutions, prehistoricEvolutions, savannaEvolutions, arcticEvolutions, zenEvolutions, farmEvolutions, villageEvolutions, santaEvolutions]
    .reduce(into: [:]) { all, part in all.merge(part) { a, _ in a } }

/// Per articoli e accordi: "la prima Sequoia", "i primi Equiseti".
let feminineSpecies: Set<String> = ["oak", "birch", "spring", "waterfall", "lantern", "ancientoak",
                                    "treefern", "cycad", "magnolia", "hotspring", "araucaria", "sequoia", "cave", "lagoon",
                                    "lavapool", "swamp", "ancientfern",
                                    "acacia", "goldgrass", "aloe", "marula", "waterhole", "palm", "greengrass", "kopje",
                                    "umbrella", "lionrock", "mudpool", "storystones", "silveroasis",
                                    "floe", "cliff",
                                    "azalea", "stonelantern", "bamboofountain", "teahouse", "pagoda",
                                    "haybale", "barn", "vineyard", "carousel", "wishfountain", "hydrangea", "carrots", "pumpkins",
                                    "hut", "woodshed", "woodhouse", "squareoak", "stonehouse", "forge", "inn",
                                    "squarefountain", "clocktower",
                                    "elftent", "giftpile", "gingerhouse", "reindeerstable", "letterbox", "toyworkshop", "icerink",
                                    "chestnutstall", "sleighshed", "icecarousel", "santahouse", "polarstar"]
let pluralSpecies: Set<String> = ["flowers", "glowshroom", "horsetail", "kopje", "moonflower", "storystones",
                                  "lichen", "cloudberry", "tundra", "auroraflower",
                                  "zenstones", "lotus", "hydrangea", "hozuki",
                                  "carrots", "sunflower", "tomatoes", "pumpkins"]
let feminineAnimals: Set<String> = ["meganeura", "ammonite", "giantammonite", "maiasaura",
                                    "savbutterfly", "leopardtortoise", "sunbird", "zebra", "gazelle", "fisheagle", "giraffe",
                                    "oxpecker", "blackpanther", "stargiraffe", "emeraldsunbird", "goldzebra", "silvergazelle",
                                    "whitegiraffe",
                                    "snowbutterfly", "arctichare", "arcticfox", "ptarmigan", "seal", "puffin", "reindeer", "tern",
                                    "orca", "aurorafox", "frostlynx", "silverreindeer", "auroraorca", "silverhare", "bluefox",
                                    "goldptarmigan", "whiteseal", "goldreindeer", "goldpuffin", "siberiantiger", "leopardseal", "beardedseal",
                                    "snowgoose", "humpback", "seaotter", "borealowl",
                                    "zenbutterfly", "variedtit", "wagtail", "koi", "egret", "turtledove", "crane", "phoenix",
                                    "yellowwagtail", "goldkoi", "silvercrane", "azuremagpie", "pondturtle",
                                    "akatombo", "giantsalamander", "treefrog", "jadecrane",
                                    "farmbutterfly", "hen", "whiteduck", "sheep", "goat", "cow", "magpie",
                                    "goldenhen", "mooncow", "silkie", "cintapig", "goldduck", "blacksheep", "highlandcow",
                                    "farmgoose", "littleowl", "swallow", "brownhare", "coypu", "stonemarten", "greattit",
                                    "vanessa", "kid", "villagegoose", "chimneystork", "jackdaw", "whitedove", "bluetit",
                                    "blackstork", "snail", "weasel",
                                    "coaltit", "sleighreindeer", "letterdove", "snowowlet", "rednose", "starreindeer",
                                    "snowfox", "silverfox", "goldtit", "goldreindeerkid", "crestedtit",
                                    "farmer", "grandma", "child", "clockmaker"]

/// Due righe sulle abitudini di ogni specie, per la sua scheda.
let animalHabits: [String: String] = [forestHabits, prehistoricHabits, savannaHabits, arcticHabits, zenHabits, farmHabits, villageHabits, santaHabits]
    .reduce(into: [:]) { all, part in all.merge(part) { a, _ in a } }

extension Habit {
    var land: Habitat { Habitat(rawValue: habitat) ?? .forest }
}
