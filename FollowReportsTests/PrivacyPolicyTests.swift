import Foundation
import Testing

@testable import FollowReports

struct PrivacyPolicyTests {
    /// The app and the App Store point at these addresses: a page that moves breaks both.
    @Test(arguments: [("en", "privacy"), ("pt-BR", "pt-br/privacy")])
    func linkOpensThePageInTheAppsLanguage(language: String, page: String) throws {
        var address = LocalizedStringResource.privacyPolicyAddress
        address.locale = Locale(identifier: language)
        #expect(String(localized: address) == "https://colatte.github.io/followreports/\(page)/")

        let repository = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let file = repository.appending(path: "docs/\(page)/index.html")
        #expect(try String(contentsOf: file, encoding: .utf8).contains("privacy@colatte.io"))
    }
}
