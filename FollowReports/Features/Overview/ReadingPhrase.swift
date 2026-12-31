import SwiftUI

/// What the app is doing, said the way a person would. The phrases change on
/// their own but always belong to the list being read.
struct ReadingPhrase: View {
    @State private var index = 0
    let progress: ReadingProgress?
    /// The first time there is nothing to compare, so no one is "new" or "gone".
    let isFirstReading: Bool
    var alignment = Alignment.center

    private enum Stage: Hashable {
        case connecting
        case followers
        case following
        case finishing
    }

    var body: some View {
        let phrases = phrases
        ZStack(alignment: alignment) {
            Text(phrases[index % phrases.count])
                .id("\(stage) \(index)")
                .transition(.blurReplace)
        }
        // A fixed width, or the outgoing phrase slides as the space shrinks.
        .frame(maxWidth: .infinity, alignment: alignment)
        .animation(.smooth(duration: 0.5), value: index)
        .animation(.smooth(duration: 0.5), value: stage)
        .task(id: stage) {
            index = 0
            while true {
                do { try await Task.sleep(for: .seconds(3.5)) } catch { return }
                index += 1
            }
        }
    }

    private var stage: Stage {
        guard let progress else { return .connecting }
        if progress.fraction > 0.95 { return .finishing }
        return progress.list == .followers ? .followers : .following
    }

    private var phrases: [LocalizedStringResource] {
        switch stage {
        case .connecting: [.readingStarting, .phraseOpening, .phrasePreparing]
        case .followers where isFirstReading:
            [
                .phraseMeeting, .phraseFaces, .phraseCompany, .phrasePage, .phraseNames, .phraseCalm, .phrasePlaces,
                .phraseCrowd,
            ]
        case .followers:
            [
                .phraseNew, .phraseLeft, .phraseFamiliar, .phraseCompare, .phrasePage, .phraseNews, .phraseCalm,
                .phraseWatch,
            ]
        case .following: [.phraseFollowing, .phraseBack, .phraseSides, .phraseRemember, .phraseCrossing]
        case .finishing: [.phraseAlmost, .phraseLast]
        }
    }
}
