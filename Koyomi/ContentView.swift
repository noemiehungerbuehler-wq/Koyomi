//
//  ContentView.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    enum Tab {
        case home
        case calendar
        case profile
    }

    @Environment(\.scenePhase) private var scenePhase
    @Query private var allPreferences: [UserPreferences]
    @State private var selectedTab: Tab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Image(systemName: "house")
                }
                .tag(Tab.home)

            CalendarView()
                .tabItem {
                    Image(systemName: "calendar")
                }
                .tag(Tab.calendar)

            ProfileView()
                .tabItem {
                    Image(systemName: "person")
                }
                .tag(Tab.profile)
        }
        .tint(.white)
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active, let preferences = allPreferences.first {
                NotificationManager.shared.syncNotifications(with: preferences)
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: UserPreferences.self, inMemory: true)
}
