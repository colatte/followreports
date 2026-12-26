import Foundation

struct Account: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let username: String
    let fullName: String
    let avatarURL: URL?
    let followerCount: Int
    let followingCount: Int
}
