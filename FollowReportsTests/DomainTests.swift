import Foundation
import Testing

@testable import FollowReports

@Suite struct DomainTests {
    @Test func splitsPeopleByWhoFollowsWhom() {
        let snapshot = Snapshot.fixture(followers: 0..<4, following: 2..<6)
        #expect(snapshot.notFollowingBack.map(\.id) == ["4", "5"])
        #expect(snapshot.notFollowedBack.map(\.id) == ["0", "1"])
        #expect(snapshot.mutuals.map(\.id) == ["2", "3"])
    }

    @Test func findsWhoLeftAndWhoArrived() {
        let changes = FollowerChange.between(.fixture(followers: 0..<3), .fixture(followers: 1..<4))
        #expect(changes.filter { $0.kind == .lost }.map(\.profile.id) == ["0"])
        #expect(changes.filter { $0.kind == .gained }.map(\.profile.id) == ["3"])
    }

    @Test func renamedFollowerIsNotAChange() {
        let old = Snapshot(takenAt: .distantPast, followers: [.fixture(1, username: "before")], following: [])
        let new = Snapshot(takenAt: .now, followers: [.fixture(1, username: "after")], following: [])
        #expect(FollowerChange.between(old, new).isEmpty)
    }

    @Test func archiveKeepsNewestChangesFirstAndListsEachPersonOnce() {
        var archive = AccountArchive(account: .fixture(), firstReading: .fixture(followers: 0..<2))
        #expect(archive.changes.isEmpty)
        archive.record(.fixture(followers: 1..<2), for: .fixture())
        archive.record(.fixture(followers: 0..<2), for: .fixture())
        archive.record(.fixture(followers: 1..<2), for: .fixture())
        #expect(archive.changes.map(\.kind) == [.lost, .gained, .lost])
        #expect(archive.profiles(.lost, since: .distantPast).map(\.id) == ["0"])
    }

    @Test func whoeverCameBackIsNotGoneAndOldChangesDropOut() {
        let days = (0..<3).map { Date(timeIntervalSince1970: Double($0) * 86_400) }
        var archive = AccountArchive(account: .fixture(), firstReading: .fixture(followers: 0..<2, at: days[0]))
        archive.record(.fixture(followers: 1..<2, at: days[1]), for: .fixture())
        #expect(archive.profiles(.lost, since: days[0]).map(\.id) == ["0"])
        #expect(archive.profiles(.lost, since: days[2]).isEmpty)
        archive.record(.fixture(followers: 0..<2, at: days[2]), for: .fixture())
        #expect(archive.profiles(.lost, since: days[0]).isEmpty)
        #expect(archive.profiles(.gained, since: days[0]).map(\.id) == ["0"])
    }

    @Test func missingPersonIsNotReportedWhileInstagramStillCountsThem() {
        var archive = AccountArchive(account: .fixture(followers: 5), firstReading: .fixture(followers: 0..<5))
        archive.record(.fixture(followers: 1..<5), for: .fixture(followers: 5))
        #expect(archive.changes.isEmpty)
        #expect(archive.latest.followers.count == 5)

        var returned = archive
        returned.record(.fixture(followers: 0..<5), for: .fixture(followers: 5))
        #expect(returned.changes.isEmpty)

        archive.record(.fixture(followers: 1..<5), for: .fixture(followers: 5))
        #expect(archive.changes.map(\.kind) == [.lost])
        #expect(archive.latest.followers.count == 4)
    }

    @Test func lossThatInstagramsCountConfirmsIsReportedAtOnce() {
        // One person was already left out of the first list; that alone raises no doubt.
        var archive = AccountArchive(account: .fixture(followers: 6), firstReading: .fixture(followers: 0..<5))
        archive.record(.fixture(followers: 1..<5), for: .fixture(followers: 5))
        #expect(archive.changes.map(\.profile.id) == ["0"])
    }

    @Test func netChangeCountsOnlyTheLatestReading() {
        let days = (0..<3).map { Date(timeIntervalSince1970: Double($0) * 86_400) }
        var archive = AccountArchive(account: .fixture(), firstReading: .fixture(followers: 0..<5, at: days[0]))
        archive.record(.fixture(followers: 0..<2, at: days[1]), for: .fixture())
        #expect(archive.netChangeInLatestReading == -3)
        archive.record(.fixture(followers: 1..<4, at: days[2]), for: .fixture())
        #expect(archive.netChangeInLatestReading == 1)
        archive.record(.fixture(followers: 1..<4, at: days[2].addingTimeInterval(60)), for: .fixture())
        #expect(archive.netChangeInLatestReading == 0)
    }

    @Test(arguments: [
        (100, 100, true), (97, 100, true), (96, 100, false), (980, 1000, true), (979, 1000, false), (0, 2, false),
        (0, 0, true),
    ])
    func toleratesOnlyASmallGap(read: Int, expected: Int, complete: Bool) {
        #expect(ListCompleteness.isComplete(read: read, expected: expected) == complete)
    }
}
