import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingSignOut = false
    @State private var didFailToDelete = false
    let account: Account

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Avatar(url: account.avatarURL, username: account.username, size: 48)
                        VStack(alignment: .leading) {
                            Text(account.username).font(.headline)
                            if !account.fullName.isEmpty {
                                Text(account.fullName).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section {
                    row(.settingsPrivacyData, symbol: "iphone")
                    row(.settingsPrivacySession, symbol: "key.fill")
                    row(.settingsPrivacyReadOnly, symbol: "eye.fill")
                } header: {
                    Text(.settingsPrivacy)
                }
                Section {
                    LabeledContent {
                        Text(version)
                    } label: {
                        Text(.settingsVersion)
                    }
                } footer: {
                    Text(.settingsDisclaimer)
                }
                Section {
                    Button(.settingsSignOut, role: .destructive) { isConfirmingSignOut = true }
                        .confirmationDialog(
                            Text(.settingsSignOut),
                            isPresented: $isConfirmingSignOut,
                            titleVisibility: .hidden
                        ) {
                            Button(.settingsSignOut, role: .destructive) { signOut() }
                        } message: {
                            Text(.settingsSignOutMessage)
                        }
                }
            }
            .navigationTitle(Text(.settingsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .alert(Text(.settingsSignOutFailed), isPresented: $didFailToDelete) {}
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    private func row(_ text: LocalizedStringResource, symbol: String) -> some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: symbol)
        }
    }

    private func signOut() {
        Task {
            do {
                try await model.signOut()
                dismiss()
            } catch {
                didFailToDelete = true
            }
        }
    }
}
