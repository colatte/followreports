import SwiftUI

enum PeopleGroup: Hashable, Identifiable {
    case lost
    case gained
    case notFollowingBack
    case notFollowedBack
    case mutuals

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .lost: .groupLost
        case .gained: .groupGained
        case .notFollowingBack: .groupNotFollowingBack
        case .notFollowedBack: .groupNotFollowedBack
        case .mutuals: .groupMutuals
        }
    }

    var symbol: String {
        switch self {
        case .lost: "person.fill.xmark"
        case .gained: "person.fill.badge.plus"
        case .notFollowingBack: "person.fill.questionmark"
        case .notFollowedBack: "heart.fill"
        case .mutuals: "person.2.fill"
        }
    }

    var color: Color {
        switch self {
        case .lost: .red
        case .gained: .green
        case .notFollowingBack: .orange
        case .notFollowedBack: .indigo
        case .mutuals: .teal
        }
    }

    /// Older changes stay in Activity.
    private static let recent: TimeInterval = 30 * 24 * 60 * 60

    func profiles(in archive: AccountArchive) -> [Profile] {
        switch self {
        case .lost: archive.profiles(.lost, since: .now.addingTimeInterval(-Self.recent))
        case .gained: archive.profiles(.gained, since: .now.addingTimeInterval(-Self.recent))
        case .notFollowingBack: archive.latest.notFollowingBack
        case .notFollowedBack: archive.latest.notFollowedBack
        case .mutuals: archive.latest.mutuals
        }
    }
}
