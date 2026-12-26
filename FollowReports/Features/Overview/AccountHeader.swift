import SwiftUI

/// How far the page is pulled past its top. Apart from the page, so that a
/// finger moving redraws only the ring.
@MainActor
@Observable
final class RefreshPull {
    static let threshold: CGFloat = 80
    var distance: CGFloat = 0
}

struct AccountHeader: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let account: Account
    let pull: RefreshPull

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(spacing: 16) {
                    AccountPhoto(account: account, pull: pull)
                    count(account.followerCount, .overviewFollowers)
                    count(account.followingCount, .overviewFollowing)
                }
            } else {
                HStack(spacing: 0) {
                    count(account.followerCount, .overviewFollowers)
                    AccountPhoto(account: account, pull: pull)
                    count(account.followingCount, .overviewFollowing)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func count(_ value: Int, _ title: LocalizedStringResource) -> some View {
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

/// The photo inside the ring that shows a pull and then the reading.
private struct AccountPhoto: View {
    @Environment(AppModel.self) private var model
    /// Keeps the ring up for a moment so it is seen to close.
    @State private var isClosing = false
    let account: Account
    let pull: RefreshPull

    var body: some View {
        let isVisible = model.isReading || isClosing
        ZStack {
            Avatar(url: account.avatarURL, username: account.username, size: 116)
            ProgressRing(
                fraction: fraction,
                lineWidth: 4,
                track: isVisible ? 1 : min(1, pull.distance / RefreshPull.threshold)
            )
            .frame(width: 136, height: 136)
            .opacity(isVisible || pull.distance > 4 ? 1 : 0)
            .animation(.smooth, value: isVisible)
        }
        // The ring is drawn around a fixed size.
        .dynamicTypeSize(.large)
        .onChange(of: model.reading) { old, new in
            guard case .running = old, new == .idle else { return }
            isClosing = true
        }
        .task(id: isClosing) {
            guard isClosing else { return }
            try? await Task.sleep(for: .seconds(1.3))  // If the view goes away, so does the need to wait.
            isClosing = false
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(account.username))
        .accessibilityValue(progress.map { Text($0.label) } ?? Text(verbatim: ""))
        // VoiceOver and Switch Control have no pull to make.
        .accessibilityAction(named: Text(.readingRefresh)) { Task { await model.refresh() } }
    }

    private var progress: ReadingProgress? {
        if case .running(let progress) = model.reading { progress } else { nil }
    }

    private var fraction: Double {
        isClosing ? 1 : progress?.fraction ?? 0
    }
}
