import Foundation

/// What the readings of one day found.
struct ActivityDay: Identifiable, Hashable {
    let date: Date
    /// Newest first, each person once.
    let lost: [Profile]
    let gained: [Profile]

    var id: Date { date }
}

extension ActivityDay {
    /// Newest day first.
    static func days(from changes: [FollowerChange], calendar: Calendar = .current) -> [Self] {
        Dictionary(grouping: changes) { calendar.startOfDay(for: $0.detectedAt) }
            .map { date, changes in
                Self(date: date, lost: people(.lost, in: changes), gained: people(.gained, in: changes))
            }
            .sorted { $0.date > $1.date }
    }

    private static func people(_ kind: FollowerChange.Kind, in changes: [FollowerChange]) -> [Profile] {
        var seen = Set<String>()
        return changes.filter { $0.kind == kind && seen.insert($0.profile.id).inserted }.map(\.profile)
    }

    /// "Today", "Yesterday", or the weekday and date.
    var title: String {
        let formatter = DateFormatter()
        formatter.formattingContext = .beginningOfSentence
        if Calendar.current.isDateInToday(date) || Calendar.current.isDateInYesterday(date) {
            formatter.dateStyle = .medium
            formatter.doesRelativeDateFormatting = true
        } else {
            formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        }
        return formatter.string(from: date)
    }
}
