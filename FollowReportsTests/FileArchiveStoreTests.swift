import Foundation
import Testing

@testable import FollowReports

@Suite struct FileArchiveStoreTests {
    @Test func savesLoadsStaysOutOfBackupsAndDeletes() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let store = FileArchiveStore(directory: directory)
        #expect(try await store.load(accountID: "me") == nil)

        let archive = AccountArchive(
            account: .fixture(),
            firstReading: .fixture(followers: 0..<3, at: Date(timeIntervalSince1970: 1_000))
        )
        try await store.save(archive)
        #expect(try await store.load(accountID: "me") == archive)
        #expect(try directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)

        try await store.deleteAll()
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    /// Files as earlier versions wrote them. One that stops opening costs people
    /// their history: when the format changes, add the new file here and keep these.
    @Test(arguments: [
        #""unconfirmed":["2"]"#,  // 0.1.0, build 1
        #""missingSince":{"2":3000}"#,
    ])
    func opensWhatEarlierVersionsSaved(doubt: String) async throws {
        let saved = #"""
            {"account":{"followerCount":2,"followingCount":1,"fullName":"Me","id":"me","username":"me"},
            "changes":[{"detectedAt":2000,"id":"1AD95274-9760-4D0E-B155-929B807F15B2","kind":"lost","profile":
            {"avatarURL":"https://example.com/0.jpg","fullName":"User 0","id":"0","isVerified":false,"username":"user0"}}],
            "latest":{"followers":[
            {"avatarURL":"https://example.com/1.jpg","fullName":"User 1","id":"1","isVerified":true,"username":"user1"},
            {"avatarURL":"https://example.com/2.jpg","fullName":"User 2","id":"2","isVerified":false,"username":"user2"}],
            "following":[
            {"avatarURL":"https://example.com/1.jpg","fullName":"User 1","id":"1","isVerified":true,"username":"user1"}],
            "takenAt":3000},\#(doubt)}
            """#
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(saved.utf8).write(to: directory.appending(path: "me.json"))

        let archive = try #require(try await FileArchiveStore(directory: directory).load(accountID: "me"))
        #expect(archive.changes.map(\.profile.id) == ["0"])
        #expect(archive.changes.first?.kind == .lost)
        #expect(archive.latest.followers.map(\.id) == ["1", "2"])
        #expect(archive.latest.takenAt == Date(timeIntervalSinceReferenceDate: 3000))
        try FileManager.default.removeItem(at: directory)
    }
}
