import Foundation
import Testing

@testable import FollowReports

@MainActor
struct ExampleTests {
    /// Whoever reviews the app sees all of it here, without an Instagram account.
    @Test func hasSomeoneInEveryList() async throws {
        let model = AppModel.example(pause: .zero)
        await model.resume()

        #expect(model.isExample)
        #expect(model.reading == .idle)
        let archive = try #require(model.archive)
        let lost = archive.profiles(.lost, since: .distantPast)
        #expect(lost.count == 5)
        #expect(Set(lost.map(\.fullName)).count == 5)
        #expect(archive.profiles(.gained, since: .distantPast).count == 10)
        let everyone = Set(archive.latest.followers + archive.latest.following)
        #expect(Set(everyone.map(\.username)).count == everyone.count)
        #expect(!everyone.contains { $0.username.contains(where: \.isNumber) })
        for group in [PeopleGroup.notFollowingBack, .notFollowedBack, .mutuals] {
            #expect(!group.profiles(in: archive).isEmpty)
        }
    }

    /// `RootView` goes back to the real account when the example signs out.
    /// The example reads as it opens, so people leave in the middle of it.
    @Test(.timeLimit(.minutes(5))) func leavingItMidReadingSignsOut() async {
        let model = AppModel.example(pause: .seconds(600))
        let reading = Task { await model.resume() }
        while !model.isReading { await Task.yield() }
        await model.useAnotherAccount()
        await reading.value
        #expect(model.reading == .idle)
        #expect(model.phase == .signedOut)
        #expect(model.archive == nil)
    }
}
