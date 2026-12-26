import SwiftUI

struct ActivityView: View {
    let changes: [FollowerChange]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(ActivityDay.days(from: changes)) { DayCard(day: $0) }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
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
}

/// Who left comes first, by name. Who arrived is a strip of faces, which stays
/// the same height on a day that brings 150 people.
private struct DayCard: View {
    let day: ActivityDay

    private static let visibleLosses = 3

    var body: some View {
        Card(title: Text(day.title)) {
            if !day.lost.isEmpty { lost }
            if !day.gained.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    heading(.activityGainedCount(count: day.gained.count))
                    ArrivalStrip(profiles: day.gained) { list(.gained, day.gained) }
                }
            }
        }
    }

    private var lost: some View {
        VStack(alignment: .leading, spacing: 0) {
            // A person alone says it in their own row.
            if day.lost.count > 1 { heading(.activityLostCount(count: day.lost.count)) }
            ForEach(day.lost.prefix(Self.visibleLosses)) { profile in
                ProfileRow(
                    profile: profile,
                    change: .lost,
                    describesChange: day.lost.count == 1,
                    surface: Color(.secondarySystemGroupedBackground)
                )
            }
            if day.lost.count > Self.visibleLosses {
                NavigationLink {
                    list(.lost, day.lost)
                } label: {
                    Text(.activitySeeAll(count: day.lost.count))
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.tint)
                        .frame(minHeight: 44)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private func heading(_ text: LocalizedStringResource) -> some View {
        Text(text).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
    }

    private func list(_ group: PeopleGroup, _ profiles: [Profile]) -> some View {
        PeopleListView(title: Text(group.title), symbol: group.symbol, profiles: profiles, period: day.title)
    }
}

private struct ArrivalStrip<Destination: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let profiles: [Profile]
    @ViewBuilder let destination: Destination

    private static var slots: Int { 4 }

    var body: some View {
        // The last slot says how many more there are, never "+1" in place of a face.
        let shown = profiles.count > Self.slots ? Self.slots - 1 : profiles.count
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(profiles.prefix(shown)) { ProfileRow(profile: $0) }
                if shown < profiles.count {
                    NavigationLink {
                        destination
                    } label: {
                        Text(.activitySeeAll(count: profiles.count)).font(.callout.weight(.semibold))
                    }
                }
            }
        } else {
            HStack(alignment: .top, spacing: 10) {
                ForEach(profiles.prefix(shown)) { profile in
                    ProfileLink(profile: profile) {
                        VStack(alignment: .leading, spacing: 8) {
                            Avatar(url: profile.avatarURL, username: profile.username, size: 60)
                            Text(profile.username).font(.footnote.weight(.medium)).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if shown < profiles.count {
                    NavigationLink {
                        destination
                    } label: {
                        MoreCircle(count: profiles.count - shown).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(Text(.activitySeeAll(count: profiles.count)))
                }
                // Keeps the columns where they are when there are fewer faces.
                ForEach(min(profiles.count, Self.slots)..<Self.slots, id: \.self) { _ in
                    Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
                }
            }
        }
    }
}

private struct MoreCircle: View {
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 60
    let count: Int

    var body: some View {
        Text(count, format: .number.sign(strategy: .always()))
            .font(.headline)
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .padding(6)
            .foregroundStyle(.tint)
            .frame(width: size, height: size)
            .background(.tint.opacity(0.14), in: .circle)
    }
}
