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

        archive.record(
            .fixture(followers: 1..<5, at: .distantPast + AccountArchive.confirmedAfter),
            for: .fixture(followers: 5)
        )
        #expect(archive.changes.map(\.kind) == [.lost])
        #expect(archive.latest.followers.count == 4)
    }

    /// The wait counts from the first reading that missed them, however many come in between.
    @Test func readingsCloseTogetherDoNotConfirmALoss() {
        let start = Date(timeIntervalSince1970: 0)
        let wait = AccountArchive.confirmedAfter
        var archive = AccountArchive(
            account: .fixture(followers: 5),
            firstReading: .fixture(followers: 0..<5, at: start)
        )
        for offset in [0, 60, wait / 2, wait - 1] {
            archive.record(.fixture(followers: 1..<5, at: start + offset), for: .fixture(followers: 5))
            #expect(archive.changes.isEmpty)
        }
        archive.record(.fixture(followers: 1..<5, at: start + wait), for: .fixture(followers: 5))
        #expect(archive.changes.map(\.profile.id) == ["0"])
    }

    @Test func lossInDoubtIsReportedOnceInstagramsCountAgrees() {
        var archive = AccountArchive(account: .fixture(followers: 5), firstReading: .fixture(followers: 0..<5))
        archive.record(.fixture(followers: 1..<5), for: .fixture(followers: 5))
        archive.record(.fixture(followers: 1..<5), for: .fixture(followers: 4))
        #expect(archive.changes.map(\.profile.id) == ["0"])
    }

    @Test func onlyNotFollowingBackWarnsAboutFollowersLeftOut() {
        let short = AccountArchive(account: .fixture(followers: 5), firstReading: .fixture(followers: 0..<3))
        #expect(short.leftOut == 2)
        #expect(PeopleGroup.notFollowingBack.note(in: short) != nil)
        #expect(PeopleGroup.mutuals.note(in: short) == nil)
        let whole = AccountArchive(account: .fixture(followers: 3), firstReading: .fixture(followers: 0..<3))
        #expect(PeopleGroup.notFollowingBack.note(in: whole) == nil)
    }

    /// The count stays the same when one person comes back to the list and another drops out of it.
    @Test func missingPersonIsDoubtfulWhenSomeoneElseTookTheirPlace() {
        // Follower 5 was left out of the first list, and then 0 is.
        var neverListed = AccountArchive(account: .fixture(followers: 6), firstReading: .fixture(followers: 0..<5))
        neverListed.record(.fixture(followers: 1..<6), for: .fixture(followers: 6))
        #expect(neverListed.profiles(.lost, since: .distantPast).isEmpty)

        // Follower 0 is waiting to be confirmed and comes back, and then 4 is missing.
        var waiting = AccountArchive(account: .fixture(followers: 5), firstReading: .fixture(followers: 0..<5))
        waiting.record(.fixture(followers: 1..<5), for: .fixture(followers: 5))
        waiting.record(.fixture(followers: 0..<4), for: .fixture(followers: 5))
        #expect(waiting.changes.isEmpty)
        waiting.record(
            .fixture(followers: 0..<4, at: .distantPast + AccountArchive.confirmedAfter),
            for: .fixture(followers: 5)
        )
        #expect(waiting.changes.map(\.profile.id) == ["4"])
    }

    @Test func lossThatInstagramsCountConfirmsIsReportedAtOnce() {
        // One person was already left out of the first list; that alone raises no doubt.
        var archive = AccountArchive(account: .fixture(followers: 6), firstReading: .fixture(followers: 0..<5))
        archive.record(.fixture(followers: 1..<5), for: .fixture(followers: 5))
        #expect(archive.changes.map(\.profile.id) == ["0"])
    }

    @Test func followerWhoWasLeftOutOfTheListIsNotNew() {
        var archive = AccountArchive(account: .fixture(followers: 5), firstReading: .fixture(followers: 0..<3))
        archive.record(.fixture(followers: 0..<5), for: .fixture(followers: 5))
        #expect(archive.changes.isEmpty)
        #expect(archive.latest.followers.count == 5)
    }

    @Test func arrivalIsReportedWhenInstagramsCountFallsBehindTheList() {
        var archive = AccountArchive(account: .fixture(followers: 3), firstReading: .fixture(followers: 0..<3))
        archive.record(.fixture(followers: 0..<4), for: .fixture(followers: 3))
        #expect(archive.changes.map(\.profile.id) == ["3"])
    }

    @Test func arrivalIsNotTakenForSomeoneStillUnconfirmed() {
        var archive = AccountArchive(account: .fixture(followers: 5), firstReading: .fixture(followers: 0..<5))
        archive.record(.fixture(followers: 1..<5), for: .fixture(followers: 5))
        archive.record(.fixture(followers: 1..<6), for: .fixture(followers: 5))
        #expect(archive.profiles(.lost, since: .distantPast).map(\.id) == ["0"])
        #expect(archive.profiles(.gained, since: .distantPast).map(\.id) == ["5"])
    }

    @Test func whoWasReportedGoneAndIsBackStopsBeingGone() {
        var archive = AccountArchive(account: .fixture(followers: 5), firstReading: .fixture(followers: 0..<5))
        for date in [Date.distantPast, .distantPast + AccountArchive.confirmedAfter] {
            archive.record(.fixture(followers: 1..<5, at: date), for: .fixture(followers: 5))
        }
        #expect(archive.profiles(.lost, since: .distantPast).map(\.id) == ["0"])
        archive.record(.fixture(followers: 0..<5), for: .fixture(followers: 5))
        #expect(archive.profiles(.lost, since: .distantPast).isEmpty)
    }

    @Test func activityGroupsByDayNewestFirstAndListsEachPersonOnce() throws {
        let calendar = Calendar(identifier: .gregorian)
        let first = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_000_000_000))
        let second = try #require(calendar.date(byAdding: .day, value: 1, to: first))
        func change(_ kind: FollowerChange.Kind, _ id: Int, at date: Date) -> FollowerChange {
            FollowerChange(id: UUID(), kind: kind, profile: .fixture(id), detectedAt: date)
        }
        let days = ActivityDay.days(
            from: [
                change(.lost, 1, at: second.addingTimeInterval(7_200)),
                change(.gained, 1, at: second.addingTimeInterval(3_600)),
                change(.lost, 1, at: second),
                change(.gained, 2, at: first.addingTimeInterval(86_399)),
            ],
            calendar: calendar
        )
        #expect(days.map(\.date) == [second, first])
        #expect(days.map { $0.lost.map(\.id) } == [["1"], []])
        #expect(days.map { $0.gained.map(\.id) } == [["1"], ["2"]])
    }

    @Test(arguments: [
        (100, 100, true), (97, 100, true), (96, 100, false), (980, 1000, true), (979, 1000, false), (0, 2, false),
        (0, 0, true),
    ])
    func toleratesOnlyASmallGap(read: Int, expected: Int, complete: Bool) {
        #expect(ListCompleteness.isComplete(read: read, expected: expected) == complete)
    }
}
