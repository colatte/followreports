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
        let silent = doubtful.union(leftOutUntilNow(among: found, leftOutNow: leftOutNow))
        changes = found.filter { !silent.contains($0.profile.id) } + changes
        latest = Snapshot(
            takenAt: snapshot.takenAt,
            followers: snapshot.followers + doubts.map(\.profile),
            following: snapshot.following
        )
        self.unconfirmed = doubtful
        self.account = account
    }

    /// People a list left out look new once it shows them. They are taken for
    /// that only when they explain every arrival: in a mix, nothing says who is who.
    private func leftOutUntilNow(among found: [FollowerChange], leftOutNow: Int) -> Set<String> {
        let gone = Set(profiles(.lost, since: .distantPast).map(\.id))
        let gained = found.filter { $0.kind == .gained }.map(\.profile.id)
        let arrivals = gained.filter { !gone.contains($0) }
        let reappeared = account.followerCount - latest.followers.count - max(0, leftOutNow)
        return gained.count <= reappeared ? Set(arrivals) : []
    }

    /// Each person by their last change only: whoever came back is not gone.
    func profiles(_ kind: FollowerChange.Kind, since start: Date) -> [Profile] {
        var seen = Set<String>()
        return changes.prefix { $0.detectedAt >= start }
            .filter { seen.insert($0.profile.id).inserted && $0.kind == kind }
            .map(\.profile)
    }
}
