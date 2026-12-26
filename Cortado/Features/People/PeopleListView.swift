import SwiftUI

struct PeopleListView: View {
    @State private var query = ""
    let group: PeopleGroup
    let profiles: [Profile]

    var body: some View {
        let matches = profiles.filter { $0.matches(query) }
        List(matches) { ProfileRow(profile: $0) }
            .listStyle(.plain)
            .overlay {
                if profiles.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text(.peopleEmptyTitle)
                        } icon: {
                            Image(systemName: group.symbol)
                        }
                    } description: {
                        Text(.peopleEmptyDetail)
                    }
                } else if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, prompt: Text(.peopleSearch))
            .navigationTitle(Text(group.title))
            .navigationSubtitle(Text(.peopleCount(count: profiles.count)))
            .navigationBarTitleDisplayMode(.inline)
    }
}
