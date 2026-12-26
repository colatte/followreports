import SwiftUI

struct ActivityView: View {
    let changes: [FollowerChange]

    var body: some View {
        NavigationStack {
            List {
                ForEach(days, id: \.date) { day in
                    Section {
                        ForEach(day.changes) { change in
                            ProfileRow(profile: change.profile, change: change.kind)
                        }
                    } header: {
                        Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide))
                    }
                }
            }
            .listStyle(.plain)
            .overlay {
                if changes.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text(.activityEmptyTitle)
                        } icon: {
                            Image(systemName: "clock")
                        }
                    } description: {
                        Text(.activityEmptyDetail)
                    }
                }
            }
            .navigationTitle(Text(.tabActivity))
        }
    }

    private var days: [(date: Date, changes: [FollowerChange])] {
        Dictionary(grouping: changes) { Calendar.current.startOfDay(for: $0.detectedAt) }
            .map { (date: $0.key, changes: $0.value) }
            .sorted { $0.date > $1.date }
    }
}
