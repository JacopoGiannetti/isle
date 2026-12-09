import SwiftUI

/// Il calendario dell'isola: sopra il cielo del suo mondo, una cartolina con l'isola e i tuoi numeri,
/// i traguardi da collezionare come timbri, e il mese dove ogni giorno mostra quello che hai piantato.
struct HabitCalendar: View {
    let habit: Habit
    let world: World
    /// Il mese che stai guardando, come posizione in `Log.months` (dal primo al mese in corso).
    @State private var page: Int?
    /// Da che parte entra il mese nuovo: avanti nel tempo da destra, indietro da sinistra.
    @State private var forward = true
    @State private var photo: UIImage?

    private var zone: Double { Double(habit.land.phase(for: world.pathDay).index - 1) }

    var body: some View {
        let log = Log(habit)
        let months = log.months
        let index = min(page ?? months.count - 1, months.count - 1)
        let dark = PathBackdrop.isDark(zone)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Calendario")).font(.cozy(24, .bold)).foregroundStyle(dark ? .white : Theme.ink)
                    Text(habit.title + L(" · ") + habit.rhythm.label).font(.cozy(14, .semibold))
                        .foregroundStyle(dark ? Color.white.opacity(0.8) : Theme.deep).lineLimit(1)
                }
                .shadow(color: .black.opacity(dark ? 0.3 : 0), radius: 4, y: 1)
                Postcard(photo: photo, day: world.pathDay, log: log, weekly: habit.rhythm.isWeekly)
                Trophies(list: log.trophies(world), dark: dark)
                if let month = months[safe: index] {
                    monthCard(month, index: index, of: months.count, log)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 34)
        }
        .background { PathBackdrop(land: habit.land, zone: zone, fps: 12).ignoresSafeArea() }
        .task { if photo == nil { photo = Thumbs.isle(world) } }
    }

    // MARK: il mese

    private func monthCard(_ start: Date, index: Int, of count: Int, _ log: Log) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                arrow("chevron.left", enabled: index > 0, label: L("Mese precedente")) { go(index - 1, count) }
                Spacer(minLength: 0)
                VStack(spacing: 0) {
                    Text(Log.monthName(start)).font(.book(22, .bold)).foregroundStyle(Theme.ink)
                    Text(Log.year(start)).font(.cozy(12, .semibold)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                arrow("chevron.right", enabled: index < count - 1, label: L("Mese successivo")) { go(index + 1, count) }
            }
            // Pagine vere da sfogliare: così il dito in verticale scorre sempre la scheda, anche partendo dai giorni.
            TabView(selection: Binding(get: { index }, set: { page = $0 })) {
                ForEach(Array(log.months.enumerated()), id: \.offset) { i, m in
                    grid(m, log).frame(maxHeight: .infinity, alignment: .top).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 18 + CGFloat(log.rows(start).count) * (DayCell.side + 5))
            .animation(.spring(duration: 0.35), value: index)
            tally(start, log)
        }
        .padding(16)
        .glass(26, tint: 0.9)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .sensoryFeedback(.selection, trigger: index)
    }

    private func go(_ to: Int, _ count: Int) {
        guard (0..<count).contains(to) else { return }
        let current = page ?? count - 1
        forward = to > current
        withAnimation(.spring(duration: 0.38, bounce: 0.12)) { page = to }
    }

    private func arrow(_ icon: String, enabled: Bool, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.ink.opacity(enabled ? 0.7 : 0.18))
                .frame(width: 38, height: 38)
                .background(Circle().fill(Theme.track.opacity(enabled ? 0.8 : 0.4)))
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private func grid(_ start: Date, _ log: Log) -> some View {
        let rows = log.rows(start)
        let weekly = habit.rhythm.isWeekly
        return VStack(spacing: 5) {
            HStack(spacing: 5) {
                ForEach(Array(Log.weekdays.enumerated()), id: \.offset) { _, s in
                    Text(s).font(.cozy(10.5, .bold)).tracking(0.6).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
                }
                if weekly { Color.clear.frame(width: 36, height: 1) }
            }
            .padding(.bottom, 2)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 5) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, day in
                        DayCell(day: day, start: start, mark: day.map(log.mark) ?? .none,
                                planted: day.flatMap { log.planted[$0] }, count: day.map { log.good[$0] ?? 0 } ?? 0,
                                perDay: perDayTarget, before: day.map { $0 < log.first } ?? false)
                    }
                    if weekly { weekCount(row, log) }
                }
            }
        }
    }

    /// Per chi lo fa più volte al giorno: quanti pallini disegnare sotto il numero.
    private var perDayTarget: Int? {
        if case .perDay(let n) = habit.rhythm, n <= 5 { return n }
        return nil
    }

    private func weekCount(_ row: [Int?], _ log: Log) -> some View {
        let target = habit.rhythm.target
        let n = log.weekCount(row)
        let full = (n ?? 0) >= target
        return Group {
            if let n {
                Text("\(n)/\(target)")
                    .font(.cozy(11, .bold))
                    .monospacedDigit()
                    .foregroundStyle(full ? .white : Theme.ink.opacity(0.6))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(full ? AnyShapeStyle(Theme.green.gradient) : AnyShapeStyle(Theme.track)))
            } else {
                Color.clear
            }
        }
        .frame(width: 36)
    }

    /// Com'è andato il mese, in una riga: gli stessi segni dei giorni, con il loro numero.
    private func tally(_ month: Date, _ log: Log) -> some View {
        let counts = log.tally(month)
        return HStack(spacing: 14) {
            ForEach(log.legend, id: \.0) { mark, label in
                HStack(spacing: 5) {
                    MarkDot(mark: mark)
                    Text("\(counts[mark] ?? 0)").font(.cozy(13, .bold)).monospacedDigit().foregroundStyle(Theme.ink)
                    Text(label).font(.cozy(12, .medium)).foregroundStyle(Theme.muted).lineLimit(1)
                }
            }
        }
        .minimumScaleFactor(0.75)
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }
}

