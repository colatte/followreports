import Foundation
import Testing

@testable import FollowReports

@Suite struct InstagramEdgeTests {
    @Test(arguments: [
        ("https://www.instagram.com/accounts/login/", true),
        ("https://instagram.com/", true),
        ("https://m.facebook.com/login", true),
        ("http://www.instagram.com/", false),
        ("https://evilinstagram.com/", false),
        ("https://instagram.com.evil.example/", false),
        ("https://instagram.com@evil.example/", false),
        ("instagram://user", false),
    ])
    func signInStaysOnInstagram(address: String, allowed: Bool) throws {
        #expect(InstagramHost.allows(try #require(URL(string: address))) == allowed)
    }

    @Test func readsAPageWithNumericIdsAndCursor() throws {
        let body = """
            {"users":[{"pk":12,"username":"ana","full_name":"Ana","is_verified":true,
            "profile_pic_url":"https://example.com/a.jpg"},{"pk":"34","username":"bia"}],"next_max_id":50}
            """
        let page = try InstagramTranslation.page(from: InstagramResponse(status: 200, body: body))
        #expect(page.profiles.map(\.id) == ["12", "34"])
        #expect(page.profiles.first?.isVerified == true)
        #expect(page.nextCursor == "50")
    }

    @Test func readsAnAccountWithOnlyWhatIsRequired() throws {
        let body = #"{"user":{"pk":"7","username":"ana","follower_count":12,"following_count":3}}"#
        let account = try InstagramTranslation.account(from: InstagramResponse(status: 200, body: body))
        #expect(account.id == "7")
        #expect(account.followerCount == 12)
        #expect(account.followingCount == 3)
        #expect(account.fullName.isEmpty)
    }

    @Test func accountWithoutCountsIsRefused() {
        let body = #"{"user":{"pk":7,"username":"ana"}}"#
        #expect(throws: InstagramError.unreadableAnswer) {
            try InstagramTranslation.account(from: InstagramResponse(status: 200, body: body))
        }
    }

    @Test func landingOnTheLoginPageMeansSignedOut() {
        let response = InstagramResponse(status: 200, body: "<html></html>", landedOnLogin: true)
        #expect(throws: InstagramError.signedOut) { try InstagramTranslation.account(from: response) }
    }

    @Test(arguments: [
        ("https://www.instagram.com/", nil),
        ("https://www.instagram.com/accounts/login/?next=%2F", InstagramError.signedOut),
        ("https://www.instagram.com/challenge/action/", .verificationRequired),
        ("https://www.instagram.com/auth_platform/codeentry/", .verificationRequired),
    ])
    func landingElsewhereSaysWhatIsPending(address: String, expected: InstagramError?) {
        #expect(InstagramTranslation.refusal(landingOn: URL(string: address)) == expected)
    }

    @Test(arguments: [("ana.b_1", true), ("..", false), ("ana/../x", false), ("", false), ("ana?x", false)])
    func profileAddressOnlyTakesAUsername(username: String, accepted: Bool) {
        let expected = accepted ? "https://www.instagram.com/\(username)/" : nil
        #expect(InstagramHost.profile(of: username, on: InstagramHost.home)?.absoluteString == expected)
    }

    @Test func lastPageHasNoCursor() throws {
        let page = try InstagramTranslation.page(from: InstagramResponse(status: 200, body: #"{"users":[]}"#))
        #expect(page.nextCursor == nil)
    }

    @Test(arguments: [
        (429, "", InstagramError.rateLimited),
        (401, #"{"message":"Please wait a few minutes before you try again.","require_login":true}"#, .rateLimited),
        (401, #"{"message":"login_required"}"#, .signedOut),
        (400, #"{"message":"checkpoint_required"}"#, .verificationRequired),
        (200, "<html></html>", .unreadableAnswer),
        (500, "", .unexpectedResponse(status: 500)),
    ])
    func namesEachRefusal(status: Int, body: String, expected: InstagramError) {
        #expect(throws: expected) {
            try InstagramTranslation.page(from: InstagramResponse(status: status, body: body))
        }
    }
}
