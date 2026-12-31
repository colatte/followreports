import Foundation

/// Turns Instagram's web responses into Domain types. These endpoints are
/// undocumented, so nothing about their shape may leak past this file.
enum InstagramTranslation {
    static func account(from response: InstagramResponse) throws(InstagramError) -> Account {
        let user = try decode(AccountPayload.self, from: response).user
        return Account(
            id: user.pk.value,
            username: user.username,
            fullName: user.fullName ?? "",
            avatarURL: user.profilePicUrl.flatMap(URL.init(string:)),
            followerCount: user.followerCount,
            followingCount: user.followingCount
        )
    }

    static func page(from response: InstagramResponse) throws(InstagramError) -> ProfilePage {
        let payload = try decode(PagePayload.self, from: response)
        let cursor = payload.nextMaxId?.value
        return ProfilePage(
            profiles: payload.users.map { user in
                Profile(
                    id: user.pk.value,
                    username: user.username,
                    fullName: user.fullName ?? "",
                    avatarURL: user.profilePicUrl.flatMap(URL.init(string:)),
                    isVerified: user.isVerified ?? false
                )
            },
            nextCursor: cursor?.isEmpty == true ? nil : cursor
        )
    }

    /// Asked for its home page, Instagram sends the person elsewhere when something is pending.
    static func refusal(landingOn url: URL?) -> InstagramError? {
        let path = url?.path() ?? ""
        if path.hasPrefix("/accounts/login") { return .signedOut }
        if path.hasPrefix("/challenge") || path.hasPrefix("/auth_platform") { return .verificationRequired }
        return nil
    }

    private static func decode<Payload: Decodable>(
        _ type: Payload.Type,
        from response: InstagramResponse
    ) throws(InstagramError) -> Payload {
        if response.landedOnLogin { throw .signedOut }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let data = Data(response.body.utf8)
        if response.status == 200, let payload = try? decoder.decode(type, from: data) {
            return payload
        }
        throw error(status: response.status, failure: try? decoder.decode(FailurePayload.self, from: data))
    }

    private static func error(status: Int, failure: FailurePayload?) -> InstagramError {
        let message = failure?.message?.lowercased() ?? ""
        // Checked before the status: a throttled session also answers 401.
        if status == 429 || message.contains("wait a few minutes") { return .rateLimited }
        if ["checkpoint_required", "challenge_required", "feedback_required"].contains(message) {
            return .verificationRequired
        }
        if status == 401 || message == "login_required" || failure?.requireLogin == true { return .signedOut }
        return status == 200 ? .unreadableAnswer : .unexpectedResponse(status: status)
    }
}

struct InstagramResponse: Hashable, Sendable {
    let status: Int
    let body: String
    /// Without a session some requests end on the login page, with status 200.
    var landedOnLogin = false
}

private struct AccountPayload: Decodable {
    struct User: Decodable {
        let pk: LooseString
        let username: String
        let fullName: String?
        let profilePicUrl: String?
        let followerCount: Int
        let followingCount: Int
    }

    let user: User
}

private struct PagePayload: Decodable {
    struct User: Decodable {
        let pk: LooseString
        let username: String
        let fullName: String?
        let profilePicUrl: String?
        let isVerified: Bool?
    }

    let users: [User]
    let nextMaxId: LooseString?
}

private struct FailurePayload: Decodable {
    let message: String?
    let requireLogin: Bool?
}

/// Ids and cursors arrive as a string or as a number.
private struct LooseString: Decodable {
    let value: String

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let number = try? container.decode(Int64.self) {
            value = String(number)
        } else {
            value = try container.decode(String.self)
        }
    }
}
