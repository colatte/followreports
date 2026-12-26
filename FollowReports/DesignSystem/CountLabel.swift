import SwiftUI

/// Beside the account photo, in the Overview and in its miniature on the welcome screen.
struct CountLabel: View {
    let value: Int
    let title: LocalizedStringResource

    var body: some View {
        VStack(spacing: 0) {
            Text(value, format: .number)
                .font(.title.bold().monospacedDigit())
                .contentTransition(.numericText(value: Double(value)))
            Text(title).font(.footnote).foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity)
        .animation(.smooth, value: value)
        .accessibilityElement(children: .combine)
    }
}
