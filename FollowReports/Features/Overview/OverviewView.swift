import SwiftUI

struct OverviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @Namespace private var transition
    @State private var isShowingSettings = false
    let archive: AccountArchive

    private var columns: [GridItem] {
        Array(repeating: GridItem(spacing: 12, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    AccountHeader(
                        account: archive.account,
                        netChange: archive.netChangeInLatestReading,
                        updatedAt: archive.latest.takenAt
                    )
                    if case .failed(let failure) = model.reading { FailureCard(failure: failure) }
                    changes
                    people
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .animation(.smooth, value: model.reading)
            }
            .background { WarmBackground() }
            .refreshable { await model.refresh() }
            .navigationTitle(Text(.tabOverview))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(.settingsTitle, systemImage: "gearshape") { isShowingSettings = true }
                }
            }
            .navigationDestination(for: PeopleGroup.self) { group in
                PeopleListView(group: group, profiles: group.profiles(in: archive))
                    .navigationTransition(.zoom(sourceID: group, in: transition))
            }
        }
        .sheet(isPresented: $isShowingSettings) { SettingsView(account: archive.account) }
    }

    private var changes: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                sectionTitle(.overviewChanges)
                Text(.overviewChangesPeriod).font(.subheadline).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach([PeopleGroup.lost, .gained]) { group in
                    link(to: group) { GroupTile(group: group, profiles: group.profiles(in: archive)) }
                }
            }
            if archive.changes.isEmpty {
                Text(.activityEmptyDetail).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var people: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(.overviewPeople)
            VStack(spacing: 0) {
                RelationshipBar(counts: counts).padding(16)
                ForEach(counts, id: \.group) { item in
                    link(to: item.group) { GroupRow(group: item.group, count: item.count) }
                    if item.group != counts.last?.group { Divider().padding(.leading, 60) }
                }
            }
            .padding(.bottom, 4)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
        }
    }

    private var counts: [(group: PeopleGroup, count: Int)] {
        [PeopleGroup.mutuals, .notFollowingBack, .notFollowedBack].map { ($0, $0.profiles(in: archive).count) }
    }

    private func sectionTitle(_ title: LocalizedStringResource) -> some View {
        Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
    }

    private func link(to group: PeopleGroup, @ViewBuilder label: () -> some View) -> some View {
        NavigationLink(value: group, label: label)
            .buttonStyle(.plain)
            .matchedTransitionSource(id: group, in: transition)
    }
}

private struct AccountHeader: View {
    let account: Account
    let netChange: Int
    let updatedAt: Date

    var body: some View {
        VStack(spacing: 16) {
            Avatar(url: account.avatarURL, username: account.username, size: 96)
            VStack(spacing: 2) {
                Text(account.username).font(.title2.bold())
                if !account.fullName.isEmpty {
                    Text(account.fullName).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            HStack(alignment: .top, spacing: 40) {
                count(account.followerCount, .overviewFollowers, change: netChange)
                count(account.followingCount, .overviewFollowing)
            }
            UpdatedLabel(date: updatedAt)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private func count(_ value: Int, _ title: LocalizedStringResource, change: Int = 0) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value, format: .number)
                    .font(.system(.title, design: .rounded).weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText(value: Double(value)))
                if change != 0 {
                    Text(change, format: .number.sign(strategy: .always()))
                        .font(.system(.subheadline, design: .rounded).weight(.semibold).monospacedDigit())
                        .foregroundStyle(change > 0 ? .green : .red)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            Text(title).font(.footnote).foregroundStyle(.secondary)
        }
        .animation(.smooth, value: value)
        .animation(.bouncy, value: change)
        .accessibilityElement(children: .combine)
    }
}

private struct GroupTile: View {
    let group: PeopleGroup
    let profiles: [Profile]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                GroupIcon(group: group)
                Spacer(minLength: 8)
                FacePile(profiles: profiles)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(profiles.count, format: .number)
                    .font(.system(.largeTitle, design: .rounded).weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText(value: Double(profiles.count)))
                Text(group.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .animation(.smooth, value: profiles)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
        .contentShape(.rect(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }
}

/// The latest few faces, overlapping.
private struct FacePile: View {
    let profiles: [Profile]

    var body: some View {
        HStack(spacing: -10) {
            ForEach(profiles.prefix(3)) { profile in
                Avatar(url: profile.avatarURL, username: profile.username, size: 28)
                    .background(Color(.secondarySystemGroupedBackground), in: .circle)
                    .padding(2)
                    .background(Color(.secondarySystemGroupedBackground), in: .circle)
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }
}

private struct GroupIcon: View {
    let group: PeopleGroup
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 32

    var body: some View {
        Image(systemName: group.symbol)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(group.color.gradient, in: .circle)
            .accessibilityHidden(true)
    }
}

/// Everyone in the three groups as one bar, in the rows' colors.
private struct RelationshipBar: View {
    let counts: [(group: PeopleGroup, count: Int)]

    var body: some View {
        let total = max(1, counts.reduce(0) { $0 + $1.count })
        GeometryReader { geometry in
            let visible = counts.filter { $0.count > 0 }
            let width = geometry.size.width - CGFloat(max(0, visible.count - 1)) * 2
            HStack(spacing: 2) {
                ForEach(visible, id: \.group) { item in
                    item.group.color.frame(width: width * CGFloat(item.count) / CGFloat(total))
                }
            }
        }
        .frame(height: 12)
        .background(.fill.tertiary)
        .clipShape(.capsule)
        .animation(.smooth, value: counts.map(\.count))
        .accessibilityHidden(true)
    }
}

private struct GroupRow: View {
    let group: PeopleGroup
    let count: Int

    var body: some View {
        HStack(spacing: 12) {
            GroupIcon(group: group)
            Text(group.title)
            Spacer(minLength: 8)
            Text(count, format: .number)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .contentTransition(.numericText(value: Double(count)))
                .animation(.smooth, value: count)
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

private struct FailureCard: View {
    let failure: ReadingFailure

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text(failure.title)
            } icon: {
                Image(systemName: failure.symbol)
            }.font(.headline)
            Text(failure.detail).font(.subheadline).foregroundStyle(.secondary)
            FailureAction(failure: failure).buttonStyle(.bordered)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
    }
}
