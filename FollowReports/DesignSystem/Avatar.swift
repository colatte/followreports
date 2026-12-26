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
            if let photo {
                Image(uiImage: photo).resizable().scaledToFill().transition(.opacity)
            } else {
                Text(username.prefix(1).uppercased())
                    .font(.system(size: size * 0.42, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(color.gradient)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
        .task(id: url) {
            photo = nil
            guard let url, let loaded = await PhotoLoader.photo(at: url), !Task.isCancelled else { return }
            withAnimation(.smooth) { photo = loaded }
        }
    }

    /// The same person always gets the same color; `hashValue` changes per launch.
    private var color: Color {
        let colors: [Color] = [.orange, .pink, .indigo, .teal, .blue, .brown, .purple, .mint]
        return colors[username.unicodeScalars.reduce(0) { $0 + Int($1.value) } % colors.count]
    }
}

/// Keeps other people's photos in memory only. `AsyncImage` writes them to disk,
/// outside the encrypted file and beyond "Delete Data", and lets the app choose
/// its session only from iOS 27 on.
private enum PhotoLoader {
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = URLCache(memoryCapacity: 64 * 1024 * 1024, diskCapacity: 0)
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: configuration)
    }()

    /// `nil` when the link expired or the phone is offline; the initial stays.
    static func photo(at url: URL) async -> UIImage? {
        guard let (data, _) = try? await session.data(from: url) else { return nil }
        return await UIImage(data: data)?.byPreparingForDisplay()
    }
}
