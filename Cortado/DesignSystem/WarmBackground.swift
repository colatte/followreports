import SwiftUI

/// The app's one touch of color: warm at the top, gone before the content.
struct WarmBackground: View {
    var body: some View {
        LinearGradient(
            colors: [.accentColor.opacity(0.24), .clear],
            startPoint: .top,
            endPoint: UnitPoint(x: 0.5, y: 0.5)
        )
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea()
    }
}
