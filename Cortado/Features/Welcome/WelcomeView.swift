import SwiftUI

struct WelcomeView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var isSigningIn = false

    var body: some View {
        ScrollView {
            VStack(spacing: 36) {
                // At the largest sizes the words need the room.
                if !typeSize.isAccessibilitySize { WelcomePreview().padding(.horizontal, 12) }
                VStack(spacing: 12) {
                    Text(.welcomeTitle)
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(.welcomeDetail)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.top, 48)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background { WarmBackground() }
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: 16) {
                Text(.welcomeRisk)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button {
                    isSigningIn = true
                } label: {
                    Text(.welcomeContinue)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.extraLarge)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .sheet(isPresented: $isSigningIn) { LoginView() }
    }
}

/// The app in miniature: people arrive and leave while the count follows.
private struct WelcomePreview: View {
    private struct Event: Identifiable {
        let id: Int
        let username: String
        let color: Color
        let kind: FollowerChange.Kind
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 3

    private static let people: [(username: String, color: Color, kind: FollowerChange.Kind)] = [
        ("marina.duarte", .orange, .gained), ("theo.nogueira", .teal, .lost), ("bruna.salles", .indigo, .gained),
        ("caio.bastos", .pink, .gained), ("nina.barros", .blue, .lost), ("otto.vilela", .brown, .gained),
    ]
    private static let visibleRows = 3

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 2) {
                Text(count, format: .number)
                    .font(.system(size: 52, weight: .semibold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText(value: Double(count)))
                Text(.overviewFollowers).font(.subheadline).foregroundStyle(.secondary)
            }
            VStack(spacing: 14) {
                ForEach(events) { event in
                    row(event)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity),
                                removal: .move(edge: .bottom).combined(with: .opacity)
                            )
                        )
                }
            }
            .clipped()
        }
        .padding(24)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 32))
        .shadow(color: .black.opacity(0.08), radius: 24, y: 12)
        .accessibilityHidden(true)
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))  // Cancellation ends the loop.
                if Task.isCancelled { return }
                withAnimation(.smooth(duration: 0.6)) { step += 1 }
            }
        }
    }

    private func row(_ event: Event) -> some View {
        HStack(spacing: 12) {
            Text(event.username.prefix(1).uppercased())
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(event.color.gradient, in: .circle)
                .overlay(alignment: .bottomTrailing) { ChangeBadge(kind: event.kind) }
            VStack(alignment: .leading, spacing: 1) {
                Text(event.username).font(.subheadline.weight(.medium))
                Text(event.kind == .gained ? .activityGained : .activityLost)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.trailing, 4)
        .padding(.vertical, 2)
    }

    private var events: [Event] {
        (0..<Self.visibleRows).map { offset in
            let id = step - offset
            let person = Self.people[id % Self.people.count]
            return Event(id: id, username: person.username, color: person.color, kind: person.kind)
        }
    }

    /// Adds up everyone shown so far, so the number always agrees with the rows.
    private var count: Int {
        (0...step).reduce(1_248) { $0 + (Self.people[$1 % Self.people.count].kind == .gained ? 1 : -1) }
    }
}