// MARK: - Cartolina

/// L'isola com'è adesso, con il timbro del giorno e i tre numeri che contano.
private struct Postcard: View {
    let photo: UIImage?
    let day: Int
    let log: Log
    let weekly: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let photo {
                        Image(uiImage: photo).resizable().scaledToFill()
                            .scaleEffect(0.74, anchor: UnitPoint(x: 0.5, y: 0.5))
                    } else {
                        Color.clear
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 230)
                .clipped()
                DayStamp(day: day).padding(14)
            }
            HStack(spacing: 0) {
                stat(log.streak, weekly ? L("settimane di fila") : L("giorni di fila"), icon: "flame.fill", tint: Color(hex: 0xF2843A))
                Rectangle().fill(Theme.line).frame(width: 1, height: 34)
                stat(log.best, L("il tuo record"), icon: "trophy.fill", tint: Theme.gold)
                Rectangle().fill(Theme.line).frame(width: 1, height: 34)
                stat(log.count(in: nil), L("in tutto"), icon: "checkmark.seal.fill", tint: Theme.green)
            }
            .padding(.vertical, 14)
            .background(Theme.paper.opacity(0.94))
        }
        .background(LinearGradient(colors: [Color.white.opacity(0.35), Color.white.opacity(0.1)], startPoint: .top, endPoint: .bottom))
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.55), lineWidth: 1))
        .shadow(color: .black.opacity(0.14), radius: 18, y: 8)
    }

    private func stat(_ value: Int, _ label: String, icon: String, tint: Color) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundStyle(tint)
                Text("\(value)").font(.book(26, .bold)).monospacedDigit().foregroundStyle(Theme.ink)
            }
            Text(label).font(.cozy(11.5, .semibold)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Traguardi

struct Trophy: Identifiable {
    let id: String
    let title: String
    let detail: String
    let icon: String
    let color: Color
    let done: Bool
}

/// I traguardi, come timbri su una cartolina: pieni e colorati quelli presi, vuoti gli altri.
private struct Trophies: View {
    let list: [Trophy]
    let dark: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(L("Traguardi")).font(.book(20, .bold)).foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                Text(Lf("%d di %d", list.filter(\.done).count, list.count)).font(.cozy(13, .semibold))
                    .foregroundStyle(Theme.deep)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 6) {
                    ForEach(Array(list.enumerated()), id: \.element.id) { i, t in
                        stamp(t, tilt: Double((i % 3) - 1) * 5)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
            .padding(.horizontal, -16)
        }
        .padding(16)
        .glass(26, tint: 0.9)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func stamp(_ t: Trophy, tilt: Double) -> some View {
        VStack(spacing: 7) {
            ZStack {
                Circle().fill(t.done ? AnyShapeStyle(t.color.gradient) : AnyShapeStyle(Theme.track.opacity(0.6)))
                Circle().inset(by: 4).strokeBorder(t.done ? Color.white.opacity(0.7) : Theme.ink.opacity(0.2),
                                                   style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 3]))
                Image(systemName: t.done ? t.icon : "lock.fill")
                    .font(.system(size: t.done ? 24 : 17, weight: .bold))
                    .foregroundStyle(t.done ? Color.white : Theme.ink.opacity(0.3))
            }
            .frame(width: 62, height: 62)
            .rotationEffect(.degrees(t.done ? tilt : 0))
            .shadow(color: t.done ? t.color.opacity(0.4) : .black.opacity(0.06), radius: 8, y: 4)
            VStack(spacing: 1) {
                Text(t.title).font(.cozy(12, .bold)).foregroundStyle(Theme.ink)
                Text(t.detail).font(.cozy(10.5, .medium)).foregroundStyle(Theme.muted)
            }
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .frame(width: 86, height: 44, alignment: .top)
            .opacity(t.done ? 1 : 0.75)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(t.title + ". " + t.detail))
        .accessibilityValue(Text(t.done ? L("Raggiunto") : L("Da raggiungere")))
    }
}

