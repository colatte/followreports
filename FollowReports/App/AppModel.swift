import Foundation
import Observation

/// The one place that holds app state. Views read it and call its methods.
@MainActor
@Observable
final class AppModel {
    enum Phase: Equatable {
        case launching
        case signedOut
        case signedIn(accountID: String)
    }

    enum Reading: Equatable {
        case idle
        case running(ReadingProgress?)
        case failed(ReadingFailure)
    }

    private(set) var phase = Phase.launching
    private(set) var reading = Reading.idle
    private(set) var archive: AccountArchive?
    /// Set while Instagram is limiting access: nothing is read before this.
    private(set) var pausedUntil: Date?

    /// Made-up people, shown before signing in.
    let isExample: Bool
    let source: any InstagramSource
    private let store: any ArchiveStore
    private let reader: SnapshotReader
    private let pauses: ReadingPauseStore
    private var readingTask: Task<Void, Never>?

    /// Opening the app twice in a row should not read everything twice.
    private static let staleAfter: TimeInterval = 12 * 60 * 60

    init(
        source: any InstagramSource,
        store: any ArchiveStore,
        reader: SnapshotReader? = nil,
        defaults: UserDefaults = .standard,
        isExample: Bool = false
    ) {
        self.isExample = isExample
        self.source = source
        self.store = store
        self.reader = reader ?? SnapshotReader(source: source)
        pauses = ReadingPauseStore(defaults: defaults)
    }

    var isReading: Bool {
        if case .running = reading { true } else { false }
    }

    /// Runs at launch, on return to the app and after a sign-in.
    func resume() async {
        guard let accountID = await source.signedInAccountID() else {
            // Stays on the saved lists instead of falling back to the welcome
            // screen, which would also close a sign-in left open to fetch a code.
            if case .signedIn = phase {
                reading = .failed(.reading(.instagram(.signedOut)))
            } else {
                phase = .signedOut
            }
            return
        }
        if archive?.account.id != accountID {
            guard await load(accountID: accountID) else { return }
        }
        phase = .signedIn(accountID: accountID)
        guard isStale || reading != .idle else { return }
        if let pause = pauses.active(), !isReading {
            hold(pause)
        } else {
            await refresh()
        }
    }

    /// Joins the reading in progress instead of starting a second one.
    func refresh() async {
        if let readingTask { return await readingTask.value }
        guard case .signedIn(let accountID) = phase else { return }
        // Reading now would save a first reading over a history that is still there.
        if reading == .failed(.unreadableArchive) {
            guard await load(accountID: accountID) else { return }
            guard isStale else {
                reading = .idle
                return
            }
        }
        if let pause = pauses.active(), pause.isForEveryone {
            hold(pause)
            return
        }
        pausedUntil = nil
        // Its own task: a pull-to-refresh that ends must not cancel the reading.
        let task = Task {
            await read(accountID: accountID)
            await source.endReading()
        }
        readingTask = task
        await task.value
        readingTask = nil
    }

    /// Gives up on a file that will not open. It is replaced only once a new
    /// reading is whole, so the person must have agreed to lose it.
    func startOver() async {
        guard reading == .failed(.unreadableArchive) else { return }
        reading = .idle
        await refresh()
    }

    /// Signs out and deletes what was saved, for every account.
    func signOut() async throws {
        await stopReading()
        // Deletes first: if that fails, the person is still signed in and can retry.
        try await store.deleteAll()
        await leaveAccount()
    }

    /// Signs out and leaves the saved lists alone: they may belong to an account
    /// used here before.
    func useAnotherAccount() async {
        await stopReading()
        await leaveAccount()
    }

    /// Instagram can end a session and leave its cookie behind. The sign-in page
    /// takes that cookie for a finished login, so it has to go first.
    func prepareToSignInAgain() async {
        await source.signOut()
    }

    private func stopReading() async {
        readingTask?.cancel()
        await readingTask?.value
    }

    private func leaveAccount() async {
        await source.signOut()
        Avatar.forgetPhotos()
        if pauses.active()?.isForEveryone == false { pauses.save(nil) }
        archive = nil
        reading = .idle
        pausedUntil = nil
        phase = .signedOut
    }

    private func load(accountID: String) async -> Bool {
        do {
            archive = try await store.load(accountID: accountID)
            return true
        } catch {
            archive = nil
            phase = .signedIn(accountID: accountID)
            reading = .failed(.unreadableArchive)
            return false
        }
    }

    private func fail(_ failure: ReadingFailure) {
        if let pause = ReadingPause(after: failure) {
            pauses.save(pause)
            hold(pause)
        } else {
            reading = .failed(failure)
        }
    }

    private func hold(_ pause: ReadingPause) {
        pausedUntil = pause.isForEveryone ? pause.end : nil
        reading = .failed(pause.failure)
    }

    private var isStale: Bool {
        guard let archive else { return true }
        return Date.now.timeIntervalSince(archive.latest.takenAt) > Self.staleAfter
    }

    private func read(accountID: String) async {
        reading = .running(nil)
        do {
            let (account, snapshot) = try await reader.read(accountID: accountID) { progress in
                reading = .running(progress)
            }
            var updated = archive ?? AccountArchive(account: account, firstReading: snapshot)
            if archive != nil { updated.record(snapshot, for: account) }
            do {
                try await store.save(updated)
            } catch {
                fail(.storage)
                return
            }
            archive = updated
            pauses.save(nil)
            reading = .idle
        } catch {
            if error == .cancelled {
                reading = .idle
                return
            }
            fail(.reading(error))
        }
    }
}

enum ReadingFailure: Hashable, Codable, Sendable {
    case reading(ReadingError)
    /// The lists were read but could not be saved.
    case storage
    /// What was saved earlier is there but does not open.
    case unreadableArchive
}
