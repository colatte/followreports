import SwiftUI

@main
struct FollowReportsApp: App {
    @State private var model = AppModel.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
    }
}

extension AppModel {
    static func live() -> AppModel {
        #if DEBUG
            // The app also hosts the unit tests, which must not read a signed-in account.
            let process = ProcessInfo.processInfo
            if process.arguments.contains("-demo") || process.environment["XCTestConfigurationFilePath"] != nil {
                return .demo()
            }
        #endif
        return AppModel(source: WebSessionInstagramSource(), store: FileArchiveStore())
    }
}
