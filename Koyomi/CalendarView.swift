//
//  CalendarView.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import SwiftUI
import SwiftData

struct CalendarView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var allPreferences: [UserPreferences]
    @State private var isOverviewMode = false

    private let calendar = Calendar.current

    private var displayedMonths: [Date] {
        let now = Date()
        guard let currentMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) else {
            return []
        }
        return (-6...3).compactMap { offset in
            calendar.date(byAdding: .month, value: offset, to: currentMonth)
        }
    }

    private var currentMonthStart: Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
    }

    var body: some View {
        NavigationStack {
            Group {
                if let preferences = allPreferences.first {
                    VStack(spacing: 12) {
                        // MARK: - View Mode Switcher
                        VStack(spacing: 10) {
                            Picker("Mode d'affichage", selection: $isOverviewMode) {
                                Text("Mois").tag(false)
                                Text("Vue d’ensemble").tag(true)
                            }
                            .pickerStyle(.segmented)

                            // MARK: - Legend
                            LazyVGrid(
                                columns: [GridItem(.adaptive(minimum: 105), spacing: 8)],
                                spacing: 6
                            ) {
                                legendItem(
                                    circle: AnyView(Circle().fill(Color.green).frame(width: 10, height: 10)),
                                    label: "Prise"
                                )
                                legendItem(
                                    circle: AnyView(Circle().fill(Color.red).frame(width: 10, height: 10)),
                                    label: "Oubliée"
                                )
                                legendItem(
                                    circle: AnyView(
                                        Circle()
                                            .strokeBorder(Color.white.opacity(0.8), style: StrokeStyle(lineWidth: 1.2, dash: [2, 2]))
                                            .frame(width: 10, height: 10)
                                    ),
                                    label: "À prendre (21j)"
                                )
                                if preferences.regimen == .withBreak {
                                    legendItem(
                                        circle: AnyView(Circle().fill(Color.orange.opacity(0.45)).frame(width: 10, height: 10)),
                                        label: "En pause (7j)"
                                    )
                                }
                                legendItem(
                                    circle: AnyView(
                                        Circle()
                                            .stroke(Color.white, lineWidth: 1.5)
                                            .frame(width: 10, height: 10)
                                    ),
                                    label: "Aujourd'hui"
                                )
                            }
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                        }
                        .padding(.horizontal)
                        .padding(.top, 4)

                        // MARK: - Multi-Month Scrollable Grid
                        ScrollViewReader { proxy in
                            ScrollView {
                                let columns = isOverviewMode
                                    ? [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                                    : [GridItem(.flexible())]

                                LazyVGrid(columns: columns, spacing: 16) {
                                    ForEach(displayedMonths, id: \.self) { month in
                                        MonthGridCard(
                                            monthStart: month,
                                            isCompact: isOverviewMode,
                                            preferences: preferences
                                        )
                                        .id(month)
                                    }
                                }
                                .padding(.horizontal)
                                .padding(.bottom, 24)
                            }
                            .onAppear {
                                proxy.scrollTo(currentMonthStart, anchor: .top)
                            }
                        }
                    }
                } else {
                    ProgressView()
                        .tint(.white)
                        .onAppear {
                            ensurePreferencesExist()
                        }
                }
            }
            .koyomiGreenScreen()
            .navigationTitle("Calendrier")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func ensurePreferencesExist() {
        guard allPreferences.isEmpty else { return }
        modelContext.insert(UserPreferences())
        try? modelContext.save()
    }

    private func legendItem(circle: AnyView, label: String) -> some View {
        HStack(spacing: 6) {
            circle
            Text(label)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Single Month Card

private struct MonthGridCard: View {
    @Environment(\.modelContext) private var modelContext
    let monthStart: Date
    let isCompact: Bool
    let preferences: UserPreferences

    private let calendar = Calendar.current

    private enum DaySchedulePhase {
        case none
        case activePill
        case pauseWeek
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortWeekdaySymbols
        let firstWeekdayIndex = calendar.firstWeekday - 1
        return Array(symbols[firstWeekdayIndex...]) + Array(symbols[..<firstWeekdayIndex])
    }

    private var leadingEmptySpaces: Int {
        let weekday = calendar.component(.weekday, from: monthStart)
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    private var daysInMonth: [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }
        return range.compactMap { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: monthStart)
        }
    }

    private var today: Date {
        calendar.startOfDay(for: Date())
    }

    private func schedulePhase(for date: Date) -> DaySchedulePhase {
        switch preferences.cycleInfo(for: date).phase {
        case .beforePack:
            return .none
        case .activePill:
            return .activePill
        case .pauseWeek:
            return .pauseWeek
        }
    }

    var body: some View {
        let cellSize: CGFloat = isCompact ? 22 : 34

        VStack(alignment: .leading, spacing: isCompact ? 6 : 10) {
            Text(monthStart.formatted(.dateTime.month(isCompact ? .abbreviated : .wide).year()))
                .font(isCompact ? .subheadline.bold() : .headline)
                .foregroundStyle(.white)

            // Weekday Headers
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 4) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: isCompact ? 9 : 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                }

                // Leading blank cells
                ForEach(0..<leadingEmptySpaces, id: \.self) { _ in
                    Color.clear
                        .frame(height: cellSize)
                }

                // Day cells
                ForEach(daysInMonth, id: \.self) { date in
                    let isTaken = preferences.isPillTaken(on: date)
                    let isForgotten = !isTaken && preferences.isPillForgotten(on: date)
                    let phase = schedulePhase(for: date)
                    let isToday = calendar.isDate(date, inSameDayAs: today)
                    let isFuture = calendar.startOfDay(for: date) > today

                    Button {
                        if !isFuture {
                            preferences.toggleDayStatus(on: date)
                            try? modelContext.save()
                        }
                    } label: {
                        Text("\(calendar.component(.day, from: date))")
                            .font(.system(
                                size: isCompact ? 10 : 14,
                                weight: (isTaken || isForgotten || isToday) ? .bold : .regular
                            ))
                            .foregroundStyle(
                                textColor(
                                    isTaken: isTaken,
                                    isForgotten: isForgotten,
                                    phase: phase,
                                    isFuture: isFuture
                                )
                            )
                            .frame(width: cellSize, height: cellSize)
                            .background {
                                if isTaken {
                                    Circle().fill(Color.green)
                                } else if isForgotten {
                                    Circle().fill(Color.red)
                                } else if phase == .pauseWeek {
                                    Circle().fill(Color.orange.opacity(0.35))
                                } else if phase == .activePill {
                                    Circle()
                                        .strokeBorder(
                                            Color.white.opacity(0.75),
                                            style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2.5])
                                        )
                                }
                            }
                            .overlay {
                                if isToday {
                                    Circle()
                                        .stroke(Color.white, lineWidth: 1.8)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(isFuture)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(isCompact ? 10 : 14)
        .background(Color.koyomiCardFill)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func textColor(
        isTaken: Bool,
        isForgotten: Bool,
        phase: DaySchedulePhase,
        isFuture: Bool
    ) -> Color {
        if isTaken || isForgotten {
            return .white
        }
        if phase == .pauseWeek {
            return Color(red: 1.0, green: 0.82, blue: 0.45)
        }
        if isFuture && phase == .none {
            return .white.opacity(0.4)
        }
        return .white
    }
}

#Preview {
    CalendarView()
        .modelContainer(for: UserPreferences.self, inMemory: true)
        .environment(\.locale, Locale(identifier: "fr_FR"))
        .preferredColorScheme(.dark)
}
