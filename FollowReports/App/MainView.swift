import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    @State private var tab = MainTab.overview
    let archive: AccountArchive

    var body: some View {
        TabView(selection: $tab) {
            Tab(.tabOverview, systemImage: "person.2.fill", value: MainTab.overview) {
                OverviewView(archive: archive)
            }
            Tab(.tabActivity, systemImage: "clock.fill", value: MainTab.activity) {
                ActivityView(changes: archive.changes)
            }
            Tab(value: MainTab.search, role: .search) {
                PeopleSearchView(snapshot: archive.latest)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: model.isReading && tab != .overview) {
            ReadingAccessory()
        }
        .sensoryFeedback(trigger: model.reading) { old, new in
            switch (old, new) {
            case (.running, .idle): .success
            case (.running, .failed): .error
            default: nil
            }
        }
    }
}

private enum MainTab {
    case overview
    case activity
    case search
}
