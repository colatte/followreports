import SwiftUI

extension ReadingFailure {
    var title: LocalizedStringResource {
        switch self {
        case .reading(.instagram(.signedOut)): .failureSignedOutTitle
        case .reading(.instagram(.verificationRequired)): .failureVerificationTitle
        case .reading(.instagram(.rateLimited)): .failureRateLimitedTitle
        default: .failureTitle
        }
    }

    var detail: LocalizedStringResource {
        switch self {
        case .reading(.instagram(.signedOut)): .failureSignedOutDetail
        case .reading(.instagram(.verificationRequired)): .failureVerificationDetail
        case .reading(.instagram(.rateLimited)): .failureRateLimitedDetail
        case .reading(.instagram(.unreachable)), .reading(.cancelled): .failureUnreachableDetail
        // An answer that came through but made no sense: a status would explain nothing.
        case .reading(.instagram(.unexpectedResponse(status: 0))),
            .reading(.instagram(.unexpectedResponse(status: 200))):
            .failureUnreadableAnswerDetail
        case .reading(.instagram(.unexpectedResponse(let status))): .failureUnexpectedDetail(status: status)
        case .reading(.incomplete(_, let read, let expected)):
            .failureIncompleteDetail(read: read, expected: expected)
        case .storage: .failureStorageDetail
        case .unreadableArchive: .failureUnreadableDetail
        }
    }

    var symbol: String {
        switch self {
        case .reading(.instagram(.signedOut)): "person.crop.circle.badge.xmark"
        case .reading(.instagram(.verificationRequired)): "person.badge.shield.checkmark"
        case .reading(.instagram(.rateLimited)): "hourglass"
        case .reading(.instagram(.unreachable)): "wifi.slash"
        default: "exclamationmark.triangle"
        }
    }

    var needsSignIn: Bool { self == .reading(.instagram(.signedOut)) }
}

/// Nothing has been saved yet, so the words cannot speak of an update.
struct FirstReadingFailureView: View {
    @Environment(AppModel.self) private var model
    @State private var isConfirmingStartOver = false
    let failure: ReadingFailure

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(failure.title == .failureTitle ? .failureFirstTitle : failure.title)
            } icon: {
                Image(systemName: failure.symbol)
            }
        } description: {
            Text(detail)
        } actions: {
            FailureAction(failure: failure)
                .buttonStyle(.glassProminent)
                .tint(Color(.brand))
                .controlSize(.large)
                .multilineTextAlignment(.center)
            if failure == .unreadableArchive { startOver }
            // Settings is out of reach here; without this there is no way out of the account.
            Button(.commonAnotherAccount) { Task { await model.useAnotherAccount() } }
        }
    }
}

extension FirstReadingFailureView {
    private var startOver: some View {
        Button(.commonStartOver, role: .destructive) { isConfirmingStartOver = true }
            .confirmationDialog(
                Text(.commonStartOver),
                isPresented: $isConfirmingStartOver,
                titleVisibility: .hidden
            ) {
                Button(.commonStartOver, role: .destructive) { Task { await model.startOver() } }
            } message: {
                Text(.failureUnreadableStartOver)
            }
    }

    private var detail: LocalizedStringResource {
        if case .reading(.incomplete(_, let read, let expected)) = failure {
            return .failureFirstIncomplete(read: read, expected: expected)
        }
        return failure.detail
    }
}

extension ReadingPause {
    /// The time alone, or with the day when the pause runs past midnight.
    static func label(for end: Date, now: Date = .now, locale: Locale = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeStyle = .short
        if !Calendar.current.isDate(end, inSameDayAs: now) {
            formatter.dateStyle = .medium
            formatter.doesRelativeDateFormatting = true
            formatter.formattingContext = .middleOfSentence
        }
        return formatter.string(from: end)
    }
}

/// Signs in again when the session is gone, reads again otherwise. During a
/// pause it says when instead, and turns into the button once the pause ends.
struct FailureAction: View {
    @Environment(AppModel.self) private var model
    @State private var isSigningIn = false
    let failure: ReadingFailure

    var body: some View {
        if failure == .reading(.instagram(.rateLimited)), let end = model.pausedUntil {
            TimelineView(.explicit([.distantPast, end])) { context in
                if context.date < end {
                    Text(.failureRateLimitedNext(time: ReadingPause.label(for: end)))
                        .font(.headline)
                } else {
                    button
                }
            }
        } else {
            button
        }
    }

    private var button: some View {
        Button(failure.needsSignIn ? .commonSignInAgain : .commonTryAgain) {
            if failure.needsSignIn {
                Task {
                    await model.prepareToSignInAgain()
                    isSigningIn = true
                }
            } else {
                Task { await model.refresh() }
            }
        }
        .sheet(isPresented: $isSigningIn) { LoginView() }
    }
}
