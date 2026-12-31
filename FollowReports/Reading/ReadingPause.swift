import Foundation

/// Keeps the app from asking again right after a reading that led nowhere.
/// Stored apart from the lists and says nothing about the account.
struct ReadingPause: Hashable, Codable, Sendable {
    /// A choice, not a figure from Instagram, which does not say how long.
    static let length: TimeInterval = 6 * 60 * 60

    let failure: ReadingFailure
    let end: Date

    /// `nil` when the failure does not call for one: offline or signed out, the
    /// next opening may well work, and an unreadable file asks nothing of Instagram.
    init?(after failure: ReadingFailure, now: Date = .now) {
        switch failure {
        case .reading(.instagram(.rateLimited)), .reading(.instagram(.verificationRequired)),
            .reading(.instagram(.unreadableAnswer)), .reading(.instagram(.unexpectedResponse)),
            .reading(.incomplete), .storage:
            self.failure = failure
            end = now.addingTimeInterval(Self.length)
        case .reading(.instagram(.signedOut)), .reading(.instagram(.unreachable)), .reading(.cancelled),
            .unreadableArchive:
            return nil
        }
    }

    /// Being limited holds the person back too, because insisting may make it worse,
    /// and outlasts a change of account: Instagram does not say whether it limits
    /// the account or the connection. After the other failures only the app waits;
    /// the person may try whenever they like.
    var isForEveryone: Bool { failure == .reading(.instagram(.rateLimited)) }

    func isActive(at now: Date = .now) -> Bool {
        // Further away than a whole pause means the clock was changed.
        end > now && end <= now.addingTimeInterval(Self.length)
    }
}

struct ReadingPauseStore {
    private static let key = "readingPause"
    let defaults: UserDefaults

    func active(now: Date = .now) -> ReadingPause? {
        guard let data = defaults.data(forKey: Self.key),
            let pause = try? JSONDecoder().decode(ReadingPause.self, from: data)  // Unreadable is as good as none.
        else { return nil }
        return pause.isActive(at: now) ? pause : nil
    }

    func save(_ pause: ReadingPause?) {
        defaults.set(pause.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key)  // These types always encode.
    }
}
