import SwiftUI

/// Merula introduces Barq with a page of its own (Sahra/Barq/BarqIntro.swift), so this is never shown.
struct OnboardingView: View {
    let done: () -> Void
    var body: some View { Color.clear.onAppear(perform: done) }
}
