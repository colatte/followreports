import SwiftUI

struct OverviewView: View {
    @Environment(AppModel.self) private var model
    @Namespace private var transition
    @State private var isShowingSettings = false
    @State private var pull = RefreshPull()
    @State private var releases = 0
    let archive: AccountArchive

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    AccountHeader(account: archive.account, pull: pull).padding(.vertical, 10)
                    if model.isExample { ExampleCard() }
                    if case .failed(let failure) = model.reading { FailureCard(failure: failure) }
                    changes
                    people
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .animation(.smooth, value: model.reading)
            }
            .background(Color(.systemGroupedBackground))
            // In place of `refreshable`: its spinner would hold the page down for
            // the minutes a reading takes, next to a ring that says how far it is.
            .scrollBounceBehavior(.always)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                max(0, -(geometry.contentOffset.y + geometry.contentInsets.top))
            } action: { _, distance in
                pull.distance = distance
            }
            .onScrollPhaseChange { old, new in
                guard old == .interacting, new != .interacting else { return }
                guard pull.distance >= RefreshPull.threshold, !model.isReading else { return }
                releases += 1
                Task { await model.refresh() }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: releases)
            .navigationTitle(Text(.tabOverview))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                // The pull has no sign of its own; this is how people find out they can update.
                ToolbarItem(placement: .topBarLeading) {
                    Button(.readingRefresh, systemImage: "arrow.clockwise") { Task { await model.refresh() } }
                        .disabled(model.isReading)
                }
                ToolbarItem(placement: .principal) {
                    AccountTitle(username: archive.account.username, updatedAt: archive.latest.takenAt)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(.settingsTitle, systemImage: "gearshape") { isShowingSettings = true }
                }
            }
            .navigationDestination(for: PeopleGroup.self) { group in
                PeopleListView(group: group, profiles: group.profiles(in: archive), note: group.note(in: archive))
                    .navigationTransition(.zoom(sourceID: group, in: transition))
            }
        }
        .sheet(isPresented: $isShowingSettings) { SettingsView(account: archive.account) }
    }

    private var changes: some View {
        Card(title: Text(.overviewChangesPeriod)) {
            VStack(spacing: 0) {
                row(.lost, isLead: true)
                Divider()
                row(.gained)
            }
            .padding(.vertical, -GroupRow.inset)
            if archive.changes.isEmpty {
                Text(.activityEmptyDetail).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var people: some View {
        Card(title: Text(.overviewPeople)) {
            VStack(spacing: 0) {
                row(.notFollowingBack)
                Divider()
                row(.notFollowedBack)
                Divider()
                row(.mutuals)
            }
            .padding(.vertical, -GroupRow.inset)
        }
    }

    private func row(_ group: PeopleGroup, isLead: Bool = false) -> some View {
        NavigationLink(value: group) {
            GroupRow(group: group, profiles: group.profiles(in: archive), isLead: isLead)
        }
        .buttonStyle(PressableStyle())
        .matchedTransitionSource(id: group, in: transition)
    }
}

/// Whose lists these are and how fresh. While reading, what is being read.
private struct AccountTitle: View {
    @Environment(AppModel.self) private var model
    let username: String
    let updatedAt: Date

    var body: some View {
        VStack(spacing: 0) {
            Text(username).font(.headline)
            ZStack {
                if case .running(let progress) = model.reading {
                    ReadingPhrase(progress: progress, isFirstReading: false)
                        .accessibilityLabel(Text(progress?.label ?? .readingStarting))
                        .transition(.blurReplace)
                } else {
                    // As wide as the phrase it replaces, or it is cut while they cross.
                    UpdatedLabel(date: updatedAt).frame(maxWidth: .infinity).transition(.blurReplace)
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .animation(.smooth, value: model.isReading)
        }
        .lineLimit(1)
        .frame(width: 230)
    }
}

private struct GroupRow: View {
    /// Inside the row, so a tap answers all the way to the line.
    static let inset: CGFloat = 12
    @Environment(\.dynamicTypeSize) private var typeSize
    let group: PeopleGroup
    let profiles: [Profile]
    /// The one people open the app to see.
    let isLead: Bool

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(profiles.count, format: .number)
                    .font((isLead ? Font.largeTitle : .title2).bold().monospacedDigit())
                    .contentTransition(.numericText(value: Double(profiles.count)))
                Text(group.label(count: profiles.count)).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            // At the largest sizes the words need the room.
            if !typeSize.isAccessibilitySize {
                FacePile(profiles: profiles, size: isLead ? 54 : 46, change: group.change)
            }
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Self.inset)
        .animation(.smooth, value: profiles)
        .accessibilityElement(children: .combine)
    }
}

/// Nobody should take these people for their own followers.
private struct ExampleCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Card {
            Label(.exampleTitle, systemImage: "theatermasks").font(.headline)
            Text(.exampleDetail).font(.subheadline).foregroundStyle(.secondary)
            Button(.exampleLeave) { Task { await model.useAnotherAccount() } }.buttonStyle(.bordered)
        }
    }
}

private struct FailureCard: View {
    let failure: ReadingFailure

    var body: some View {
        Card {
            Label {
                Text(failure.title)
            } icon: {
                Image(systemName: failure.symbol).foregroundStyle(.secondary)
            }
            .font(.headline)
            Text(failure.detail).font(.subheadline).foregroundStyle(.secondary)
            FailureAction(failure: failure).buttonStyle(.bordered)
        }
    }
}
