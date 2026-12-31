import SwiftUI

/// Opens the policy in the app's language. Apple asks for it inside the app too.
struct PrivacyPolicyLink: View {
    var body: some View {
        if let url = URL(string: String(localized: .privacyPolicyAddress)) {
            Link(destination: url) { Text(.privacyPolicyTitle) }
        }
    }
}
