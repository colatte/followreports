import Foundation

protocol ArchiveStore: Sendable {
    func load(accountID: String) async throws -> AccountArchive?
    func save(_ archive: AccountArchive) async throws
    func deleteAll() async throws
}
