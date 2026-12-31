import Foundation

struct ReadingProgress: Hashable, Sendable {
    let account: Account
    let list: ProfileList
    let read: Int
    let expected: Int

    /// A few of the people who just came in.
    let faces: [Profile]

    /// Both lists count as one job: a count that started again at the second
    /// one looked like the reading had.
    var total: Int { account.followerCount + account.followingCount }
    var readInAll: Int { min(total, (list == .followers ? 0 : account.followerCount) + read) }
    var fraction: Double { Double(readInAll) / Double(max(1, total)) }
}

enum ReadingError: Error, Hashable, Codable, Sendable {
    case instagram(InstagramError)
    case incomplete(list: ProfileList, read: Int, expected: Int)
    case cancelled
}

/// Walks both lists page by page, slowly, and hands back a snapshot only when
/// both are whole.
struct SnapshotReader: Sendable {
    let source: any InstagramSource
    var clock: any Clock<Duration> = ContinuousClock()
    var pause: Duration = .seconds(1)

    func read(
        accountID: String,
        now: Date = .now,
        onProgress: @MainActor (ReadingProgress) -> Void
    ) async throws(ReadingError) -> (Account, Snapshot) {
        let account = try await attempt { () async throws(InstagramError) in
            try await source.account(id: accountID)
        }
        let followers = try await readAll(.followers, of: account, onProgress: onProgress)
        let following = try await readAll(.following, of: account, onProgress: onProgress)
        return (account, Snapshot(takenAt: now, followers: followers, following: following))
    }

    private func readAll(
        _ list: ProfileList,
        of account: Account,
        onProgress: @MainActor (ReadingProgress) -> Void
    ) async throws(ReadingError) -> [Profile] {
        let expected = list == .followers ? account.followerCount : account.followingCount
        var profiles: [Profile] = []
        var knownIDs = Set<String>()
        var usedCursors = Set<String>()
        var cursor: String?

        repeat {
            let position = cursor
            let page = try await attempt { () async throws(InstagramError) in
                try await source.page(of: list, accountID: account.id, after: position)
            }
            profiles += page.profiles.filter { knownIDs.insert($0.id).inserted }
            await onProgress(
                ReadingProgress(
                    account: account,
                    list: list,
                    read: profiles.count,
                    expected: expected,
                    faces: Array(page.profiles.prefix(8))
                )
            )
            cursor = page.nextCursor
            if let next = cursor {
                // A cursor seen before would loop forever.
                guard usedCursors.insert(next).inserted else { break }
            }
            try await rest()
        } while cursor != nil

        guard ListCompleteness.isComplete(read: profiles.count, expected: expected) else {
            throw .incomplete(list: list, read: profiles.count, expected: expected)
        }
        return profiles
    }

    private func attempt<Value: Sendable>(
        _ operation: () async throws(InstagramError) -> Value
    ) async throws(ReadingError) -> Value {
        do {
            return try await operation()
        } catch {
            throw .instagram(error)
        }
    }

    private func rest() async throws(ReadingError) {
        do {
            try await clock.sleep(for: pause)
        } catch {
            throw .cancelled
        }
    }
}
