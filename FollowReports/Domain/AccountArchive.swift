import Foundation

/// Everything the app keeps about one account: the latest reading and the
/// changes found along the way.
struct AccountArchive: Hashable, Codable, Sendable {
    private(set) var account: Account
    /// Its followers include whoever is in `unconfirmed`.
    private(set) var latest: Snapshot
    /// Newest first.
    private(set) var changes: [FollowerChange]
    /// Missing from the latest reading, but perhaps only because Instagram left
    /// them out. They count as followers until a second reading misses them too.
    private var unconfirmed: Set<String>?

    init(account: Account, firstReading: Snapshot) {
        self.account = account
        latest = firstReading
        changes = []
    }

    mutating func record(_ snapshot: Snapshot, for account: Account) {
        let unconfirmed = unconfirmed ?? []
        let found = FollowerChange.between(latest, snapshot)
        // Instagram's own count says how many people a list left out. When that
        // number grows, someone missing may be one of them.
        let leftOutBefore = self.account.followerCount - (latest.followers.count - unconfirmed.count)
        let leftOutNow = account.followerCount - snapshot.followers.count
        let isDoubtful = leftOutNow > max(0, leftOutBefore)

        let doubts = found.filter { $0.kind == .lost && isDoubtful && !unconfirmed.contains($0.profile.id) }
        let doubtful = Set(doubts.map(\.profile.id))
        changes = found.filter { $0.kind == .gained || !doubtful.contains($0.profile.id) } + changes
        latest = Snapshot(
            takenAt: snapshot.takenAt,
            followers: snapshot.followers + doubts.map(\.profile),
            following: snapshot.following
        )
        self.unconfirmed = doubtful
        self.account = account
    }

    var netChangeInLatestReading: Int {
        changes.prefix { $0.detectedAt == latest.takenAt }.reduce(0) { $0 + ($1.kind == .gained ? 1 : -1) }
    }

    /// Each person by their last change only: whoever came back is not gone.
    func profiles(_ kind: FollowerChange.Kind, since start: Date) -> [Profile] {
        var seen = Set<String>()
        return changes.prefix { $0.detectedAt >= start }
            .filter { seen.insert($0.profile.id).inserted && $0.kind == kind }
            .map(\.profile)
    }
}
