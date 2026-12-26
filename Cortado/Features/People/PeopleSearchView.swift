import SwiftUI

struct PeopleSearchView: View {
    @State private var query = ""
    let snapshot: Snapshot

    var body: some View {
        let matches = query.isEmpty ? [] : everyone.filter { $0.matches(query) }
        NavigationStack {
            List(matches) { ProfileRow(profile: $0) }
                .listStyle(.plain)
                .overlay {
                    if query.isEmpty {
                        ContentUnavailableView {
                            Label {
                                Text(.searchPromptTitle)
                            } icon: {
                                Image(systemName: "magnifyingglass")
                            }
                        } description: {
                            Text(.searchPromptDetail)
                        }
                    } else if matches.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                }
                .navigationTitle(Text(.tabSearch))
                .searchable(text: $query, prompt: Text(.peopleSearch))
        }
    }

    private var everyone: [Profile] { snapshot.followers + snapshot.notFollowingBack }
}
