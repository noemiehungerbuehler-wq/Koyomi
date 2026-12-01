//
//  UserPreferences.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import Foundation
import SwiftData

enum PillRegimen: String, CaseIterable, Codable, Identifiable {
    case withBreak = "Avec pause"
    case continuous = "En continu"

    var id: String { rawValue }
}

nonisolated struct DayCycleInfo: Equatable, Sendable {
    enum Phase: Equatable, Sendable {
        case beforePack
        case activePill // 21 days
        case pauseWeek  // 7 days
    }

    let phase: Phase
    let dayInPack: Int // 1...21 during activePill, 22...28 during pauseWeek
    let currentPackStart: Date
}


@Model
final class UserPreferences {
    var regimenRawValue: String
    var notificationsEnabled: Bool
    var reminderTime: Date
    var lastPackStartDate: Date = Calendar.current.startOfDay(for: Date())
    var lastTakenDate: Date? = nil
    var lastForgottenDate: Date? = nil
    var takenDates: [Date] = []
    var forgottenDates: [Date] = []
    var skipPausePackStarts: [Date] = []

    var regimen: PillRegimen {
        get { PillRegimen(rawValue: regimenRawValue) ?? .withBreak }
        set { regimenRawValue = newValue.rawValue }
    }
    
    // initialisation when user has not registered any preferences
    init(
        regimen: PillRegimen = .withBreak,
        notificationsEnabled: Bool = false,
        reminderTime: Date = Calendar.current.date(bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? Date(),
        lastPackStartDate: Date = Calendar.current.startOfDay(for: Date()),
        lastTakenDate: Date? = nil,
        lastForgottenDate: Date? = nil,
        takenDates: [Date] = [],
        forgottenDates: [Date] = [],
        skipPausePackStarts: [Date] = []
    ) {
        self.regimenRawValue = regimen.rawValue
        self.notificationsEnabled = notificationsEnabled
        self.reminderTime = reminderTime
        self.lastPackStartDate = Calendar.current.startOfDay(for: lastPackStartDate)
        self.lastTakenDate = lastTakenDate
        self.lastForgottenDate = lastForgottenDate
        self.takenDates = takenDates
        self.forgottenDates = forgottenDates
        self.skipPausePackStarts = skipPausePackStarts
    }

    // MARK: - Cycle & Pack Day Calculation

    func cycleInfo(for date: Date) -> DayCycleInfo {
        // Convert date and lastPackStartDate to midnight (startOfDay) so time-of-day differences never skew day counts
        let calendar = Calendar.current
        let target = calendar.startOfDay(for: date)
        var cursor = calendar.startOfDay(for: lastPackStartDate)
        
        // before the first pack
        if target < cursor {
            return DayCycleInfo(phase: .beforePack, dayInPack: 0, currentPackStart: cursor)
        }

        // step through packs: start from lastPackStartDate, walk forward pack by pack until cycle containing target is found
        while true {
            // check if the current pack's start date is in skipPausePackStarts
            let isPauseSkipped = skipPausePackStarts.contains { calendar.isDate($0, inSameDayAs: cursor) }
            let activeDays = 21
            // set activeDays = 21 and pauseDays = 7 (if regimen == .withBreak and the pause wasn't skipped) or 0 (if continuous or skipped), giving a totalCycleDays of either 28 or 21
            let pauseDays = (regimen == .withBreak && !isPauseSkipped) ? 7 : 0
            let totalCycleDays = activeDays + pauseDays

            // Compute daysOffset from the current pack's start (cursor) to target
            let daysOffset = calendar.dateComponents([.day], from: cursor, to: target).day ?? 0
            if daysOffset < totalCycleDays { // target belongs to this pack
                // days 0...20 return .activePill (dayInPack 1...21)
                if daysOffset < activeDays {
                    return DayCycleInfo(
                        phase: .activePill,
                        dayInPack: daysOffset + 1,
                        currentPackStart: cursor
                    )
                }
                // days 21...27 return .pauseWeek (dayInPack 22...28)
                else {
                    return DayCycleInfo(
                        phase: .pauseWeek,
                        dayInPack: daysOffset + 1,
                        currentPackStart: cursor
                    )
                }
            }
            // otherwise, advance cursor by totalCycleDays (21 or 28 days) and check the next pack
            guard let nextCursor = calendar.date(byAdding: .day, value: totalCycleDays, to: cursor) else {
                return DayCycleInfo(phase: .activePill, dayInPack: 1, currentPackStart: cursor)
            }
            cursor = nextCursor
        }
    }

    // Cancel the upcoming 7-day pause after the current 21-day pack so a new 21-day cycle starts immediately
    func skipNextPause(for date: Date) {
        let info = cycleInfo(for: date)
        guard info.phase != .beforePack else { return }
        let packStart = Calendar.current.startOfDay(for: info.currentPackStart)
        if !skipPausePackStarts.contains(where: { Calendar.current.isDate($0, inSameDayAs: packStart) }) {
            skipPausePackStarts.append(packStart)
        }
    }

    // Checks if today's active pack is inside skipPausePackStarts -> s.t. ProfileView displays "Prochaine pause annulée" notice
    var hasUpcomingSkippedPause: Bool {
        let currentInfo = cycleInfo(for: Date())
        return skipPausePackStarts.contains {
            Calendar.current.isDate($0, inSameDayAs: currentInfo.currentPackStart)
        }
    }

    // MARK: - History Helpers

    func isPillTaken(on date: Date) -> Bool {
        let target = Calendar.current.startOfDay(for: date)
        if takenDates.contains(where: { Calendar.current.isDate($0, inSameDayAs: target) }) {
            return true
        }
        if let lastTakenDate, Calendar.current.isDate(lastTakenDate, inSameDayAs: target) {
            return true
        }
        return false
    }

    func isPillForgotten(on date: Date) -> Bool {
        let target = Calendar.current.startOfDay(for: date)
        if forgottenDates.contains(where: { Calendar.current.isDate($0, inSameDayAs: target) }) {
            return true
        }
        if let lastForgottenDate, Calendar.current.isDate(lastForgottenDate, inSameDayAs: target) {
            return true
        }
        return false
    }

    func wasAlsoForgottenTheDayBefore(_ date: Date) -> Bool {
        guard let dayBefore = Calendar.current.date(byAdding: .day, value: -1, to: date) else {
            return false
        }
        return isPillForgotten(on: dayBefore)
    }

    func recordTaken(on date: Date) {
        let day = Calendar.current.startOfDay(for: date)
        forgottenDates.removeAll { Calendar.current.isDate($0, inSameDayAs: day) }
        if !takenDates.contains(where: { Calendar.current.isDate($0, inSameDayAs: day) }) {
            takenDates.append(day)
        }
        lastTakenDate = date
        if let lastForgottenDate, Calendar.current.isDate(lastForgottenDate, inSameDayAs: day) {
            self.lastForgottenDate = nil
        }
    }

    func recordForgotten(on date: Date) {
        let day = Calendar.current.startOfDay(for: date)
        takenDates.removeAll { Calendar.current.isDate($0, inSameDayAs: day) }
        if !forgottenDates.contains(where: { Calendar.current.isDate($0, inSameDayAs: day) }) {
            forgottenDates.append(day)
        }
        lastForgottenDate = date
        if let lastTakenDate, Calendar.current.isDate(lastTakenDate, inSameDayAs: day) {
            self.lastTakenDate = nil
        }
    }
    // cycle tapped day in CalendarView through three states: Unlogged -> Taken -> Forgotten -> Unlogged
    // for user to recover from errors
    func toggleDayStatus(on date: Date) {
        let day = Calendar.current.startOfDay(for: date)
        if isPillTaken(on: day) {
            recordForgotten(on: day)
        } else if isPillForgotten(on: day) {
            forgottenDates.removeAll { Calendar.current.isDate($0, inSameDayAs: day) }
            if let lastForgottenDate, Calendar.current.isDate(lastForgottenDate, inSameDayAs: day) {
                self.lastForgottenDate = nil
            }
        } else {
            recordTaken(on: day)
        }
    }

}
