import Foundation

struct Profile: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let username: String
    let fullName: String
    let avatarURL: URL?
    let isVerified: Bool
    let isPrivate: Bool
}

extension Profile {
    var webURL: URL? {
        URL(string: "https://www.instagram.com/")?.appending(path: username)
    }

    func matches(_ query: String) -> Bool {
        query.isEmpty || username.localizedStandardContains(query) || fullName.localizedStandardContains(query)
    }
}
