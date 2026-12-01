//
//  ProfileView.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import SwiftUI
import SwiftData

struct ProfileView: View {
    // inject SwiftData's modelContext from the environment to insert and save data
    @Environment(\.modelContext) private var modelContext
    // stores all saved UserPreferences in allPreferences, (using SwiftData)
    @Query private var allPreferences: [UserPreferences]

    var body: some View {
        NavigationStack {
            Group {
                // user has saved preferences
                if let preferences = allPreferences.first {
                    // If preferences is found, render ProfileFormView and passe preferences into it
                    ProfileFormView(preferences: preferences)
                }
                // first time user opens app and no preferences are saved yet
                else {
                    // Automatic initialization: When allPreferences is empty, this shows a ProgressView and runs ensurePreferencesExist(), which inserts a single default UserPreferences() object into modelContext and saves it.
                    ProgressView()
                        .tint(.white)
                        .onAppear {
                            ensurePreferencesExist()
                        }
                }
            }
            .koyomiGreenScreen()
            .navigationTitle("Profil")
        }
    }

    private func ensurePreferencesExist() {
        guard allPreferences.isEmpty else { return }
        modelContext.insert(UserPreferences())
        try? modelContext.save()
    }
}

// MARK: - View w/ user preferences

private struct ProfileFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var preferences: UserPreferences
    @State private var showPermissionDeniedAlert = false

    var body: some View {
        Form { // 2 sections
            Section("Prise de la pilule") {
                Picker("Mode de prise", selection: $preferences.regimen) {
                    ForEach(PillRegimen.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                .tint(.white)

                DatePicker(
                    "Début de la plaquette",
                    selection: $preferences.lastPackStartDate,
                    displayedComponents: .date
                )

                DatePicker(
                    "Heure de prise de la pilule",
                    selection: $preferences.reminderTime,
                    displayedComponents: .hourAndMinute
                )
                // when next break should be canceled, add a disclaimer
                if preferences.hasUpcomingSkippedPause {
                    Label("Prochaine pause annulée (nouvelle plaquette directe après 21 jours)", systemImage: "arrow.triangle.2.circlepath")
                        .font(.footnote)
                        .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.45))
                }
            }
            .listRowBackground(Color.koyomiCardFill)

            Section("Rappels") {
                Toggle("Activer les notifications", isOn: $preferences.notificationsEnabled.animation())
                    .tint(.green)
            }
            .listRowBackground(Color.koyomiCardFill)
        }
        .scrollContentBackground(.hidden)
        .foregroundStyle(.white)
        
        // MARK: - update user pref.
        // toggle notifications
        .onChange(of: preferences.notificationsEnabled) { _, isEnabled in
            handleNotificationToggle(isEnabled: isEnabled)
        }
        // when user changes the reminder time
        .onChange(of: preferences.reminderTime) { _, _ in
            NotificationManager.shared.syncNotifications(with: preferences)
            try? modelContext.save()
        }
        // when user changes "avec pause" / "en continu"
        .onChange(of: preferences.regimenRawValue) { _, _ in
            NotificationManager.shared.syncNotifications(with: preferences)
            try? modelContext.save()
        }
        // when user changes when last plaquette started
        .onChange(of: preferences.lastPackStartDate) { _, _ in
            NotificationManager.shared.syncNotifications(with: preferences)
            try? modelContext.save()
        }
        .alert("Notifications désactivées", isPresented: $showPermissionDeniedAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Autorise les notifications dans les Réglages de ton iPhone pour recevoir tes rappels quotidiens.")
        }
    }

    private func handleNotificationToggle(isEnabled: Bool) {
        if isEnabled {
            Task {
                let granted = await NotificationManager.shared.requestAuthorization()
                if granted {
                    NotificationManager.shared.syncNotifications(with: preferences)
                } else {
                    preferences.notificationsEnabled = false
                    showPermissionDeniedAlert = true
                }
                try? modelContext.save()
            }
        } else {
            NotificationManager.shared.syncNotifications(with: preferences)
            try? modelContext.save()
        }
    }
}

#Preview {
    ProfileView()
        .modelContainer(for: UserPreferences.self, inMemory: true)
        .preferredColorScheme(.dark)
}
