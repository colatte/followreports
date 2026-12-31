#if DEBUG
    import Foundation

    /// Made-up people behind the real pipeline. Launch with `-demo`, plus `-first` to start from the first reading,
    /// plus `-fail` and a name below to see that failure.
    actor DemoInstagramSource: InstagramSource {
        private static let me = "demo"
        private var isSignedIn = true

        private static let names = [
            "Marina Duarte", "Caio Bastos", "Lívia Prado", "Theo Nogueira", "Bruna Salles", "Igor Mattos",
            "Alice Ferraz", "Davi Rezende", "Nina Barros", "Otto Vilela", "Sofia Lacerda", "Ravi Coutinho",
        ]

        private static func people(_ range: Range<Int>) -> [Profile] {
            range.map { index in
                let name = names[index % names.count]
                let handle = name.lowercased().folding(options: .diacriticInsensitive, locale: nil)
                    .replacingOccurrences(of: " ", with: ".")
                return Profile(
                    id: String(index),
                    username: index < names.count ? handle : "\(handle)\(index)",
                    fullName: name,
                    avatarURL: Bundle.main.url(forResource: handle, withExtension: "jpg"),
                    isVerified: index % 9 == 0
                )
            }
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
        static let lastWeek = Snapshot(
            takenAt: .now.addingTimeInterval(-6 * 24 * 60 * 60),
            followers: people(0..<234) + people(303..<304),
            following: people(100..<280)
        )

        static let yesterday = Snapshot(
            takenAt: .now.addingTimeInterval(-26 * 60 * 60),
            followers: people(0..<236),
            following: people(100..<280)
        )

        func signedInAccountID() async -> String? { isSignedIn ? Self.me : nil }

        func account(id: String) async throws(InstagramError) -> Account {
            switch UserDefaults.standard.string(forKey: "fail") {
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
            if UserDefaults.standard.string(forKey: "fail") == "incomplete" {
                return ProfilePage(profiles: Array(all.prefix(50)), nextCursor: nil)
            }
            let start = cursor.flatMap(Int.init) ?? 0
            let end = min(start + 50, all.count)
            return ProfilePage(profiles: Array(all[start..<end]), nextCursor: end < all.count ? String(end) : nil)
        }
    }

    actor DemoArchiveStore: ArchiveStore {
        private var archive: AccountArchive?

        init(archive: AccountArchive?) { self.archive = archive }

        func load(accountID: String) throws -> AccountArchive? {
            if UserDefaults.standard.string(forKey: "fail") == "unreadable" { throw CocoaError(.fileReadCorruptFile) }
            return archive
        }
        func save(_ archive: AccountArchive) { self.archive = archive }
        func deleteAll() { archive = nil }
    }

    extension AppModel {
        static func demo() -> AppModel {
            let isFirstReading = ProcessInfo.processInfo.arguments.contains("-first")
            var archive = AccountArchive(
                account: DemoInstagramSource.account,
                firstReading: DemoInstagramSource.lastWeek
            )
            archive.record(DemoInstagramSource.yesterday, for: DemoInstagramSource.account)
            // Apart from the real pause, and forgotten at every launch.
            let suite = "demo"
            UserDefaults.standard.removePersistentDomain(forName: suite)
            return AppModel(
                source: DemoInstagramSource(),
                store: DemoArchiveStore(archive: isFirstReading ? nil : archive),
                defaults: UserDefaults(suiteName: suite) ?? .standard
            )
        }
    }
#endif
