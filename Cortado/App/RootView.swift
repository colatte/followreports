import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    /// Holds the first reading on screen until it has shown that it finished.
    @State private var isFirstReading = false

    var body: some View {
        Group {
            switch model.phase {
            case .launching:
                Color(.systemBackground).ignoresSafeArea()
            case .signedOut:
                WelcomeView()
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
        // A first reading takes minutes; a phone that locks itself would cut it short.
        .onChange(of: model.isReading) { _, isReading in
            UIApplication.shared.isIdleTimerDisabled = isReading
        }
        .task(id: scenePhase) {
            guard scenePhase == .active, !model.isReading else { return }
            await model.resume()
        }
    }
}
