import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var live
    @Environment(\.scenePhase) private var scenePhase
    /// In place of the real one while the person looks around with made-up people.
    @State private var example: AppModel?
    @State private var isExplainingProfile = false
    /// Holds the first reading on screen until it has shown that it finished.
    @State private var isFirstReading = false

    private var model: AppModel { example ?? live }

    var body: some View {
        Group {
            switch model.phase {
            case .launching:
                Color(.systemBackground).ignoresSafeArea()
            case .signedOut:
                WelcomeView { example = .example() }
            case .signedIn:
                if let archive = model.archive, !isFirstReading {
                    MainView(archive: archive)
                } else {
                    FirstReadingView(isComplete: model.archive != nil) { isFirstReading = false }
                        .onAppear { isFirstReading = true }
                }
            }
        }
        .transition(.opacity)
        .animation(.smooth, value: model.phase)
        .animation(.smooth, value: isFirstReading)
        .environment(model)
        .environment(\.openURL, OpenURLAction(handler: open))
        .alert(Text(.examplePersonTitle), isPresented: $isExplainingProfile) {
        } message: {
            Text(.examplePersonDetail)
        }
        .onChange(of: example?.phase) { _, phase in
            if phase == .signedOut { example = nil }
        }
        // A first reading takes minutes; a phone that locks itself would cut it short.
        .onChange(of: model.isReading) { _, isReading in
            UIApplication.shared.isIdleTimerDisabled = isReading
        }
        .task(id: Moment(scenePhase: scenePhase, isExample: model.isExample)) {
            guard scenePhase == .active, !model.isReading else { return }
            await model.resume()
        }
    }

    /// Someone real may have the username of a made-up person.
    private func open(_ url: URL) -> OpenURLAction.Result {
        guard model.isExample, InstagramHost.allows(url) else { return .systemAction }
        isExplainingProfile = true
        return .handled
    }

    /// When to look at the account again.
    private struct Moment: Equatable {
        let scenePhase: ScenePhase
        let isExample: Bool
    }
}
