import SwiftUI
import Testing

@testable import FollowReports

@MainActor
@Suite struct AvatarTests {
    @Test func photoOnScreenOutlivesTheCache() async throws {
        let url = try #require(Bundle.main.url(forResource: "marina.duarte", withExtension: "jpg"))
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        await Avatar.preload(url)
        let host = UIHostingController(rootView: Avatar(url: url, username: "a"))
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.isHidden = false
        try await Task.sleep(for: .milliseconds(300))
        let before = image(of: host.view)

        Avatar.forgetPhotos()
        // A new name makes the view draw again, without its photo changing.
        host.rootView = Avatar(url: url, username: "b")
        try await Task.sleep(for: .milliseconds(300))
        #expect(image(of: host.view) == before)
    }

    private func image(of view: UIView) -> Data? {
        UIGraphicsImageRenderer(bounds: view.bounds).pngData { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
    }
}
