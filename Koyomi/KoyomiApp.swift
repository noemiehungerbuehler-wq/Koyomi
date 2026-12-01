//
//  KoyomiApp.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import SwiftUI
import SwiftData

@main
struct KoyomiApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: UserPreferences.self)
    }
}
