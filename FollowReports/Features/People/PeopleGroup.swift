import SwiftUI

enum PeopleGroup: Hashable {
    case lost
    case gained
    case notFollowingBack
    case notFollowedBack
    case mutuals

    var title: LocalizedStringResource {
        switch self {
        case .lost: .groupLost
        case .gained: .groupGained
        case .notFollowingBack: .groupNotFollowingBack
        case .notFollowedBack: .groupNotFollowedBack
        case .mutuals: .groupMutuals
        }
    }

    /// Under a count: "1" cannot be followed by a plural.
    func label(count: Int) -> LocalizedStringResource {
        switch self {
        case .lost where count == 1: .groupLostOne
        case .gained where count == 1: .groupGainedOne
        case .notFollowingBack where count == 1: .groupNotFollowingBackOne
        default: title
        }
    }

    /// Why the list is empty, which is often good news.
    var emptyDetail: LocalizedStringResource {
        switch self {
        case .lost: .peopleEmptyLost
        case .gained: .peopleEmptyGained
        case .notFollowingBack: .peopleEmptyNotFollowingBack
        case .notFollowedBack: .peopleEmptyNotFollowedBack
        case .mutuals: .peopleEmptyMutuals
        }
    }

    /// A follower the list left out looks like someone who does not follow back.
    func note(in archive: AccountArchive) -> LocalizedStringResource? {
        guard self == .notFollowingBack, archive.leftOut > 0 else { return nil }
        return .peopleLeftOut(count: archive.leftOut)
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

    var change: FollowerChange.Kind? {
        switch self {
        case .lost: .lost
        case .gained: .gained
        case .notFollowingBack, .notFollowedBack, .mutuals: nil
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
