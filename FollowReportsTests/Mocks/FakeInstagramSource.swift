import Foundation

@testable import FollowReports

/// Serves scripted pages; an empty script answers with one empty page.
actor FakeInstagramSource: InstagramSource {
    var accountID: String?
    var account: Account
    var pages: [ProfileList: [ProfilePage]]
    var failure: InstagramError?
    private(set) var pageRequests = 0
    private(set) var endedReadings = 0

    init(
        accountID: String? = "me",
        followers: [ProfilePage],
        following: [ProfilePage] = [],
        followerCount: Int? = nil
    ) {
        self.accountID = accountID
        pages = [.followers: followers, .following: following]
        account = .fixture(
            followers: followerCount ?? followers.reduce(0) { $0 + $1.profiles.count },
            following: following.reduce(0) { $0 + $1.profiles.count }
        )
    }

    func set(followers: [Profile]) {
        pages[.followers] = [ProfilePage(profiles: followers, nextCursor: nil)]
        account = .fixture(followers: followers.count, following: account.followingCount)
    }

    func set(failure: InstagramError?) { self.failure = failure }

    func signedInAccountID() -> String? { accountID }
    func endReading() { endedReadings += 1 }
    func signOut() { accountID = nil }

    func account(id: String) throws(InstagramError) -> Account {
        if let failure { throw failure }
        return account
    }

    func page(of list: ProfileList, accountID: String, after cursor: String?) throws(InstagramError) -> ProfilePage {
        pageRequests += 1
        let script = pages[list] ?? []
        guard !script.isEmpty else { return ProfilePage(profiles: [], nextCursor: nil) }
        let index = cursor.flatMap { cursor in script.firstIndex { $0.nextCursor == cursor } }.map { $0 + 1 } ?? 0
        return script[min(index, script.count - 1)]
    }
}

actor FakeArchiveStore: ArchiveStore {
    struct Failure: Error {}

    var archive: AccountArchive?
    var failsToLoad = false
    var failsToSave = false
    var failsToDelete = false

    init(archive: AccountArchive? = nil) { self.archive = archive }

    func set(failsToLoad: Bool) { self.failsToLoad = failsToLoad }
    func set(failsToSave: Bool) { self.failsToSave = failsToSave }
    func set(failsToDelete: Bool) { self.failsToDelete = failsToDelete }

    func load(accountID: String) throws -> AccountArchive? {
        if failsToLoad { throw Failure() }
        return archive
    }

    func save(_ archive: AccountArchive) throws {
        if failsToSave { throw Failure() }
        self.archive = archive
    }

    func deleteAll() throws {
        if failsToDelete { throw Failure() }
        archive = nil
    }
}

extension Profile {
    static func fixture(_ id: Int, username: String? = nil) -> Profile {
        Profile(
            id: String(id),
            username: username ?? "user\(id)",
            fullName: "User \(id)",
            avatarURL: nil,
            isVerified: false
        )
    }
}

extension Account {
    static func fixture(followers: Int = 0, following: Int = 0) -> Account {
        Account(
            id: "me",
            username: "me",
            fullName: "",
            avatarURL: nil,
            followerCount: followers,
            followingCount: following
        )
    }
}

extension Snapshot {
    static func fixture(followers: Range<Int>, following: Range<Int> = 0..<0, at date: Date = .distantPast) -> Snapshot
    {
        Snapshot(takenAt: date, followers: followers.map { .fixture($0) }, following: following.map { .fixture($0) })
    }
}