// MARK: - Il giorno

/// Il segno piccolo della riga in fondo al mese: lo stesso di una casella, in miniatura.
private struct MarkDot: View {
    let mark: Mark
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        Group {
            if mark == .missed {
                shape.strokeBorder(Theme.ink.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            } else {
                shape.fill(mark.style)
            }
        }
        .frame(width: 13, height: 13)
    }
}

/// Un giorno: se quel giorno hai piantato qualcosa, è lì. Altrimenti un seme, una nuvola di tempesta o una casella vuota.
private struct DayCell: View {
    static let side: CGFloat = 46
    let day: Int?
    let start: Date
    let mark: Mark
    /// Quello che hai piantato quel giorno (specie e se era la variante rara).
    let planted: (species: String, rare: Bool)?
    /// Volte fatte quel giorno (per i pallini di chi lo fa più volte al giorno).
    let count: Int
    let perDay: Int?
    /// Prima che nascesse l'isola: il giorno c'è, ma non c'era niente da segnare.
    let before: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Group {
            if let day {
                let today = day == Clock.today
                let future = day > Clock.today
                ZStack {
                    background(shape)
                    picture
                    Text("\(day - Clock.day(start) + 1)")
                        .font(.cozy(hasPicture ? 9.5 : 14, today ? .heavy : .semibold))
                        .monospacedDigit()
                        .foregroundStyle(numberColor(future: future, today: today))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: hasPicture ? .topLeading : .center)
                        .padding(hasPicture ? 4 : 0)
                    if let perDay, !before, !future, count > 0 {
                        HStack(spacing: 2) {
                            ForEach(0..<perDay, id: \.self) { i in
                                Circle().fill(i < count ? Theme.deep : Theme.deep.opacity(0.25)).frame(width: 3.5, height: 3.5)
                            }
                        }
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .padding(.bottom, 3)
                    }
                    if planted?.rare == true, mark == .done || mark == .partial {
                        Image(systemName: "sparkle").font(.system(size: 8, weight: .bold)).foregroundStyle(Theme.gold)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(3)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: DayCell.side)
                .overlay(shape.strokeBorder(Theme.violet, lineWidth: 2.5).opacity(today ? 1 : 0))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(Clock.startOfDay(day).formatted(.dateTime.day().month(.wide))))
                .accessibilityValue(Text(mark.accessibility))
            } else {
                Color.clear.frame(maxWidth: .infinity).frame(height: DayCell.side)
            }
        }
    }

    private var hasPicture: Bool { mark == .done || mark == .partial || mark == .bad }

    @ViewBuilder private func background(_ shape: RoundedRectangle) -> some View {
        switch mark {
        case .done: shape.fill(LinearGradient(colors: [Color(hex: 0xDDF0D2), Color(hex: 0xBFE3AE)], startPoint: .top, endPoint: .bottom))
        case .partial: shape.fill(Color(hex: 0xEAF4E2))
        case .bad: shape.fill(LinearGradient(colors: [Color(hex: 0xEE8478), Color(hex: 0xD9584E)], startPoint: .top, endPoint: .bottom))
        case .missed: shape.strokeBorder(Theme.ink.opacity(0.18), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
        case .none: Color.clear
        }
    }

    @ViewBuilder private var picture: some View {
        switch mark {
        case .done, .partial:
            Image(uiImage: planted.map { Thumbs.plant($0.species, rare: $0.rare) } ?? Thumbs.seed)
                .resizable().scaledToFit()
                .frame(width: planted == nil ? 20 : 34, height: planted == nil ? 20 : 34)
                .offset(y: 3)
                .opacity(mark == .partial ? 0.55 : 1)
        case .bad:
            Image(systemName: "cloud.bolt.rain.fill").font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white, Theme.gold).offset(y: 4)
        default: EmptyView()
        }
    }

    private func numberColor(future: Bool, today: Bool) -> Color {
        switch mark {
        case .done, .partial: return Theme.deep
        case .bad: return .white.opacity(0.9)
        case .missed: return Theme.ink.opacity(0.4)
        case .none: return today ? Theme.violet : Theme.ink.opacity(future || before ? 0.22 : 0.6)
        }
    }
}

