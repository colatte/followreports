import SwiftUI

struct Card<Content: View>: View {
    var title: Text?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            title?.font(.title2.bold()).accessibilityAddTraits(.isHeader)
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 30))
    }
}

/// Most of what it dresses has no arrow or outline, so the press itself has to answer.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.5 : 1)
            .animation(.smooth(duration: 0.2), value: configuration.isPressed)
    }
}
