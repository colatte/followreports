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
}
