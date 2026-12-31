import SwiftUI

/// Barq asks for ratings of its own (since 1.4). Inside Merula it stays quiet.
@MainActor
final class ReviewMoment: ObservableObject {
    static let shared = ReviewMoment()
    @Published private(set) var step: Int?
    @Published private(set) var isDue = false
    func transferDone(bytes: Int64, seconds: Double) {}
    func screenIsDone() {}
    func leave() {}
    #if DEBUG
    func showDemo(_ step: Int) {}
    #endif
}

struct ReviewNote: View {
    var body: some View { EmptyView() }
}

struct ReviewCard: ViewModifier {
    func body(content: Content) -> some View { content }
}
