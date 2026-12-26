import SwiftUI

/// Pages arrive about once a second; this counts through the numbers between
/// them so the total climbs instead of jumping.
struct CountUp: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0.0
    let value: Int
    let content: (Int) -> Text

    init(_ value: Int, content: @escaping (Int) -> Text) {
        self.value = value
        self.content = content
    }

    var body: some View {
        InterpolatedText(value: shown, content: content)
            .onChange(of: value, initial: true) {
                withAnimation(reduceMotion ? nil : .linear(duration: 1.1)) { shown = Double(value) }
            }
    }
}

private struct InterpolatedText: View, Animatable {
    var value: Double
    let content: (Int) -> Text

    nonisolated var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View { content(Int(value.rounded())) }
}
