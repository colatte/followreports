import SwiftUI

/// Sits on the tab bar's glass while a reading is under way, except in the
/// Overview, which has its own ring. A failure shows there too, where there is
/// room to say what to do.
struct ReadingAccessory: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 12) {
            if case .running(let progress) = model.reading {
                ProgressRing(fraction: progress?.fraction ?? 0, lineWidth: 3)
                    .frame(width: 22, height: 22)
                    .accessibilityHidden(true)
                ReadingPhrase(progress: progress, isFirstReading: false, alignment: .leading)
                    .accessibilityLabel(Text(progress?.label ?? .readingStarting))
            }
        }
        .font(.subheadline.weight(.medium))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 16)
        .animation(.smooth, value: model.reading)
    }
}

/// "Updated 5 minutes ago", kept true while the screen stays open.
struct UpdatedLabel: View {
    let date: Date

    var body: some View {
        TimelineView(.everyMinute) { context in
            Text(label(at: context.date))
        }
    }

    private func label(at now: Date) -> LocalizedStringResource {
        let elapsed = now.timeIntervalSince(date)
        guard elapsed >= 60 else { return .readingUpdatedNow }
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        return .readingUpdated(when: formatter.localizedString(fromTimeInterval: -elapsed))
    }
}