private enum Mark: Hashable {
    /// Niente da dire: futuro, prima dell'isola, o oggi ancora aperto.
    case none
    case done
    /// Più volte al giorno: qualcuna sì, non tutte.
    case partial
    /// Hai risposto di no ("Non oggi"), o per chi smette hai sgarrato.
    case bad
    /// Non hai risposto: ti sei dimenticato di segnarlo, che non vuol dire aver sgarrato.
    case missed

    var style: AnyShapeStyle {
        switch self {
        case .none: return AnyShapeStyle(Color.clear)
        case .done: return AnyShapeStyle(Theme.green.gradient)
        case .partial: return AnyShapeStyle(Theme.green.opacity(0.25))
        case .bad: return AnyShapeStyle(Theme.red.gradient)
        case .missed: return AnyShapeStyle(Theme.track)
        }
    }

    /// Il colore dei numeri nel riepilogo.
    var ink: Color {
        switch self {
        case .done: return Theme.deep
        case .partial: return Theme.green
        case .bad: return Theme.red
        case .missed, .none: return Theme.muted
        }
    }

    var accessibility: String {
        switch self {
        case .none: return ""
        case .done: return L("Fatto")
        case .partial: return L("In parte")
        case .bad: return L("Non fatto")
        case .missed: return L("Senza risposta")
        }
    }
}

/// Le risposte dell'abitudine raccolte per giorno.
private struct Log {
    let habit: Habit
    let first: Int
    let good: [Int: Int]
    let bad: Set<Int>
    /// Cosa hai piantato ogni giorno: se più di una cosa, la variante rara vince.
    let planted: [Int: (species: String, rare: Bool)]

    init(_ h: Habit) {
        habit = h
        first = Clock.day(h.created)
        good = Dictionary(grouping: h.goodAnswers, by: \.day).mapValues(\.count)
        bad = Set(h.answers.filter { !$0.good }.map(\.day) + h.relapses.map { Clock.day($0.at) })
        var p: [Int: (species: String, rare: Bool)] = [:]
        for pl in h.placements where !pl.auto && speciesByID[pl.species] != nil {
            let d = Clock.day(pl.at)
            if p[d] == nil || (pl.rare && p[d]?.rare == false) { p[d] = (pl.species, pl.rare) }
        }
        planted = p
    }

