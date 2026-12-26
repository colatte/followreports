import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    let archive: AccountArchive

    var body: some View {
        TabView {
            Tab(.tabOverview, systemImage: "person.2.fill") {
                OverviewView(archive: archive)
            }
            Tab(.tabActivity, systemImage: "clock.fill") {
                ActivityView(changes: archive.changes)
            }
            Tab(role: .search) {
                PeopleSearchView(snapshot: archive.latest)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: model.isReading) {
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
