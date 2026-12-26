import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingSignOut = false
    @State private var didFailToDelete = false
    let account: Account

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header.padding(.bottom, 8)
                    Card(title: Text(.settingsPrivacy)) {
                        row(.settingsPrivacyData, symbol: "iphone")
                        row(.settingsPrivacySession, symbol: "key")
                        row(.settingsPrivacyReadOnly, symbol: "eye")
                    }
                    signOutButton
                    VStack(spacing: 2) {
                        Text(.settingsDisclaimer)
                        Text(.settingsVersion(number: version))
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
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

    private var header: some View {
        VStack(spacing: 12) {
            Avatar(url: account.avatarURL, username: account.username, size: 96)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            VStack(spacing: 2) {
                Text(account.username).font(.title2.bold())
                if !account.fullName.isEmpty {
                    Text(account.fullName).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
    }

    private var signOutButton: some View {
        Button(role: .destructive) {
            isConfirmingSignOut = true
        } label: {
            Text(.settingsSignOut)
                .font(.headline)
                .foregroundStyle(Color(.loss))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .padding(.vertical, 17)
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 28))
        }
        .buttonStyle(PressableStyle())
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

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    private func row(_ text: LocalizedStringResource, symbol: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Image(systemName: symbol)
                .foregroundStyle(.secondary)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(text).font(.callout)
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
