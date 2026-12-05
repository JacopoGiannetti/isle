import SwiftUI

/// Lo storico, un mese alla volta come le pagine di un diario: si apre sul mese in corso
/// e si sfoglia all'indietro trascinando verso destra, come un calendario vero.
struct HabitCalendar: View {
    let habit: Habit
    /// Il mese che stai guardando, come posizione in `Log.months` (dal primo al mese in corso).
    @State private var page: Int?
    /// Da che parte entra il mese nuovo: avanti nel tempo da destra, indietro da sinistra.
    @State private var forward = true

    var body: some View {
        let log = Log(habit)
        let months = log.months
        let index = min(page ?? months.count - 1, months.count - 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if let month = months[safe: index] {
                    monthCard(month, index: index, of: months.count, log)
                    summary(month, log)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 24)
            .padding(.bottom, 30)
        }
    }

    // MARK: intestazione

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Calendario")).font(.book(30, .bold)).foregroundStyle(Theme.ink)
            HStack(spacing: 8) {
                Text(habit.title).font(.cozy(15, .semibold)).foregroundStyle(Theme.ink.opacity(0.75)).lineLimit(1)
                Chip(text: habit.rhythm.label, color: Theme.green)
            }
        }
    }

    // MARK: il mese

    private func monthCard(_ start: Date, index: Int, of count: Int, _ log: Log) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                arrow("chevron.left", enabled: index > 0, label: L("Mese precedente")) { go(index - 1, count) }
                Spacer(minLength: 0)
                VStack(spacing: 1) {
                    Text(Log.monthName(start)).font(.book(22, .bold)).foregroundStyle(Theme.ink)
                    Text(Log.year(start)).font(.cozy(12, .semibold)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                arrow("chevron.right", enabled: index < count - 1, label: L("Mese successivo")) { go(index + 1, count) }
            }
            grid(start, log)
                .id(start)
                .transition(.asymmetric(insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                                        removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)))
            legend(log)
        }
        .padding(16)
        .background(card)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .contentShape(Rectangle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 24).onEnded { g in
                guard abs(g.translation.width) > abs(g.translation.height) * 1.5, abs(g.translation.width) > 50 else { return }
                go(index + (g.translation.width < 0 ? 1 : -1), count)
            }
        )
        .sensoryFeedback(.selection, trigger: index)
    }

    private func go(_ to: Int, _ count: Int) {
        guard (0..<count).contains(to) else { return }
        let current = page ?? count - 1
        forward = to > current
        withAnimation(.spring(duration: 0.38, bounce: 0.12)) { page = to }
    }

    private func arrow(_ icon: String, enabled: Bool, label: String, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        return Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.ink.opacity(enabled ? 0.7 : 0.18))
                .frame(width: 40, height: 40)
                .background(shape.fill(Theme.track.opacity(enabled ? 0.8 : 0.4)))
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private func grid(_ start: Date, _ log: Log) -> some View {
        let rows = log.rows(start)
        let weekly = habit.rhythm.isWeekly
        return VStack(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(Array(Log.weekdays.enumerated()), id: \.offset) { _, s in
                    Text(s).font(.cozy(11, .bold))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                }
                if weekly { Color.clear.frame(width: 38, height: 1) }
            }
            .padding(.bottom, 2)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 6) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, day in
                        DayCell(day: day, start: start, mark: day.map(log.mark) ?? .none,
                                count: day.map { log.good[$0] ?? 0 } ?? 0, perDay: perDayTarget,
                                before: day.map { $0 < log.first } ?? false)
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
                    .font(.cozy(11.5, .bold))
                    .monospacedDigit()
                    .foregroundStyle(full ? .white : Theme.ink.opacity(0.6))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(full ? AnyShapeStyle(Theme.green.gradient) : AnyShapeStyle(Theme.track)))
            } else {
                Color.clear
            }
        }
        .frame(width: 38)
    }

    private func legend(_ log: Log) -> some View {
        HStack(spacing: 14) {
            ForEach(log.legend, id: \.0) { mark, label in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 3.5, style: .continuous).fill(mark.style).frame(width: 12, height: 12)
                    Text(label).font(.cozy(12, .semibold)).foregroundStyle(Theme.muted).lineLimit(1)
                }
            }
        }
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity)
    }

    // MARK: i numeri

    /// Cosa è successo nel mese mostrato, con gli stessi colori dei giorni, e il totale da sempre.
    private func summary(_ month: Date, _ log: Log) -> some View {
        let counts = log.tally(month)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                ForEach(log.legend, id: \.0) { mark, label in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(counts[mark] ?? 0)").font(.book(26, .bold)).monospacedDigit().foregroundStyle(mark.ink)
                        Text(label).font(.cozy(12, .semibold)).foregroundStyle(Theme.muted)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Rectangle().fill(Theme.line).frame(height: 1)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(L("In tutto")).font(.cozy(14, .semibold)).foregroundStyle(Theme.muted)
                Spacer(minLength: 0)
                Text("\(log.count(in: nil))").font(.cozy(15, .bold)).monospacedDigit().foregroundStyle(Theme.ink)
                Text(unit.lowercased()).font(.cozy(14, .medium)).foregroundStyle(Theme.muted)
            }
        }
        .padding(16)
        .background(card)
    }

    private var unit: String {
        if habit.kind == .quit { return L("Giorni riusciti") }
        return habit.rhythm.isWeekly ? L("Volte fatte") : L("Giorni fatti")
    }

    /// Come `surface`, ma l'ombra resta sotto la scheda e non finisce sui giorni.
    private var card: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Theme.paper)
            .shadow(color: .black.opacity(0.07), radius: 14, y: 5)
    }
}

