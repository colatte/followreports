import SwiftUI

struct ProgressRing: View {
    let fraction: Double
    let lineWidth: CGFloat
    /// How much of the gray circle is drawn; a pull draws it bit by bit.
    var track = 1.0

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: track)
                .stroke(.fill.secondary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(.tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .animation(.linear(duration: 1.1), value: fraction)
    }
}
