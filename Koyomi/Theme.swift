//
//  Theme.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import SwiftUI

extension Color {
    // dark green for background
    static let koyomiDarkGreen = Color(red: 0.09, green: 0.23, blue: 0.17)
    // translucent card overlay for forms and calendar months
    static let koyomiCardFill = Color.white.opacity(0.1)
}

struct KoyomiGreenScreenModifier: ViewModifier {
    func body(content: Content) -> some View {
        ZStack {
            Color.koyomiDarkGreen
                .ignoresSafeArea()
            
            content
                .foregroundStyle(.white)
        }
    }
}

extension View {
    func koyomiGreenScreen() -> some View {
        modifier(KoyomiGreenScreenModifier())
    }
}