    /// Verde se l'hai fatto, rosso se hai detto di no o hai sgarrato, grigio se non hai risposto.
    /// Oggi resta vuoto finché non rispondi: la giornata non è ancora finita.
    func mark(_ day: Int) -> Mark {
        guard day >= first, day <= Clock.today else { return .none }
        let n = good[day] ?? 0
        let slipped = bad.contains(day)
        let past = day < Clock.today
        if habit.kind == .quit {
            if slipped { return .bad }
            return n > 0 ? .done : past ? .missed : .none
        }
        if n >= habit.rhythm.target || (habit.rhythm.isWeekly && n > 0) { return .done }
        if slipped { return .bad }
        if n > 0 { return .partial }
        return past ? .missed : .none
    }

    /// Quanti giorni di ogni tipo nel mese (fino a oggi).
    func tally(_ month: Date) -> [Mark: Int] {
        let count = Clock.calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        let day0 = Clock.day(month)
        var out: [Mark: Int] = [:]
        for d in day0..<(day0 + count) { out[mark(d), default: 0] += 1 }
        return out
    }

    /// Giorni fatti (o volte, per chi va a settimana) nel periodo; `nil` vuol dire da sempre.
    func count(in period: DateInterval?) -> Int {
        let days = (first...max(first, Clock.today)).filter { d in
            period.map { $0.contains(Clock.startOfDay(d).addingTimeInterval(3600)) } ?? true
        }
        if habit.rhythm.isWeekly { return days.reduce(0) { $0 + (good[$1] ?? 0) } }
        return days.filter { mark($0) == .done }.count
    }

    func weekCount(_ row: [Int?]) -> Int? {
        guard let start = row.compactMap({ $0 }).first,
              let w = Clock.calendar.dateInterval(of: .weekOfYear, for: Clock.startOfDay(start).addingTimeInterval(3600)),
              Clock.day(w.start) <= Clock.today, Clock.day(w.end) > first else { return nil }
        let week = Habit.week(w.start)
        return habit.goodAnswers.filter { Habit.week($0.at) == week }.count
    }

    var legend: [(Mark, String)] {
        if habit.kind == .quit { return [(.done, L("Pulito")), (.bad, L("Ricaduta")), (.missed, L("Senza risposta"))] }
        if case .perDay = habit.rhythm {
            return [(.done, L("Fatto")), (.partial, L("In parte")), (.bad, L("Non fatto")), (.missed, L("Senza risposta"))]
        }
        return [(.done, L("Fatto")), (.bad, L("Non fatto")), (.missed, L("Senza risposta"))]
    }

    /// Dal mese in cui è nata l'isola a quello in corso, in ordine di tempo.
    var months: [Date] {
        let cal = Clock.calendar
        guard var m = cal.dateInterval(of: .month, for: habit.created)?.start,
              let stop = cal.dateInterval(of: .month, for: Clock.now)?.start else { return [] }
        var list: [Date] = []
        while m <= stop {
            list.append(m)
            guard let next = cal.date(byAdding: .month, value: 1, to: m) else { break }
            m = next
        }
        return list
    }

