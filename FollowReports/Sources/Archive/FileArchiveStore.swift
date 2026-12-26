import Foundation

/// One JSON file per account, encrypted while the phone is locked and left
/// out of backups: the app promises that this data stays on the device.
actor FileArchiveStore: ArchiveStore {
    private let directory: URL

    init(directory: URL = .applicationSupportDirectory.appending(path: "Archives")) {
        self.directory = directory
    }

    func load(accountID: String) throws -> AccountArchive? {
        let file = file(for: accountID)
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try JSONDecoder().decode(AccountArchive.self, from: Data(contentsOf: file))
    }

    func save(_ archive: AccountArchive) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var folder = directory
        try folder.setResourceValues(values)
        let data = try JSONEncoder().encode(archive)
        try data.write(to: file(for: archive.account.id), options: [.atomic, .completeFileProtection])
    }

    func deleteAll() throws {
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try FileManager.default.removeItem(at: directory)
    }

    private func file(for accountID: String) -> URL {
        directory.appending(path: "\(accountID).json")
    }
}
