import Foundation

/// Instagram can end a list early without an error. Diffing a truncated list
/// would report people as gone who never left, so a short list is refused.
enum ListCompleteness {
    /// Counts include deactivated accounts that the lists leave out, so an
    /// exact match is not required. The 2% is a guess, not a measurement:
    /// revisit it against real accounts.
    static func isComplete(read: Int, expected: Int) -> Bool {
        if read == 0, expected > 0 { return false }
        let tolerance = max(3, expected / 50)
        return read >= expected - tolerance
    }
}
