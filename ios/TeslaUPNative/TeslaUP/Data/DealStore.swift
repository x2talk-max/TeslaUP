import Foundation
import Observation

/// Loads the deal feed: cached copy first (instant, works offline), then the copy
/// bundled with the app, then a fresh copy from teslaup.shop.
@MainActor
@Observable
final class DealStore {
    enum Origin: Equatable {
        case none, bundled, cached, live

        var label: String {
            switch self {
            case .none: "No prices yet"
            case .bundled: "Built-in list"
            case .cached: "Saved on this iPhone"
            case .live: "Live from teslaup.shop"
            }
        }
    }

    /// Published by GitHub Pages from docs/deals.json; raw GitHub is the backup.
    static let feedURLs: [URL] = [
        URL(string: "https://teslaup.shop/deals.json")!,
        URL(string: "https://raw.githubusercontent.com/x2talk-max/TeslaUP/main/docs/deals.json")!,
    ]

    private(set) var feed: DealFeed?
    private(set) var origin: Origin = .none
    private(set) var isRefreshing = false
    private(set) var lastError: String?

    var deals: [Deal] { feed?.deals ?? [] }
    var buyLine: Int { feed?.buyLine ?? Deal.defaultBuyLine }

    init() {
        loadLocal()
    }

    func deal(slug: String) -> Deal? { deals.first { $0.slug == slug } }

    /// Newest of the cached and bundled copies, so an app update with a fresher
    /// bundled list beats an old cache.
    func loadLocal() {
        let cached = FeedCache.load()
        let bundled = FeedCache.bundled()
        switch (cached, bundled) {
        case let (c?, b?):
            if (b.pricedAt ?? .distantPast) > (c.pricedAt ?? .distantPast) {
                apply(b, origin: .bundled)
            } else {
                apply(c, origin: .cached)
            }
        case let (c?, nil): apply(c, origin: .cached)
        case let (nil, b?): apply(b, origin: .bundled)
        case (nil, nil): break
        }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        for url in Self.feedURLs {
            do {
                var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
                request.setValue("application/json", forHTTPHeaderField: "Accept")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    throw URLError(.badServerResponse)
                }
                let fresh = try JSONDecoder().decode(DealFeed.self, from: data)
                guard !fresh.deals.isEmpty else { throw URLError(.zeroByteResource) }
                // Never replace a newer list with an older one.
                if let current = feed?.pricedAt, let incoming = fresh.pricedAt, incoming < current, origin != .none {
                    lastError = nil
                    return
                }
                try? FeedCache.save(data)
                apply(fresh, origin: .live)
                lastError = nil
                return
            } catch {
                continue
            }
        }
        lastError = "Couldn't refresh from teslaup.shop. Showing saved prices."
    }

    private func apply(_ feed: DealFeed, origin: Origin) {
        self.feed = feed
        self.origin = origin
    }
}
