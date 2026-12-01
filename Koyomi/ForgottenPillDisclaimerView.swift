//
//  ForgottenPillDisclaimerView.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import SwiftUI

enum ForgottenPillDisclaimer: Identifiable, Equatable {
    case consecutiveMissed
    case week1SexQuestion
    case week1WithSex
    case week1WithoutSex
    case week2Advice
    case week3SkipPauseAdvice

    var id: String {
        switch self {
        case .consecutiveMissed: return "consecutiveMissed"
        case .week1SexQuestion: return "week1SexQuestion"
        case .week1WithSex: return "week1WithSex"
        case .week1WithoutSex: return "week1WithoutSex"
        case .week2Advice: return "week2Advice"
        case .week3SkipPauseAdvice: return "week3SkipPauseAdvice"
        }
    }

    // Evaluates the rules when a pill is marked as forgotten and updates the schedule if needed
    static func resolve(for forgottenDate: Date, preferences: UserPreferences) -> ForgottenPillDisclaimer {
        // 1. Check if the day before was also forgotten
        if preferences.wasAlsoForgottenTheDayBefore(forgottenDate) {
            return .consecutiveMissed
        }

        // 2. First time forgotten: check pack day d (1...21)
        let info = preferences.cycleInfo(for: forgottenDate)
        let d = info.dayInPack

        if d >= 1 && d <= 7 {
            return .week1SexQuestion
        } else if d > 7 && d <= 14 {
            return .week2Advice
        } else if d > 14 && d <= 21 {
            // Cancel the upcoming 7-day pause so a new 21-day cycle starts right after day 21
            preferences.skipNextPause(for: forgottenDate)
            return .week3SkipPauseAdvice
        } else {
            return .week1SexQuestion
        }
    }
}

struct ForgottenPillDisclaimerOverlay: View {
    @Binding var disclaimer: ForgottenPillDisclaimer?

    var body: some View {
        if let current = disclaimer {
            ZStack {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()

                VStack(spacing: 20) {

                    Text(messageText(for: current))
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    if current == .week1SexQuestion {
                        VStack(spacing: 10) {
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    disclaimer = .week1WithSex
                                }
                            } label: {
                                Text("Oui")
                                    .font(.headline)
                                    .foregroundStyle(Color.koyomiDarkGreen)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white)
                                    .clipShape(Capsule())
                            }

                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    disclaimer = .week1WithoutSex
                                }
                            } label: {
                                Text("Non")
                                    .font(.headline)
                                    .foregroundStyle(Color.koyomiDarkGreen)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white)
                                    .clipShape(Capsule())
                            }
                        }
                    } else {
                        Button {
                            withAnimation(.easeOut(duration: 0.2)) {
                                disclaimer = nil
                            }
                        } label: {
                            Text("J’ai compris")
                                .font(.headline)
                                .foregroundStyle(Color.koyomiDarkGreen)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.white)
                                .clipShape(Capsule())
                        }
                    }
                }
                .padding(24)
                .background(Color.koyomiDarkGreen)
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.white.opacity(0.25), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .shadow(color: .black.opacity(0.4), radius: 20, y: 10)
                .padding(.horizontal, 24)
                .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
        }
    }

    private func messageText(for state: ForgottenPillDisclaimer) -> String {
        switch state {
        case .consecutiveMissed:
            return "Adresse-toi sans tarder à un centre de consultation en santé sexuelle et planning familial, à ton médecin ou aux services d'urgences d'un hôpital"
        case .week1SexQuestion:
            return "As-tu eu des rapports sexuels dans les 7 derniers jours?"
        case .week1WithSex:
            return """
            Prends la pilule oubliée dès que possible, même s'il y en a 2 en même temps.
            
            Demande une contraception d'urgence et utilise un préservatif pendant les 7 prochains jours si il y a des rapports sexuels.
            """
        case .week1WithoutSex:
            return """
            Prends la pilule oubliée dès que possible, même s'il y en a 2 en même temps. 
            
            Utilise un préservatif pendant les 7 prochains jours si il y a des rapports sexuels.
            """
        case .week2Advice:
            return """
            Ne t’inquiètes pas! 
            
            Prends la pilule oubliée dès que possible, même s'il y en a 2 en même temps.
            """
        case .week3SkipPauseAdvice:
            return """
            Prends la pilule oubliée dès que possible, même s'il y en a 2 en même temps. 
            
            Commence une nouvelle plaquette sans faire de pause. 
            
            (Ne t'inquiète pas le système s'est mis à jour automatiquement pour sauter la prochaine pause, tu ne dois rien faire)
            """
        }
    }
}
