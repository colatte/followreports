import SwiftUI

struct PeopleListView: View {
    @State private var query = ""
    let group: PeopleGroup
    let profiles: [Profile]
    /// The day the list is about, when it is about one.
    var period: String?
    var note: LocalizedStringResource?

    var body: some View {
        let matches = profiles.filter { $0.matches(query) }
        PeopleList(profiles: matches, heading: heading(count: matches.count), note: note)
            .overlay {
                if profiles.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text(.peopleEmptyTitle)
                        } icon: {
                            Image(systemName: group.symbol)
                        }
                    } description: {
                        Text(group.emptyDetail)
                    }
                } else if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text(.peopleSearch)
            )
            .navigationTitle(Text(group.title))
            .navigationBarTitleDisplayMode(.large)
    }

    /// In the list because a `navigationSubtitle` makes the large title open collapsed.
    private func heading(count: Int) -> Text {
        let people = Text(.peopleCount(count: count))
        return if let period { Text("\(people) · \(period)") } else { people }
    }
}

struct PeopleList: View {
    let profiles: [Profile]
    var heading: Text?
    var note: LocalizedStringResource?

    var body: some View {
        List {
            if let heading, !profiles.isEmpty {
                heading
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 0, trailing: 20))
            }
            if let note, !profiles.isEmpty {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
            }
            ForEach(profiles) { profile in
                ProfileRow(profile: profile)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
            }
        }
        .listStyle(.plain)
        .environment(\.defaultMinListRowHeight, 24)
    }
}
