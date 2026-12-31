import Foundation

/// Made-up people behind the real pipeline, for whoever looks before signing in.
actor DemoInstagramSource: InstagramSource {
    private static let me = "demo"
    private var isSignedIn = true
    /// One of the names below, to see that failure.
    private let failure: String?

    init(failure: String? = nil) { self.failure = failure }

    private static let firstNames = [
        "Marina", "Caio", "Lívia", "Theo", "Bruna", "Igor", "Alice", "Davi", "Nina", "Otto", "Sofia", "Ravi",
    ]
    /// Enough for nobody to share a full name. The first twelve go with the portraits.
    private static let lastNames = [
        "Duarte", "Bastos", "Prado", "Nogueira", "Salles", "Mattos", "Ferraz", "Rezende", "Barros", "Vilela",
        "Lacerda", "Coutinho", "Moraes", "Teixeira", "Campos", "Freitas", "Andrade", "Siqueira", "Pacheco",
        "Queiroz", "Rocha", "Tavares", "Monteiro", "Falcão", "Azevedo", "Brandão",
    ]

    private static func people(_ range: Range<Int>) -> [Profile] {
        range.map { index in
            let first = index % firstNames.count
            let name = "\(firstNames[first]) \(lastNames[(first + index / firstNames.count) % lastNames.count])"
            return Profile(
                id: String(index),
                username: handle(name),
                fullName: name,
                avatarURL: Bundle.main.url(
                    forResource: handle("\(firstNames[first]) \(lastNames[first])"),
                    withExtension: "jpg"
                ),
                isVerified: index % 9 == 0
            )
        }
    }

    private static func handle(_ name: String) -> String {
        name.lowercased().folding(options: .diacriticInsensitive, locale: nil).replacingOccurrences(of: " ", with: ".")
    }

    static let account = Account(
        id: me,
        username: "cafe.aurora",
        fullName: "Café Aurora",
        avatarURL: Bundle.main.url(forResource: "cafe.aurora", withExtension: "jpg"),
        followerCount: 240,
        followingCount: 180
    )

    /// One person here is gone by yesterday, and two more have arrived.
    static var lastWeek: Snapshot {
        Snapshot(
            takenAt: .now.addingTimeInterval(-6 * 24 * 60 * 60),
            followers: people(0..<234) + people(304..<305),
            following: people(100..<280)
        )
    }

    static var yesterday: Snapshot {
        Snapshot(
            takenAt: .now.addingTimeInterval(-26 * 60 * 60),
            followers: people(0..<236),
            following: people(100..<280)
        )
    }

    func signedInAccountID() async -> String? { isSignedIn ? Self.me : nil }

    func account(id: String) async throws(InstagramError) -> Account {
        switch failure {
        case "signedOut": throw .signedOut
        case "verification": throw .verificationRequired
        case "rateLimited": throw .rateLimited
        case "offline": throw .unreachable
        case "unexpected": throw .unexpectedResponse(status: 500)
        default: return Self.account
        }
    }

    func endReading() async {}
    func signOut() async { isSignedIn = false }

    func page(
        of list: ProfileList,
        accountID: String,
        after cursor: String?
    ) async throws(InstagramError) -> ProfilePage {
        let all = list == .followers ? Self.people(4..<244) : Self.people(100..<280)
        if failure == "incomplete" {
            return ProfilePage(profiles: Array(all.prefix(50)), nextCursor: nil)
        }
        let start = cursor.flatMap(Int.init) ?? 0
        let end = min(start + 50, all.count)
        return ProfilePage(profiles: Array(all[start..<end]), nextCursor: end < all.count ? String(end) : nil)
    }
}

actor DemoArchiveStore: ArchiveStore {
    private var archive: AccountArchive?
    private let isUnreadable: Bool

    init(archive: AccountArchive?, isUnreadable: Bool = false) {
        self.archive = archive
        self.isUnreadable = isUnreadable
    }

    func load(accountID: String) throws -> AccountArchive? {
        if isUnreadable { throw CocoaError(.fileReadCorruptFile) }
        return archive
    }
    func save(_ archive: AccountArchive) { self.archive = archive }
    func deleteAll() { archive = nil }
}

extension AppModel {
    /// What the welcome screen offers. Its source, store and pause are its own, so it
    /// never touches a session or a list that is really on the phone.
    static func example(pause: Duration = .milliseconds(200)) -> AppModel {
        let source = DemoInstagramSource()
        return AppModel(
            source: source,
            store: DemoArchiveStore(archive: demoArchive),
            reader: SnapshotReader(source: source, pause: pause),
            defaults: demoDefaults(),
            isExample: true
        )
    }

    private static var demoArchive: AccountArchive {
        var archive = AccountArchive(account: DemoInstagramSource.account, firstReading: DemoInstagramSource.lastWeek)
        archive.record(DemoInstagramSource.yesterday, for: DemoInstagramSource.account)
        return archive
    }

    /// Apart from the real pause, and forgotten every time.
    private static func demoDefaults() -> UserDefaults {
        let suite = "demo"
        UserDefaults.standard.removePersistentDomain(forName: suite)
        return UserDefaults(suiteName: suite) ?? .standard
    }

    #if DEBUG
        /// Launch with `-demo`, plus `-first` to start from the first reading, plus `-fail` and the name of a failure.
        static func demo() -> AppModel {
            let failure = UserDefaults.standard.string(forKey: "fail")
            let isFirstReading = ProcessInfo.processInfo.arguments.contains("-first")
            return AppModel(
                source: DemoInstagramSource(failure: failure),
                store: DemoArchiveStore(
                    archive: isFirstReading ? nil : demoArchive,
                    isUnreadable: failure == "unreadable"
                ),
                defaults: demoDefaults()
            )
        }
    #endif
}
