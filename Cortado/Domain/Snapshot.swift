import Foundation

/// Both lists of one account as read at one moment.
struct Snapshot: Hashable, Codable, Sendable {
    let takenAt: Date
    let followers: [Profile]
    let following: [Profile]
}

extension Snapshot {
    var notFollowingBack: [Profile] {
        let followerIDs = Set(followers.map(\.id))
        return following.filter { !followerIDs.contains($0.id) }
    }

    var notFollowedBack: [Profile] {
        let followingIDs = Set(following.map(\.id))
        return followers.filter { !followingIDs.contains($0.id) }
    }

    var mutuals: [Profile] {
        let followingIDs = Set(following.map(\.id))
        return followers.filter { followingIDs.contains($0.id) }
    }
}
