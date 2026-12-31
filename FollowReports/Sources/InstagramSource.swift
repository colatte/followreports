import Foundation

enum ProfileList: String, Hashable, Codable, Sendable {
    case followers
    case following
}

struct ProfilePage: Hashable, Sendable {
    let profiles: [Profile]
    let nextCursor: String?
}

/// Read-only by design: nothing here can follow, unfollow or post.
protocol InstagramSource: Sendable {
    /// `nil` when nobody is signed in.
    func signedInAccountID() async -> String?
    func account(id: String) async throws(InstagramError) -> Account
    func page(of list: ProfileList, accountID: String, after cursor: String?) async throws(InstagramError)
        -> ProfilePage
    /// Called after every reading, whole or not.
    func endReading() async
    func signOut() async
}

enum InstagramError: Error, Hashable, Codable, Sendable {
    case signedOut
    case verificationRequired
    case rateLimited
    case unreachable
    /// The answer came through but made no sense.
    case unreadableAnswer
    case unexpectedResponse(status: Int)
}
