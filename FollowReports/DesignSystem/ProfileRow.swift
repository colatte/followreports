import SwiftUI

/// Opens the person's profile on Instagram.
struct ProfileLink<Label: View>: View {
    @Environment(\.openURL) private var openURL
    let profile: Profile
    @ViewBuilder let label: Label

    var body: some View {
        Button {
            if let url = profile.webURL { openURL(url) }
        } label: {
            label
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(.peopleOpenHint))
    }
}

struct ProfileRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let profile: Profile
    var change: FollowerChange.Kind?
    /// Off where a heading above already says what happened.
    var describesChange = true
    var surface = Color(.systemBackground)

    var body: some View {
        ProfileLink(profile: profile) {
            HStack(spacing: 16) {
                Avatar(url: profile.avatarURL, username: profile.username, size: 60)
                    .overlay(alignment: .bottomTrailing) {
                        if let change { ChangeBadge(kind: change, surface: surface) }
                    }
                    // Past this the photo would push the name off the row.
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(profile.username).font(.headline)
                        if profile.isVerified {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.caption)
                                .foregroundStyle(.blue)
                                .accessibilityLabel(Text(.peopleVerified))
                        }
                    }
                    if let change, describesChange {
                        detail(Text(change == .gained ? .activityGained : .activityLost))
                    } else if !profile.fullName.isEmpty {
                        detail(Text(profile.fullName))
                    }
                }
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 10)
        }
    }

    private func detail(_ text: Text) -> some View {
        text.font(.subheadline).foregroundStyle(.secondary)
    }
}

/// The only color in a row: who left, who arrived.
struct ChangeBadge: View {
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 20
    let kind: FollowerChange.Kind
    let surface: Color

    var body: some View {
        Image(systemName: kind == .gained ? "plus" : "minus")
            .font(.system(size: size * 0.55, weight: .heavy))
            // Black on the lighter dark-mode colors.
            .foregroundStyle(Color(.systemBackground))
            .frame(width: size, height: size)
            .background(Color(kind == .gained ? .gain : .loss), in: .circle)
            .padding(3)
            .background(surface, in: .circle)
            .offset(x: 5, y: 5)
            .accessibilityHidden(true)
    }
}

/// A few faces, overlapping, the newest in front.
struct FacePile: View {
    let profiles: [Profile]
    let size: CGFloat
    var change: FollowerChange.Kind?

    private static let surface = Color(.secondarySystemGroupedBackground)

    var body: some View {
        let shown = Array(profiles.prefix(3).reversed())
        HStack(spacing: -15) {
            ForEach(shown) { profile in
                Avatar(url: profile.avatarURL, username: profile.username, size: size)
                    .padding(3)
                    .background(Self.surface, in: .circle)
                    .overlay(alignment: .bottomTrailing) {
                        if let change, profile.id == shown.last?.id {
                            ChangeBadge(kind: change, surface: Self.surface).offset(x: -3, y: -3)
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.trailing, -3)
    }
}
