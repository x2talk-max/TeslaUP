import Foundation

/// Last successfully fetched feed, kept in the App Group so the app works offline
/// and the widget can read the same data.
enum FeedCache {
    static var fileURL: URL { AppGroup.containerURL.appendingPathComponent("deals-cache.json") }

    static func load() -> DealFeed? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(DealFeed.self, from: data)
    }

    static func save(_ data: Data) throws {
        try data.write(to: fileURL, options: .atomic)
    }

    /// The copy shipped inside the app bundle (ios/TeslaUPNative/TeslaUP/Resources/deals.json).
    static func bundled() -> DealFeed? {
        guard let url = Bundle.main.url(forResource: "deals", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(DealFeed.self, from: data)
    }
}
