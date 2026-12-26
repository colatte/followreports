import Foundation

struct FollowerChange: Identifiable, Hashable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case gained
        case lost
    }

    let id: UUID
    let kind: Kind
    let profile: Profile
    /// When a reading noticed it. Instagram never says when it happened.
    let detectedAt: Date
}

extension FollowerChange {
    /// Compared by account id: a renamed profile is the same follower.
    static func between(_ old: Snapshot, _ new: Snapshot) -> [Self] {
        let oldIDs = Set(old.followers.map(\.id))
        let newIDs = Set(new.followers.map(\.id))
        let lost = old.followers.filter { !newIDs.contains($0.id) }
        let gained = new.followers.filter { !oldIDs.contains($0.id) }
        return lost.map { Self(id: UUID(), kind: .lost, profile: $0, detectedAt: new.takenAt) }
            + gained.map { Self(id: UUID(), kind: .gained, profile: $0, detectedAt: new.takenAt) }
    }
}
