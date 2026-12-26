import SwiftUI

struct ProfileRow: View {
    @Environment(\.openURL) private var openURL
    let profile: Profile
    var change: FollowerChange.Kind?

    var body: some View {
        Button {
            if let url = profile.webURL { openURL(url) }
        } label: {
            HStack(spacing: 12) {
                Avatar(url: profile.avatarURL, username: profile.username)
                    .overlay(alignment: .bottomTrailing) { if let change { ChangeBadge(kind: change) } }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(profile.username)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                        if profile.isVerified {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.caption)
                                .foregroundStyle(.blue)
                                .accessibilityLabel(Text(.peopleVerified))
                        }
                    }
                    if let change {
                        Text(change == .gained ? .activityGained : .activityLost).font(.subheadline).foregroundStyle(
                            .secondary
                        )
                    } else if !profile.fullName.isEmpty {
                        Text(profile.fullName).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(.peopleOpenHint))
        .listSectionSeparator(.hidden, edges: .top)
    }
}

struct ChangeBadge: View {
    let kind: FollowerChange.Kind

    var body: some View {
        Image(systemName: kind == .gained ? "plus.circle.fill" : "minus.circle.fill")
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, kind == .gained ? .green : .red)
            .background(Color(.systemBackground), in: .circle.inset(by: -2))
            .offset(x: 3, y: 3)
            .accessibilityHidden(true)
    }
}
