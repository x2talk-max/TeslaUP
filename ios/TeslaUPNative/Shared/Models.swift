import Foundation

/// The feed published at https://teslaup.shop/deals.json (docs/deals.json in the repo).
/// Built by scripts/export-deals.mjs from the live TeslaUP site, so every price,
/// seller, score and mark here comes from the site itself.
struct DealFeed: Codable, Equatable, Sendable {
    var version: Int
    var source: String?
    var fetchedAt: String?
    var exportedAt: String?
    var buyLine: Int?
    var deals: [Deal]

    /// When the site last priced this list.
    var pricedAt: Date? {
        DateParsing.iso(fetchedAt) ?? DateParsing.iso(exportedAt)
    }
}

struct Deal: Codable, Identifiable, Hashable, Sendable {
    var slug: String
    var name: String
    var category: String
    var models: [String]
    var yearStart: Int
    var yearEnd: Int
    var origin: String?
    var saleSensitive: Bool?
    var bigTicket: Bool?
    var checked: String?
    var summary: String?
    var offers: [Offer]
    var score: Int?
    var signal: String?
    var change14: Double?
    var factors: [Factor]?
    var series: [PricePoint]?

    var id: String { slug }
}

struct Offer: Codable, Hashable, Sendable {
    var seller: String
    var price: Double
    var was: Double?
    var wasOn: String?
    var url: String
    var note: String?
    var sponsored: Bool?
}

struct Factor: Codable, Hashable, Sendable, Identifiable {
    var id: String
    var label: String
    var impact: Int
    var detail: String
}

struct PricePoint: Codable, Hashable, Sendable {
    var date: String
    var price: Double

    var day: Date? { DateParsing.day(date) }
}

// MARK: - Buy / Hold

enum DealSignal: String, Sendable {
    case buy, hold

    var label: String { self == .buy ? "BUY" : "HOLD" }
    var symbol: String { self == .buy ? "+" : "\u{2212}" }
}

extension Deal {
    /// Score threshold used by the site: a score of 8 or better is Buy.
    static let defaultBuyLine = 8

    /// The site's own mark when present; otherwise derived from the score.
    func signal(buyLine: Int = Deal.defaultBuyLine) -> DealSignal {
        if let signal, let mark = DealSignal(rawValue: signal.lowercased()) { return mark }
        if let score, score >= buyLine { return .buy }
        return .hold
    }

    /// Offers sorted cheapest first.
    var sortedOffers: [Offer] { offers.sorted { $0.price < $1.price } }

    /// Lowest price on file (the headline offer on the site).
    var best: Offer? { sortedOffers.first }

    /// Everything except the headline offer, cheapest first.
    var otherOffers: [Offer] { Array(sortedOffers.dropFirst()) }

    var categoryInfo: DealCategory? { DealCategory(rawValue: category) }

    var categoryLabel: String { categoryInfo?.label ?? category.capitalized }

    var modelsLabel: String {
        models.compactMap { TeslaModel(rawValue: $0)?.label ?? $0 }.joined(separator: ", ")
    }

    var yearsLabel: String {
        yearStart == yearEnd ? "\(yearStart)" : "\(yearStart)\u{2013}\(yearEnd)"
    }

    /// "Winter · Model Y · 2020–2026", as on the site.
    var fitLabel: String { [categoryLabel, modelsLabel, yearsLabel].joined(separator: " \u{00B7} ") }

    func fits(model: TeslaModel?, year: Int?) -> Bool {
        if let model, !models.contains(model.rawValue) { return false }
        if let year, !(yearStart...yearEnd).contains(year) { return false }
        return true
    }

    /// Most recent step in the 90-day line: (price before the step, date of the step).
    var lastStep: (previous: Double, on: Date?)? {
        guard let series, series.count > 1 else { return nil }
        for index in stride(from: series.count - 1, to: 0, by: -1) {
            let now = series[index], before = series[index - 1]
            if abs(now.price - before.price) > 0.004 {
                return (before.price, now.day)
            }
        }
        return nil
    }

    /// Price before the latest cut, from the 90-day line or the seller's "was" price.
    var previousPrice: Double? {
        if let step = lastStep { return step.previous }
        return best?.was
    }

    /// Fractional cut from the previous price to the current lowest price (0.2 = 20% cheaper).
    var cut: Double {
        guard let previous = previousPrice, let price = best?.price, previous > 0 else { return 0 }
        return (previous - price) / previous
    }

    func matches(search text: String) -> Bool {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        let haystack = ([name, categoryLabel, modelsLabel, summary ?? ""] + offers.map(\.seller)).joined(separator: " ")
        return haystack.localizedCaseInsensitiveContains(query)
    }
}

// MARK: - Filters (same lists and order as the site)

enum DealCategory: String, CaseIterable, Identifiable, Sendable {
    case mats, cups, filters, screen, lights, shade, tint, ppf, wash, boards, charging, winter

    var id: String { rawValue }

    var label: String {
        switch self {
        case .mats: "Floor mats"
        case .cups: "Cup holders"
        case .filters: "Cabin filters"
        case .screen: "Screen film"
        case .lights: "Lights"
        case .shade: "Sun shades"
        case .tint: "Tint, DIY"
        case .ppf: "PPF, DIY"
        case .wash: "Tesla wash"
        case .boards: "Running boards"
        case .charging: "Charging"
        case .winter: "Winter"
        }
    }

    var systemImage: String {
        switch self {
        case .mats: "square.stack.3d.down.forward"
        case .cups: "cup.and.saucer"
        case .filters: "aqi.medium"
        case .screen: "display"
        case .lights: "lightbulb"
        case .shade: "sun.max"
        case .tint: "circle.lefthalf.filled"
        case .ppf: "shield.lefthalf.filled"
        case .wash: "drop"
        case .boards: "figure.step.training"
        case .charging: "bolt.car"
        case .winter: "snowflake"
        }
    }
}

enum TeslaModel: String, CaseIterable, Identifiable, Sendable {
    case model3 = "3", modelY = "Y", modelS = "S", modelX = "X", cybertruck = "CT"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .model3: "Model 3"
        case .modelY: "Model Y"
        case .modelS: "Model S"
        case .modelX: "Model X"
        case .cybertruck: "Cybertruck"
        }
    }
}

enum DealSort: String, CaseIterable, Identifiable, Sendable {
    case signal, lowestPrice, biggestCut

    var id: String { rawValue }

    var label: String {
        switch self {
        case .signal: "Sort by signal"
        case .lowestPrice: "Lowest price"
        case .biggestCut: "Biggest cut"
        }
    }
}

enum DealYears {
    /// Same range the site offers in its Year filter (newest first).
    static let all: [Int] = Array((2016...2026).reversed())
}

// MARK: - Dates

enum DateParsing {
    private static let isoFull: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let isoPlain = ISO8601DateFormatter()

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func iso(_ string: String?) -> Date? {
        guard let string else { return nil }
        return isoFull.date(from: string) ?? isoPlain.date(from: string)
    }

    static func day(_ string: String?) -> Date? {
        guard let string else { return nil }
        return dayFormatter.date(from: string)
    }
}
