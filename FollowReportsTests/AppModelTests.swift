import Foundation
import Testing

@testable import FollowReports

@MainActor
@Suite struct AppModelTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!

    private func model(_ source: FakeInstagramSource, _ store: FakeArchiveStore) -> AppModel {
        AppModel(
            source: source,
            store: store,
            reader: SnapshotReader(source: source, pause: .zero),
            defaults: defaults
        )
    }

    private func source(_ followers: Range<Int>) -> FakeInstagramSource {
        FakeInstagramSource(followers: [ProfilePage(profiles: followers.map { .fixture($0) }, nextCursor: nil)])
    }

    @Test func startsSignedOutWithoutASession() async {
        let source = FakeInstagramSource(accountID: nil, followers: [])
        let model = model(source, FakeArchiveStore())
        await model.resume()
        #expect(model.phase == .signedOut)
        #expect(await source.pageRequests == 0)
    }

    @Test func firstReadingReportsNoChangesAndTheNextOneDoes() async {
        let source = source(0..<10)
        let store = FakeArchiveStore()
        let model = model(source, store)
        await model.resume()
        #expect(model.archive?.changes.isEmpty == true)

        await source.set(followers: (1..<10).map { .fixture($0) })
        await model.refresh()
        #expect(model.archive?.profiles(.lost, since: .distantPast).map(\.id) == ["0"])
        #expect(await store.archive == model.archive)
    }

    @Test func freshArchiveIsNotReadAgain() async {
        let source = source(0..<3)
        let saved = AccountArchive(account: .fixture(), firstReading: .fixture(followers: 0..<3, at: .now))
        let model = model(source, FakeArchiveStore(archive: saved))
        await model.resume()
        #expect(model.reading == .idle)
        #expect(await source.pageRequests == 0)
    }

    @Test func failedReadingKeepsWhatWasThere() async {
        let source = source(0..<3)
        let model = model(source, FakeArchiveStore())
        await model.resume()
        let before = model.archive

        await source.set(failure: .rateLimited)
        await model.refresh()
        #expect(model.reading == .failed(.reading(.instagram(.rateLimited))))
        #expect(model.archive == before)
    }

    @Test func everyReadingIsEndedWholeOrNot() async {
        let source = source(0..<3)
        let model = model(source, FakeArchiveStore())
        await model.resume()
        #expect(await source.endedReadings == 1)
        await source.set(failure: .unreachable)
        await model.refresh()
        #expect(await source.endedReadings == 2)
    }

    @Test func limitPausesEveryReadingEvenAfterRelaunchAndForAnotherAccount() async {
        let refused = source(0..<3)
        await refused.set(failure: .rateLimited)
        let first = model(refused, FakeArchiveStore())
        await first.resume()
        #expect(first.pausedUntil != nil)
        await first.useAnotherAccount()

        let source = source(0..<3)
        let relaunched = model(source, FakeArchiveStore())
        await relaunched.resume()
        await relaunched.refresh()
        #expect(relaunched.reading == .failed(.reading(.instagram(.rateLimited))))
        #expect(relaunched.pausedUntil != nil)
        #expect(await source.pageRequests == 0)
    }

    @Test(arguments: [InstagramError.verificationRequired, .unexpectedResponse(status: 500)])
    func otherRefusalsHoldTheAppButNotThePerson(error: InstagramError) async {
        let refused = source(0..<3)
        await refused.set(failure: error)
        await model(refused, FakeArchiveStore()).resume()

        let source = source(0..<3)
        let relaunched = model(source, FakeArchiveStore())
        await relaunched.resume()
        #expect(relaunched.reading == .failed(.reading(.instagram(error))))
        #expect(relaunched.pausedUntil == nil)
        #expect(await source.pageRequests == 0)

        await relaunched.refresh()
        #expect(relaunched.reading == .idle)
        #expect(relaunched.archive != nil)
    }

    @Test func anAnswerThatMakesNoSenseIsNotExplainedByItsStatus() {
        func detail(_ status: Int) -> LocalizedStringResource {
            ReadingFailure.reading(.instagram(.unexpectedResponse(status: status))).detail
        }
        #expect(detail(200) == .failureUnreadableAnswerDetail)
        #expect(detail(0) == .failureUnreadableAnswerDetail)
        #expect(detail(500) == .failureUnexpectedDetail(status: 500))
    }

    @Test func offlineIsTriedAgainOnReturn() async {
        let source = source(0..<3)
        await source.set(failure: .unreachable)
        let model = model(source, FakeArchiveStore())
        await model.resume()
        await source.set(failure: nil)
        await model.resume()
        #expect(model.archive != nil)
    }

    @Test func pauseEndsAfterSixHoursOrWhenTheClockGoesBack() throws {
        let now = Date(timeIntervalSince1970: 1_000_000)
        let pause = try #require(ReadingPause(after: .reading(.instagram(.rateLimited)), now: now))
        #expect(pause.isActive(at: now.addingTimeInterval(ReadingPause.length - 1)))
        #expect(!pause.isActive(at: now.addingTimeInterval(ReadingPause.length)))
        #expect(!pause.isActive(at: now.addingTimeInterval(-60)))
    }

    @Test func nextTrySaysTheDayOnlyWhenItIsAnother() throws {
        let calendar = Calendar.current
        let today = try #require(calendar.date(bySettingHour: 12, minute: 0, second: 0, of: .now))
        let locale = Locale(identifier: "pt_BR")
        #expect(ReadingPause.label(for: today.addingTimeInterval(3600), now: today, locale: locale) == "13:00")
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: today))
        #expect(ReadingPause.label(for: tomorrow, now: today, locale: locale).hasPrefix("amanhã"))
    }

    @Test func unsavedReadingIsNotShown() async {
        let store = FakeArchiveStore()
        await store.set(failsToSave: true)
        let model = model(source(0..<3), store)
        await model.resume()
        #expect(model.reading == .failed(.storage))
        #expect(model.archive == nil)
    }

    @Test func tryingAgainNeverReplacesAHistoryThatDidNotOpen() async {
        var saved = AccountArchive(account: .fixture(), firstReading: .fixture(followers: 0..<4))
        saved.record(.fixture(followers: 1..<4), for: .fixture())
        let store = FakeArchiveStore(archive: saved)
        await store.set(failsToLoad: true)
        let source = source(1..<4)
        let model = model(source, store)
        await model.resume()
        await model.refresh()
        #expect(model.reading == .failed(.unreadableArchive))
        #expect(await source.pageRequests == 0)
        #expect(await store.archive == saved)

        await store.set(failsToLoad: false)
        await model.refresh()
        #expect(model.reading == .idle)
        #expect(await store.archive?.changes == saved.changes)
    }

    @Test func startingOverReplacesTheHistoryOnlyAfterAWholeReading() async {
        let saved = AccountArchive(account: .fixture(), firstReading: .fixture(followers: 0..<4))
        let store = FakeArchiveStore(archive: saved)
        await store.set(failsToLoad: true)
        let source = source(1..<4)
        await source.set(failure: .unreachable)
        let model = model(source, store)
        await model.resume()
        await model.startOver()
        #expect(await store.archive == saved)

        await source.set(failure: nil)
        await model.resume()
        await model.startOver()
        #expect(model.reading == .idle)
        #expect(await store.archive?.latest.followers.count == 3)
    }

    @Test func unsavedReadingIsNotRepeatedOnEveryReturn() async {
        let store = FakeArchiveStore()
        await store.set(failsToSave: true)
        let source = source(0..<3)
        let model = model(source, store)
        for _ in 0..<3 { await model.resume() }
        #expect(await source.pageRequests == 2)
        #expect(model.pausedUntil == nil)

        await store.set(failsToSave: false)
        await model.refresh()
        #expect(model.archive != nil)
    }

    @Test func signOutDeletesEverything() async throws {
        let source = source(0..<3)
        let store = FakeArchiveStore()
        let model = model(source, store)
        await model.resume()
        try await model.signOut()
        #expect(model.phase == .signedOut)
        #expect(await store.archive == nil)
        #expect(await source.accountID == nil)
    }

    @Test func anotherAccountLeavesSavedListsAlone() async {
        let source = source(0..<3)
        let saved = AccountArchive(account: .fixture(), firstReading: .fixture(followers: 0..<3))
        let store = FakeArchiveStore(archive: saved)
        await source.set(failure: .rateLimited)
        let model = model(source, store)
        await model.resume()
        await model.useAnotherAccount()
        #expect(model.phase == .signedOut)
        #expect(model.reading == .idle)
        #expect(await source.accountID == nil)
        #expect(await store.archive == saved)
    }

    @Test func endedSessionKeepsTheListsOnScreen() async {
        let source = source(0..<3)
        let model = model(source, FakeArchiveStore())
        await model.resume()
        await model.prepareToSignInAgain()
        #expect(await source.accountID == nil)
        await model.resume()
        #expect(model.phase == .signedIn(accountID: "me"))
        #expect(model.archive != nil)
        #expect(model.reading == .failed(.reading(.instagram(.signedOut))))
    }

    @Test func failedDeletionKeepsThePersonSignedIn() async {
        let source = source(0..<3)
        let store = FakeArchiveStore()
        let model = model(source, store)
        await model.resume()
        await store.set(failsToDelete: true)
        await #expect(throws: (any Error).self) { try await model.signOut() }
        #expect(model.phase == .signedIn(accountID: "me"))
        #expect(await source.accountID == "me")
    }
}
