//
//  HomeView.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var allPreferences: [UserPreferences]
    @State private var showConfirmation: Bool = false
    @State private var activeDisclaimer: ForgottenPillDisclaimer? = nil

    private enum PillScreenState {
        case upcoming(hours: Int, targetReminder: Date)
        case overdueUnder12h(hoursLate: Int, activeReminder: Date)
        case missedOver12h(deadlineText: String, activeReminder: Date)
        case forgotten // black background for the disclaimer view
        case onBreak(daysRemaining: Int, isFirstDay: Bool)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Group {
                    if let preferences = allPreferences.first {
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            let state = currentState(from: context.date, preferences: preferences)
                            let isBlackScreen = {
                                if case .forgotten = state { return true }
                                return false
                            }()
                            
                            ZStack {
                                (isBlackScreen ? Color.black : Color.koyomiDarkGreen)
                                    .ignoresSafeArea()

                                VStack(spacing: 24) {
                                    Spacer()
                                    Spacer()

                                    statusContent(for: state)

                                    Spacer()

                                    if showConfirmation && !isBlackScreen {
                                        Text("Super! Aucun bébé en vue")
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(Color.koyomiDarkGreen)
                                            .padding(.horizontal, 18)
                                            .padding(.vertical, 10)
                                            .background(Color.white.opacity(0.92))
                                            .clipShape(Capsule())
                                            .transition(.opacity.combined(with: .scale))
                                    }

                                    actionButtons(for: state, preferences: preferences)

                                    Spacer()
                                }
                                .padding()
                                .foregroundStyle(.white)
                            }
                        }
                    } else {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.koyomiDarkGreen.ignoresSafeArea())
                            .onAppear {
                                ensurePreferencesExist()
                            }
                    }
                }

                ForgottenPillDisclaimerOverlay(disclaimer: $activeDisclaimer)
            }
        }
    }

    // MARK: - Center Text Content
    @ViewBuilder
    private func statusContent(for state: PillScreenState) -> some View {
        switch state {
        case .upcoming(let hours, _):
            VStack(spacing: 8) {
                Text("Prends ton médicament anti-bébé dans")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)

                Text("\(hours) h")
                    .font(.system(size: 70, design: .rounded))
            }
            .padding(.horizontal)

        case .overdueUnder12h(let hoursLate, _):
            VStack(spacing: 8) {
                Text("""
                     Tu aurais dû prendre ton médicament
                     anti-bébé il y a
                     """)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)

                Text("\(hoursLate) h")
                    .font(.system(size: 70, design: .rounded))

                Text("mais il est encore temps!")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal)

        case .missedOver12h(let deadlineText, _):
            Text("Tu as pris ton médicament anti-bébé avant \(deadlineText)?")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

        case .forgotten:
            VStack() {
                Text("Black background")
            }

        case .onBreak(let daysRemaining, _):
            VStack(spacing: 8) {
                Text("C’est ta pause, aujourd’hui pas de médicament anti-bébé! Reprends dans")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Text("\(daysRemaining) j")
                    .font(.system(size: 70, design: .rounded))
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Bottom Action Buttons
    @ViewBuilder
    private func actionButtons(for state: PillScreenState, preferences: UserPreferences) -> some View {
        switch state {
            case .upcoming(_, let targetReminder):
                let isFutureDay = Calendar.current.startOfDay(for: targetReminder) > Calendar.current.startOfDay(for: Date())
                let alreadyTaken = preferences.isPillTaken(on: targetReminder)
                let isDisabled = alreadyTaken || isFutureDay

                Button {
                    markPillAsTaken(for: targetReminder, preferences: preferences)
                } label: {
                    Text("Je l’ai pris")
                        .font(.headline)
                        .foregroundStyle(Color.koyomiDarkGreen)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(Color.white)
                        .clipShape(Capsule())
                }
                .disabled(isDisabled)
                .opacity(isDisabled ? 0.5 : 1.0)


        case .overdueUnder12h(_, let activeReminder):
            Button {
                markPillAsTaken(for: activeReminder, preferences: preferences)
            } label: {
                Text("Je l’ai pris")
                    .font(.headline)
                    .foregroundStyle(Color.koyomiDarkGreen)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .clipShape(Capsule())
            }

        case .missedOver12h(_, let activeReminder):
            VStack(spacing: 12) {
                Button {
                    markPillAsTaken(for: activeReminder, preferences: preferences)
                } label: {
                    Text("Oui, je l’ai pris")
                        .font(.headline)
                        .foregroundStyle(Color.koyomiDarkGreen)
                        .frame(maxWidth: 240)
                        .padding(.vertical, 14)
                        .background(Color.white)
                        .clipShape(Capsule())
                }

                Button {
                    markPillAsForgotten(for: activeReminder, preferences: preferences)
                } label: {
                    Text("Non, j’ai oublié")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: 240)
                        .padding(.vertical, 14)
                        .background(Color.red.opacity(0.85))
                        .clipShape(Capsule())
                }
            }
            
        // pill was forgotten, this view becomes a black background, ForgottenPillDisclaimerView appears on top
        case .forgotten:
            EmptyView()

        case .onBreak(_, let isFirstDay):
            if isFirstDay { // on first break day user can choose to take pill "en continu"
                Button {
                    skipBreakAndStartNewPack(preferences: preferences)
                } label: {
                    Text("Je la prends en continu")
                        .font(.headline)
                        .foregroundStyle(Color.koyomiDarkGreen)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(Color.white)
                        .clipShape(Capsule())
                }
            } else {
                EmptyView()
            }
        }
    }

    // MARK: - State Calculation
    private func currentState(from now: Date, preferences: UserPreferences) -> PillScreenState {
        let calendar = Calendar.current
        let todayInfo = preferences.cycleInfo(for: now)

        if todayInfo.phase == .pauseWeek {
            let daysRemaining = max(1, 29 - todayInfo.dayInPack)
            let isFirstDay = todayInfo.dayInPack == 22
            return .onBreak(daysRemaining: daysRemaining, isFirstDay: isFirstDay)
        }

        let timeComponents = calendar.dateComponents([.hour, .minute], from: preferences.reminderTime)
        let todayReminder = calendar.date(
            bySettingHour: timeComponents.hour ?? 21,
            minute: timeComponents.minute ?? 0,
            second: 0,
            of: now
        ) ?? now

        let mostRecentReminder: Date
        let nextReminder: Date

        if now >= todayReminder {
            mostRecentReminder = todayReminder
            nextReminder = calendar.date(byAdding: .day, value: 1, to: todayReminder) ?? todayReminder
        } else {
            mostRecentReminder = calendar.date(byAdding: .day, value: -1, to: todayReminder) ?? todayReminder
            nextReminder = todayReminder
        }

        let reminderInfo = preferences.cycleInfo(for: mostRecentReminder)
        let isPauseOrBeforeCurrentPack = reminderInfo.phase != .activePill
            || mostRecentReminder < todayInfo.currentPackStart

        if preferences.isPillForgotten(on: mostRecentReminder) && activeDisclaimer != nil {
            return .forgotten
        }

        if isPauseOrBeforeCurrentPack
            || preferences.isPillTaken(on: mostRecentReminder)
            || preferences.isPillForgotten(on: mostRecentReminder) {
            let hours = roundedHours(from: nextReminder.timeIntervalSince(now))
            return .upcoming(hours: hours, targetReminder: nextReminder)
        }

        let deadline12h = calendar.date(byAdding: .hour, value: 12, to: mostRecentReminder) ?? mostRecentReminder

        if now < deadline12h {
            let hoursLate = roundedHours(from: now.timeIntervalSince(mostRecentReminder))
            return .overdueUnder12h(hoursLate: hoursLate, activeReminder: mostRecentReminder)
        } else {
            let hour = deadline12h.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)))
            let minute = deadline12h.formatted(.dateTime.minute(.twoDigits))
            let deadlineText = "\(hour)h\(minute)"

            return .missedOver12h(deadlineText: deadlineText, activeReminder: mostRecentReminder)
        }
    }

    
    private func roundedHours(from seconds: TimeInterval) -> Int {
        max(0, Int((seconds / 3600).rounded()))
    }

    private func ensurePreferencesExist() {
        guard allPreferences.isEmpty else { return }
        modelContext.insert(UserPreferences())
        try? modelContext.save()
    }

    private func skipBreakAndStartNewPack(preferences: UserPreferences) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            preferences.skipNextPause(for: Date())
            NotificationManager.shared.syncNotifications(with: preferences)
            try? modelContext.save()
        }
    }

    private func markPillAsForgotten(for reminderDate: Date, preferences: UserPreferences) {
        withAnimation(.easeInOut(duration: 0.3)) {
            preferences.recordForgotten(on: reminderDate)
            activeDisclaimer = ForgottenPillDisclaimer.resolve(for: reminderDate, preferences: preferences)
            NotificationManager.shared.syncNotifications(with: preferences)
            try? modelContext.save()
        }
    }


    private func markPillAsTaken(for reminderDate: Date, preferences: UserPreferences) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            preferences.recordTaken(on: reminderDate)
            try? modelContext.save()
            showConfirmation = true
        }

        Task {
            try? await Task.sleep(for: .seconds(3))
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.3)) {
                    showConfirmation = false
                }
            }
        }
    }
}

#Preview {
    HomeView()
        .modelContainer(for: UserPreferences.self, inMemory: true)
}
