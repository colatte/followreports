import SwiftUI

struct FirstReadingView: View {
    @Environment(AppModel.self) private var model
    let isComplete: Bool
    let onFinish: () -> Void

    var body: some View {
        Group {
            if case .failed(let failure) = model.reading {
                FirstReadingFailureView(failure: failure)
            } else {
                VStack(spacing: 44) {
                    ReadingRing(progress: progress, isComplete: isComplete)
                    VStack(spacing: 8) {
                        Group {
                            if isComplete {
                                Text(.readingDone).transition(.blurReplace)
                            } else {
                                ReadingPhrase(progress: progress, isFirstReading: true)
                                    .transition(.blurReplace)
                                    // The ring already reads the exact progress aloud.
                                    .accessibilityHidden(true)
                            }
                        }
                        .font(.title2.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        // Fades but keeps its place, so the title does not move at the end.
                        Text(.readingFirstDetail)
                            .foregroundStyle(.secondary)
                            .opacity(isComplete ? 0 : 1)
                    }
                    .multilineTextAlignment(.center)
                    .animation(.smooth, value: isComplete)
                }
                .padding(24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WarmBackground() }
        .sensoryFeedback(.success, trigger: isComplete) { _, isComplete in isComplete }
        .task(id: isComplete) {
            guard isComplete else { return }
            try? await Task.sleep(for: .seconds(1.6))  // If the view goes away, so does the need to wait.
            onFinish()
        }
    }

    private var progress: ReadingProgress? {
        if case .running(let progress) = model.reading { progress } else { nil }
    }
}

/// The count in the middle, the people it is counting around it. At the end
/// they gather into the checkmark.
private struct ReadingRing: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var last: ReadingProgress?
    @State private var faces: [Int: Profile] = [:]
    let progress: ReadingProgress?
    let isComplete: Bool

    private static let ringSize: CGFloat = 190
    private static let orbit: CGFloat = 138
    private static let faceSizes: [CGFloat] = [48, 36, 44, 34, 46, 38, 42, 34]

    var body: some View {
        ZStack {
            ForEach(Self.faceSizes.indices, id: \.self) { slot in face(in: slot) }
            ProgressRing(fraction: isComplete ? 1 : last?.fraction ?? 0, lineWidth: 10)
                .frame(width: Self.ringSize, height: Self.ringSize)
            if isComplete {
                Image(systemName: "checkmark")
                    .font(.system(size: 68, weight: .semibold))
                    .foregroundStyle(.tint)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            } else {
                count.transition(.scale(scale: 0.8).combined(with: .opacity))
            }
        }
        .frame(width: Self.orbit * 2 + 48, height: Self.orbit * 2 + 48)
        // The ring has a fixed size, so larger text would not fit; the phrase below does grow.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .animation(.bouncy(duration: 0.6), value: isComplete)
        .onChange(of: progress, initial: true) { if let progress { last = progress } }
        .task(id: last?.faces) { await showFaces(last?.faces ?? []) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(isComplete ? .readingDone : last?.label ?? .readingStarting))
        .accessibilityAddTraits(.updatesFrequently)
    }

    @ViewBuilder private var count: some View {
        if let last {
            VStack(spacing: 0) {
                CountUp(last.read) { Text($0, format: .number) }
                    .font(.system(size: 52, weight: .semibold, design: .rounded).monospacedDigit())
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(last.list == .followers ? .overviewFollowers : .overviewFollowing)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(width: Self.ringSize - 44)
            // A new list counts from zero again.
            .id(last.list)
            .transition(.opacity)
            .animation(.smooth, value: last.list)
        } else {
            ProgressView().controlSize(.large)
        }
    }

    private func face(in slot: Int) -> some View {
        let angle = Angle.degrees(Double(slot) / Double(Self.faceSizes.count) * 360 - 70)
        let distance = isComplete && !reduceMotion ? 0 : Self.orbit
        return ZStack {
            if let profile = faces[slot] {
                Avatar(url: profile.avatarURL, username: profile.username, size: Self.faceSizes[slot])
                    .id(profile.id)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
            }
        }
        .scaleEffect(isComplete ? 0.3 : 1)
        .opacity(isComplete ? 0 : 1)
        .offset(x: cos(angle.radians) * distance, y: sin(angle.radians) * distance)
    }

    /// One at a time around the ring, spread over the wait for the next page.
    private func showFaces(_ profiles: [Profile]) async {
        // Every third slot: neighbours never change back to back.
        for (index, profile) in profiles.prefix(Self.faceSizes.count).enumerated() {
            withAnimation(.bouncy(duration: 0.5)) { faces[index * 3 % Self.faceSizes.count] = profile }
            do { try await Task.sleep(for: .milliseconds(120)) } catch { return }
        }
    }
}

extension ReadingProgress {
    /// The exact progress, for VoiceOver.
    var label: LocalizedStringResource {
        switch list {
        case .followers: .readingFollowers(read: read, expected: expected)
        case .following: .readingFollowing(read: read, expected: expected)
        }
    }
}