/// Un giorno: una piastrella arrotondata, piena del colore di com'è andata.
private struct DayCell: View {
    static let side: CGFloat = 42
    let day: Int?
    let start: Date
    let mark: Mark
    /// Volte fatte quel giorno (per i pallini di chi lo fa più volte al giorno).
    let count: Int
    let perDay: Int?
    /// Prima che nascesse l'isola: il giorno c'è, ma non c'era niente da segnare.
    let before: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        Group {
            if let day {
                let today = day == Clock.today
                let future = day > Clock.today
                VStack(spacing: 2) {
                    Text("\(day - Clock.day(start) + 1)")
                        .font(.cozy(14, today ? .heavy : .semibold))
                        .monospacedDigit()
                        .foregroundStyle(numberColor(future: future, today: today))
                    if let perDay, !before, !future, count > 0 {
                        HStack(spacing: 2) {
                            ForEach(0..<perDay, id: \.self) { i in
                                Circle().fill(dot(i < count)).frame(width: 4, height: 4)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: DayCell.side)
                .background(shape.fill(mark.style))
                .overlay(shape.strokeBorder(Theme.violet, lineWidth: 2.5).opacity(today ? 1 : 0))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(Clock.startOfDay(day).formatted(.dateTime.day().month(.wide))))
                .accessibilityValue(Text(mark.accessibility))
            } else {
                Color.clear.frame(maxWidth: .infinity).frame(height: DayCell.side)
            }
        }
    }

    private func numberColor(future: Bool, today: Bool) -> Color {
        switch mark {
        case .done, .bad: return .white
        case .partial: return Theme.deep
        case .missed: return Theme.ink.opacity(0.42)
        case .none: return today ? Theme.violet : Theme.ink.opacity(future || before ? 0.22 : 0.6)
        }
    }

    private func dot(_ on: Bool) -> Color {
        switch mark {
        case .done: return .white.opacity(on ? 0.95 : 0.4)
        case .bad: return .white.opacity(on ? 0.95 : 0.4)
        default: return on ? Theme.deep : Theme.deep.opacity(0.25)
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

    init(_ h: Habit) {
        habit = h
        first = Clock.day(h.created)
        good = Dictionary(grouping: h.goodAnswers, by: \.day).mapValues(\.count)
        bad = Set(h.answers.filter { !$0.good }.map(\.day) + h.relapses.map { Clock.day($0.at) })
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
