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
                VStack(spacing: 32) {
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
        .background(Color(.systemGroupedBackground))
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

/// The ring around the person's own photo, the count, and the people just read.
private struct ReadingRing: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var last: ReadingProgress?
    @State private var faces: [Int: Profile] = [:]
    @State private var changes = 0
    let progress: ReadingProgress?
    let isComplete: Bool

    private static let slots = 7

    var body: some View {
        VStack(spacing: 26) {
            ZStack {
                if let account = last?.account {
                    Avatar(url: account.avatarURL, username: account.username, size: 192)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                } else {
                    ProgressView().controlSize(.large)
                }
                ProgressRing(fraction: isComplete ? 1 : last?.fraction ?? 0, lineWidth: 10)
            }
            .frame(width: 236, height: 236)
            count.frame(height: 84)
            HStack(spacing: -10) {
                ForEach(0..<Self.slots, id: \.self) { slot in
                    ZStack {
                        if let profile = faces[slot] {
                            Avatar(url: profile.avatarURL, username: profile.username, size: 48)
                                .padding(3)
                                .background(Color(.systemGroupedBackground), in: .circle)
                                .id(profile.id)
                                .transition(reduceMotion ? .opacity : .scale(scale: 0.7).combined(with: .opacity))
                        }
                    }
                    .frame(width: 54, height: 54)
                }
            }
            .frame(height: 54)
        }
        // Drawn around fixed sizes, so larger text would not fit; the phrase below does grow.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .animation(.smooth, value: last == nil)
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
                    .font(.system(size: 56, weight: .bold).monospacedDigit())
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(last.list == .followers ? .overviewFollowers : .overviewFollowing)
                    .foregroundStyle(.secondary)
            }
            // A new list counts from zero again.
            .id(last.list)
            .transition(.opacity)
            .animation(.smooth, value: last.list)
        } else {
            Color.clear
        }
    }

    /// Each face stays in its place, shrinks a little as it fades, and the next one grows there, one at a time.
    private func showFaces(_ profiles: [Profile]) async {
        for profile in profiles where !faces.values.contains(where: { $0.id == profile.id }) {
            await Avatar.preload(profile.avatarURL)
            if Task.isCancelled { return }
            let isFilling = faces.count < Self.slots
            // Every third place: neighbours never change back to back.
            withAnimation(.smooth(duration: isFilling ? 0.4 : 0.8)) { faces[changes * 3 % Self.slots] = profile }
            changes += 1
            do { try await Task.sleep(for: .milliseconds(isFilling ? 120 : 600)) } catch { return }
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
