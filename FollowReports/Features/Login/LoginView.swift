import SwiftUI
import WebKit

struct LoginView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var page = WebPage(
        configuration: InstagramHost.pageConfiguration,
        navigationDecider: LoginNavigationDecider()
    )
    @State private var isUnreachable = false
    @State private var isOpening = true
    @State private var attempt = 0

    var body: some View {
        NavigationStack {
            WebView(page)
                .webViewBackForwardNavigationGestures(.disabled)
                .ignoresSafeArea(edges: .bottom)
                .overlay { if isOpening { ProgressView(.loginLoading).labelsHidden() } }
                .overlay { if isUnreachable { unreachable } }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                    ToolbarItem(placement: .principal) { address }
                }
        }
        .interactiveDismissDisabled()
        .task(id: attempt) { await open() }
        .task { await waitForSession() }
    }

    /// The person is about to type a password: show whose page this is.
    @ViewBuilder private var address: some View {
        if let host = page.url?.host(), page.hasOnlySecureContent {
            Label(host, systemImage: "lock.fill")
                .labelStyle(.titleAndIcon)
                .font(.subheadline.weight(.medium))
                .accessibilityLabel(Text(.loginSecure(host: host)))
        }
    }

    private var unreachable: some View {
        ContentUnavailableView {
            Label {
                Text(.loginUnreachableTitle)
            } icon: {
                Image(systemName: "wifi.slash")
            }
        } description: {
            Text(.loginUnreachableDetail)
        } actions: {
            Button(.commonTryAgain) { attempt += 1 }.buttonStyle(.glassProminent).tint(Color(.brand))
        }
        .background(.background)
    }

    private func open() async {
        isUnreachable = false
        isOpening = true
        defer { isOpening = false }
        guard let url = URL(string: "https://www.instagram.com/accounts/login/") else { return }
        do {
            for try await _ in page.load(url) {}
        } catch {
            isUnreachable = page.url == nil && !Task.isCancelled
        }
    }

    /// Instagram signs in without loading a new page, so no navigation event
    /// marks the moment; the session cookie does.
    private func waitForSession() async {
        while !Task.isCancelled {
            if await model.source.signedInAccountID() != nil {
                dismiss()
                await Task { await model.resume() }.value
                return
            }
            try? await Task.sleep(for: .seconds(1))  // Cancellation ends the loop above.
        }
    }
}

private struct LoginNavigationDecider: WebPage.NavigationDeciding {
    func decidePolicy(
        for action: WebPage.NavigationAction,
        preferences: inout WebPage.NavigationPreferences
    ) async -> WKNavigationActionPolicy {
        // Embedded frames carry Instagram's own checks; only the page itself is held here.
        if let target = action.target, !target.isMainFrame { return .allow }
        guard let url = action.request.url else { return .cancel }
        return InstagramHost.allows(url) ? .allow : .cancel
    }
}
