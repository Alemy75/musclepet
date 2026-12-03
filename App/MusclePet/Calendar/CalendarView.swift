import MusclePetCore
import SwiftUI

/// The month of strength days (design §6.4): a log icon on strength days, a soft dot on days
/// with some palms, nothing on empty days. Never red, never "failed".
struct CalendarView: View {
    let store: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @State private var year: Int
    @State private var month: Int
    private let today: DayKey
    private let firstMonth: (year: Int, month: Int)
    private let days: [DayKey: DayLog]
    private let firstWeekday = Calendar.autoupdatingCurrent.firstWeekday

    init(store: ProgressStore) {
        self.store = store
        let today = store.today
        self.today = today
        self.days = store.days()
        let created = store.profile().createdDay
        let earliest = ([created] + store.days().keys).min() ?? created
        self.firstMonth = (earliest.year, earliest.month)
        _year = State(initialValue: today.year)
        _month = State(initialValue: today.month)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    weekdayRow
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 8) {
                        ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                            DayCellView(cell: cell)
                        }
                    }
                    legend
                }
                .padding(16)
            }
            .background(Color(red: 1.0, green: 0.914, blue: 0.863))
            .navigationTitle("Календарь")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .accessibilityIdentifier("calendar")
    }

    private var cells: [CalendarCell] {
        CalendarMonth.cells(year: year, month: month, firstWeekday: firstWeekday, today: today, days: days)
    }

    private var header: some View {
        HStack {
            Button { shift(-1) } label: { Image(systemName: "chevron.left").padding(10) }
                .disabled((year, month) <= firstMonth)
                .accessibilityLabel("Предыдущий месяц")
                .accessibilityIdentifier("calendarPrev")
            Spacer()
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(Color.ink)
            Spacer()
            Button { shift(1) } label: { Image(systemName: "chevron.right").padding(10) }
                .disabled((year, month) >= (today.year, today.month))
                .accessibilityLabel("Следующий месяц")
                .accessibilityIdentifier("calendarNext")
        }
        .tint(Color.ink)
    }

    private var weekdayRow: some View {
        let symbols = Calendar.autoupdatingCurrent.veryShortStandaloneWeekdaySymbols
        let ordered = Array(symbols[(firstWeekday - 1)...] + symbols[..<(firstWeekday - 1)])
        return HStack(spacing: 4) {
            ForEach(Array(ordered.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.ink.opacity(0.6))
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    private var legend: some View {
        HStack(spacing: 18) {
            HStack(spacing: 6) {
                Image("icon-strength-day").resizable().frame(width: 20, height: 20)
                Text("день силы")
            }
            HStack(spacing: 6) {
                Circle().fill(Color.accentCoral.opacity(0.45)).frame(width: 10, height: 10)
                Text("есть записи")
            }
        }
        .font(.footnote)
        .foregroundStyle(Color.ink)
        .padding(.top, 4)
    }

    private var title: String {
        let date = DateComponents(calendar: Calendar.autoupdatingCurrent, year: year, month: month, day: 1).date ?? Date()
        let text = date.formatted(.dateTime.month(.wide).year())
        return text.prefix(1).capitalized + text.dropFirst()
    }

    private func shift(_ delta: Int) {
        var m = month + delta, y = year
        if m < 1 { m = 12; y -= 1 }
        if m > 12 { m = 1; y += 1 }
        year = y
        month = m
    }
}

private struct DayCellView: View {
    let cell: CalendarCell

    var body: some View {
        if let day = cell.day {
            VStack(spacing: 2) {
                Text("\(day.day)")
                    .font(.footnote.weight(cell.isToday ? .bold : .regular))
                    .foregroundStyle(cell.mark == .future ? Color.ink.opacity(0.35) : Color.ink)
                ZStack {
                    switch cell.mark {
                    case .strength:
                        Image("icon-strength-day").resizable().frame(width: 24, height: 24)
                    case .partial:
                        Circle().fill(Color.accentCoral.opacity(0.45)).frame(width: 10, height: 10)
                    case .empty, .future:
                        Color.clear
                    }
                }
                .frame(height: 24)
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .background {
                if cell.isToday {
                    RoundedRectangle(cornerRadius: 10).stroke(Color.ink.opacity(0.5), lineWidth: 1.5)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(dateLabel(day)))
            .accessibilityValue(Text(value))
            .accessibilityIdentifier(String(format: "day-%08d", day.number))
        } else {
            Color.clear.frame(minHeight: 50).accessibilityHidden(true)
        }
    }

    private var value: String {
        switch cell.mark {
        case .strength: String(localized: "день силы")
        case .partial: String(localized: "есть записи")
        case .empty: String(localized: "пусто")
        case .future: String(localized: "впереди")
        }
    }

    private func dateLabel(_ day: DayKey) -> String {
        let date = DateComponents(calendar: Calendar.autoupdatingCurrent, year: day.year, month: day.month, day: day.day).date ?? Date()
        return date.formatted(.dateTime.day().month(.wide))
    }
}
