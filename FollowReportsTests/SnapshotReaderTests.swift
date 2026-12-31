import Foundation
import Testing

@testable import FollowReports

@Suite struct SnapshotReaderTests {
    private func page(_ range: Range<Int>, next: String?) -> ProfilePage {
        ProfilePage(profiles: range.map { .fixture($0) }, nextCursor: next)
    }

    @Test func joinsPagesAndDropsRepeats() async throws {
        let source = FakeInstagramSource(
            followers: [page(0..<3, next: "a"), page(2..<5, next: nil)],
            following: [page(0..<2, next: nil)],
            followerCount: 5
        )
        let (_, snapshot) = try await SnapshotReader(source: source, pause: .zero).read(accountID: "me") { _ in }
        #expect(snapshot.followers.map(\.id) == ["0", "1", "2", "3", "4"])
        #expect(snapshot.following.count == 2)
    }

    @MainActor @Test func countGoesOnFromOneListToTheNext() async throws {
        let source = FakeInstagramSource(
            followers: [page(0..<3, next: "a"), page(3..<5, next: nil)],
            following: [page(0..<2, next: "b"), page(2..<4, next: nil)]
        )
        var counts: [Int] = []
        var last: ReadingProgress?
        _ = try await SnapshotReader(source: source, pause: .zero).read(accountID: "me") {
            counts.append($0.readInAll)
            last = $0
        }
        #expect(counts == [3, 5, 7, 9])
        #expect(last?.total == 9)
        #expect(last?.fraction == 1)
    }

    @Test func refusesATruncatedList() async {
        let source = FakeInstagramSource(followers: [page(0..<50, next: nil)], followerCount: 200)
        await #expect(throws: ReadingError.incomplete(list: .followers, read: 50, expected: 200)) {
            try await SnapshotReader(source: source, pause: .zero).read(accountID: "me") { _ in }
        }
    }

    @Test(.timeLimit(.minutes(1))) func stopsWhenACursorRepeats() async throws {
        let source = FakeInstagramSource(followers: [page(0..<3, next: "a"), page(0..<3, next: "a")], followerCount: 3)
        _ = try await SnapshotReader(source: source, pause: .zero).read(accountID: "me") { _ in }
        #expect(await source.pageRequests == 3)
    }
}
