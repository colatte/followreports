import SwiftUI

/// Image links from Instagram expire, so the initial is a normal state here.
struct Avatar: View {
    let url: URL?
    let username: String
    @ScaledMetric private var size: CGFloat
    @State private var photo: UIImage?

    init(url: URL?, username: String, size: CGFloat = 44) {
        self.url = url
        self.username = username
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        ZStack {
            if let photo = photo ?? url.flatMap(PhotoLoader.loaded) {
                Image(uiImage: photo).resizable().scaledToFill().transition(.opacity)
            } else {
                Text(username.prefix(1).uppercased())
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background { Rectangle().fill(color.gradient).saturation(0.7) }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
        .task(id: url) {
            // Kept here too: the cache may drop it while it is on screen.
            photo = url.flatMap(PhotoLoader.loaded)
            guard photo == nil, let url else { return }
            guard let loaded = await PhotoLoader.photo(at: url), !Task.isCancelled else { return }
            withAnimation(.smooth) { photo = loaded }
        }
    }

    /// Fetches the photo ahead, so that the avatar appears with it.
    static func preload(_ url: URL?) async {
        if let url { _ = await PhotoLoader.photo(at: url) }
    }

    static func forgetPhotos() { PhotoLoader.forget() }

    /// The same person always gets the same color; `hashValue` changes per launch.
    /// No red or pink, which would read as someone who left.
    private var color: Color {
        let colors: [Color] = [.orange, .indigo, .teal, .blue, .brown, .purple, .green, .cyan]
        return colors[username.unicodeScalars.reduce(0) { $0 + Int($1.value) } % colors.count]
    }
}

/// Keeps other people's photos in memory only. `AsyncImage` writes them to disk,
/// outside the encrypted file and beyond "Delete Data", and lets the app choose
/// its session only from iOS 27 on.
@MainActor
private enum PhotoLoader {
    private static let images: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = 64 * 1024 * 1024
        return cache
    }()

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }()

    /// `nil` when the link expired or the phone is offline; the initial stays.
    static func photo(at url: URL) async -> UIImage? {
        if let image = loaded(url) { return image }
        guard let (data, _) = try? await session.data(from: url) else { return nil }
        guard let image = await UIImage(data: data)?.byPreparingForDisplay() else { return nil }
        let pixels = Int(image.size.width * image.scale * image.size.height * image.scale)
        images.setObject(image, forKey: url as NSURL, cost: pixels * 4)
        return image
    }

    static func loaded(_ url: URL) -> UIImage? { images.object(forKey: url as NSURL) }

    static func forget() { images.removeAllObjects() }
}
