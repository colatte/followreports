import SwiftUI

struct WelcomeView: View {
    @State private var isSigningIn = false
    let showExample: () -> Void

    var body: some View {
        // The words always fit whole: a short screen gets a smaller preview, and
        // the largest text sizes get none and scroll.
        ViewThatFits(in: .vertical) {
            page { WelcomePreview(showsAccount: true) }
            page { WelcomePreview(showsAccount: false) }
            panel {
                ScrollView {
                    words
                    notice
                }
                .scrollBounceBehavior(.basedOnSize)
                .safeAreaBar(edge: .bottom) { actions }
            }
        }
        .background {
            LinearGradient(colors: [Color(.brandLight), Color(.brand)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $isSigningIn) { LoginView() }
    }

    private func page(@ViewBuilder preview: () -> some View) -> some View {
        VStack(spacing: 0) {
            preview()
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 32)
            panel {
                VStack(spacing: 0) {
                    words
                    Spacer(minLength: 0)
                    notice
                    actions
                }
            }
        }
    }

    private func panel(@ViewBuilder content: () -> some View) -> some View {
        content().background {
            UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34)
                .fill(Color(.systemBackground))
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var words: some View {
        VStack(spacing: 12) {
            Text(.welcomeTitle)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(.welcomeDetail).foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.top, 34)
        .padding(.bottom, 16)
    }

    private var notice: some View {
        VStack(spacing: 6) {
            Text(.welcomeRisk).foregroundStyle(.secondary)
            PrivacyPolicyLink()
        }
        .font(.footnote)
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    private var actions: some View {
        VStack(spacing: 14) {
            Button {
                isSigningIn = true
            } label: {
                Text(.welcomeContinue)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(Color(.brand))
            .controlSize(.extraLarge)
            Button(.welcomeExample, action: showExample).font(.headline)
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.center)
        // They stay on screen while the words scroll, so they cannot take all of it.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }
}

/// The app in miniature: people leave and arrive while the count follows.
private struct WelcomePreview: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    let showsAccount: Bool

    private static let leaving = ["theo.nogueira", "caio.bastos"]
    private static let arriving = ["marina.duarte", "bruna.salles", "nina.barros", "otto.vilela"]

    var body: some View {
        // One row changes at a time: first who arrived, then who left.
        let left = Self.leaving[step / 2 % Self.leaving.count]
        let arrived = Self.arriving[(step + 1) / 2 % Self.arriving.count]
        VStack(spacing: -50) {
            if showsAccount { account }
            VStack(spacing: 6) {
                row(left, .lost).padding(.trailing, 56)
                row(arrived, .gained).padding(.leading, 56)
            }
        }
        .accessibilityHidden(true)
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.4))  // Cancellation ends the loop.
                if Task.isCancelled { return }
                withAnimation(.smooth(duration: 0.6)) { step += 1 }
            }
        }
    }

    private var account: some View {
        VStack(spacing: 10) {
            HStack(spacing: 0) {
                CountLabel(value: 240 + step % 2, title: .overviewFollowers)
                portrait("cafe.aurora", size: 100)
                CountLabel(value: 180, title: .overviewFollowing)
            }
            Text(verbatim: "cafe.aurora").font(.headline)
        }
        .padding(.top, 22)
        .padding(.bottom, 70)
        .background { panel(Color(.secondarySystemGroupedBackground), radius: 30) }
        .padding(.horizontal, 14)
    }

    private func row(_ username: String, _ kind: FollowerChange.Kind) -> some View {
        let surface = Color(.tertiarySystemBackground)
        return HStack(spacing: 14) {
            portrait(username, size: 52).overlay(alignment: .bottomTrailing) {
                ChangeBadge(kind: kind, surface: surface)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(username).font(.headline)
                Text(kind == .gained ? .activityGained : .activityLost)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .id(username)
        .transition(.blurReplace)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background { panel(surface, radius: 24) }
    }

    private func panel(_ color: Color, radius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: radius).fill(color).shadow(color: .black.opacity(0.18), radius: 16, y: 8)
    }

    private func portrait(_ username: String, size: CGFloat) -> some View {
        Avatar(url: Bundle.main.url(forResource: username, withExtension: "jpg"), username: username, size: size)
    }
}
