import Foundation

/// Everything the app keeps about one account: the latest reading and the
/// changes found along the way.
///
/// Saved as it is: a new property must be optional, or the histories already on
/// phones stop opening.
struct AccountArchive: Hashable, Codable, Sendable {
    private(set) var account: Account
    /// Its followers include whoever is in `missingSince`.
    private(set) var latest: Snapshot
    /// Newest first.
    private(set) var changes: [FollowerChange]
    /// Missing from the latest reading, but perhaps only because Instagram left
    /// them out, each with the reading that first missed them. They count as
    /// followers until they are confirmed gone.
    private var missingSince: [String: Date]?

    /// Two readings in a row can miss the same person for the same passing
    /// reason. A choice, not a figure from Instagram.
    static let confirmedAfter: TimeInterval = 12 * 60 * 60

    init(account: Account, firstReading: Snapshot) {
        self.account = account
        latest = firstReading
        changes = []
    }

    mutating func record(_ snapshot: Snapshot, for account: Account) {
        let waiting = missingSince ?? [:]
        let found = FollowerChange.between(latest, snapshot)
        // Instagram's own count says how many people a list left out. Whoever shows
        // up now may have been one of them, and someone missing may have taken
        // their place without the number growing.
        let leftOutBefore = self.account.followerCount - (latest.followers.count - waiting.count)
        let leftOutNow = account.followerCount - snapshot.followers.count
        let shownNow = found.count { $0.kind == .gained } + snapshot.followers.count { waiting[$0.id] != nil }
        let isDoubtful = leftOutNow > max(0, leftOutBefore - shownNow)

        let doubts = found.filter { change in
            guard change.kind == .lost else { return false }
            guard let since = waiting[change.profile.id] else { return isDoubtful }
            // With no one left out, whoever is missing is gone.
            return leftOutNow > 0 && snapshot.takenAt.timeIntervalSince(since) < Self.confirmedAfter
        }
        let silent = Set(doubts.map(\.profile.id)).union(leftOutUntilNow(among: found, leftOutNow: leftOutNow))
        changes = found.filter { !silent.contains($0.profile.id) } + changes
        latest = Snapshot(
            takenAt: snapshot.takenAt,
            followers: snapshot.followers + doubts.map(\.profile),
            following: snapshot.following
        )
        missingSince = doubts.reduce(into: [:]) { $0[$1.profile.id] = waiting[$1.profile.id] ?? snapshot.takenAt }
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

    /// How many followers Instagram counts but did not list.
    var leftOut: Int { max(0, account.followerCount - latest.followers.count) }

    /// Each person by their last change only: whoever came back is not gone.
    func profiles(_ kind: FollowerChange.Kind, since start: Date) -> [Profile] {
        var seen = Set<String>()
        return changes.prefix { $0.detectedAt >= start }
            .filter { seen.insert($0.profile.id).inserted && $0.kind == kind }
            .map(\.profile)
    }
}