    /// Le settimane del mese, con i buchi prima del primo giorno e dopo l'ultimo.
    func rows(_ start: Date) -> [[Int?]] {
        let cal = Clock.calendar
        let count = cal.range(of: .day, in: .month, for: start)?.count ?? 30
        let lead = (cal.component(.weekday, from: start) - cal.firstWeekday + 7) % 7
        let day0 = Clock.day(start)
        var cells: [Int?] = Array(repeating: nil, count: lead) + (0..<count).map { day0 + $0 }
        while cells.count % 7 != 0 { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    static var weekdays: [String] {
        var cal = Clock.calendar
        cal.locale = Locale(identifier: Lang.code)
        let s = cal.shortStandaloneWeekdaySymbols
        return (0..<7).map { s[(Clock.calendar.firstWeekday - 1 + $0) % 7].prefix(3).uppercased() }
    }

    static func monthName(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: Lang.code)
        f.setLocalizedDateFormatFromTemplate("LLLL")
        let s = f.string(from: date)
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    static func year(_ date: Date) -> String {
        String(Clock.calendar.component(.year, from: date))
    }
}

private extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

// MARK: - Numeri e traguardi

private extension Log {
    /// I periodi dall'inizio a oggi, riusciti o no: giorni, o settimane per chi va a settimana.
    var periods: [Bool] {
        guard habit.rhythm.isWeekly else { return (first...max(first, Clock.today)).map { mark($0) == .done } }
        let cal = Clock.calendar
        guard var w = cal.dateInterval(of: .weekOfYear, for: habit.created)?.start else { return [] }
        let counts = Dictionary(grouping: habit.goodAnswers, by: { Habit.week($0.at) }).mapValues(\.count)
        var out: [Bool] = []
        while w <= Clock.now {
            out.append((counts[Clock.day(w)] ?? 0) >= habit.rhythm.target)
            guard let next = cal.date(byAdding: .weekOfYear, value: 1, to: w) else { break }
            w = next
        }
        return out
    }

    /// La serie più lunga di sempre.
    var best: Int {
        var run = 0, top = 0
        for ok in periods { run = ok ? run + 1 : 0; top = max(top, run) }
        return top
    }

    /// La serie in corso: il periodo di oggi, se è ancora aperto, non la interrompe.
    /// Un «no» o uno sgarro di oggi invece la chiude subito, come nel resto dell'app.
    var streak: Int {
        var p = periods
        let open = habit.rhythm.isWeekly || [.none, .partial].contains(mark(Clock.today))
        if p.last == false, open { p.removeLast() }
        return p.reversed().prefix { $0 }.count
    }

    /// Un mese intero senza saltare (per chi va a settimana: quattro settimane di fila).
    var perfectMonth: Bool {
        if habit.rhythm.isWeekly { return best >= 4 }
        let cal = Clock.calendar
        return months.dropLast().contains { m in
            let n = cal.range(of: .day, in: .month, for: m)?.count ?? 30
            let days = (Clock.day(m)..<(Clock.day(m) + n)).filter { $0 >= first }
            return days.count >= 20 && days.allSatisfy { mark($0) == .done }
        }
    }

    func trophies(_ world: World) -> [Trophy] {
        let total = count(in: nil), top = best
        let weekly = habit.rhythm.isWeekly
        func row(_ n: Int) -> String { weekly ? Lf("%d settimane di fila", n) : Lf("%d giorni di fila", n) }
        let flame = Color(hex: 0xF2843A)
        return [
            Trophy(id: "first", title: L("Primo passo"), detail: L("Il primo giorno riuscito"), icon: "leaf.fill", color: Theme.green, done: total >= 1),
            Trophy(id: "s3", title: L("Tre di fila"), detail: row(3), icon: "flame.fill", color: flame, done: top >= 3),
            Trophy(id: "s7", title: L("Sette di fila"), detail: row(7), icon: "flame.fill", color: flame, done: top >= 7),
            Trophy(id: "rare", title: L("Colpo di fortuna"), detail: L("Variante rara"), icon: "sparkles", color: Theme.violet,
                   done: habit.placements.contains { $0.rare }),
            Trophy(id: "s14", title: L("Quattordici di fila"), detail: row(14), icon: "flame.fill", color: flame, done: top >= 14),
            Trophy(id: "crowd", title: L("Isola abitata"), detail: Lf("%d abitanti", 10), icon: "pawprint.fill", color: Theme.peach,
                   done: world.animalCount >= 10),
            Trophy(id: "month", title: L("Mese perfetto"), detail: L("Un mese senza saltare"), icon: "checkmark.seal.fill", color: Theme.green,
                   done: perfectMonth),
            Trophy(id: "s30", title: L("Trenta di fila"), detail: row(30), icon: "crown.fill", color: Theme.gold, done: top >= 30),
            Trophy(id: "t50", title: L("Cinquanta"), detail: Lf(weekly ? "%d volte riuscite" : "%d giorni riusciti", 50), icon: "star.fill", color: Theme.violet, done: total >= 50),
            Trophy(id: "t100", title: L("Cento"), detail: Lf(weekly ? "%d volte riuscite" : "%d giorni riusciti", 100), icon: "star.circle.fill", color: Theme.gold, done: total >= 100),
        ]
    }
}
