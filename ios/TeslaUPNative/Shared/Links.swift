import Foundation

/// Outbound links, carried over from the website (src partner helpers).
enum Links {
    /// Amazon Associates tag. Must stay on every Amazon link.
    static let amazonTag = "teslaup20-20"

    /// Tesla referral ("Support the app").
    static let teslaReferral = URL(string: "https://www.tesla.com/referral/carlos127984")!

    static let privacyPolicy = URL(string: "https://teslaup.shop/privacy.html")!

    /// Adds (or replaces) the Associates tag on amazon.com links. Other links are unchanged.
    static func retailerURL(_ raw: String) -> URL? {
        guard var components = URLComponents(string: raw) else { return nil }
        guard let host = components.host?.lowercased(),
              host == "amazon.com" || host.hasSuffix(".amazon.com") else {
            return components.url
        }
        var items = (components.queryItems ?? []).filter { $0.name != "tag" }
        items.append(URLQueryItem(name: "tag", value: amazonTag))
        components.queryItems = items
        return components.url
    }

    /// Temu affiliate search for a product name, as on the site's deal page.
    static func temuSearch(for name: String) -> URL? {
        var components = URLComponents(string: "https://www.temu.com/search_result.html")
        components?.queryItems = [
            URLQueryItem(name: "search_key", value: name),
            URLQueryItem(name: "_x_ads_channel", value: "kol_affiliate"),
            URLQueryItem(name: "_x_campaign", value: "affiliate"),
            URLQueryItem(name: "_x_cid", value: "6013195025kol_affiliate"),
            URLQueryItem(name: "_x_ads_csite", value: "search"),
            URLQueryItem(name: "_p_rfs", value: "1"),
            URLQueryItem(name: "_x_vst_scene", value: "adg"),
            URLQueryItem(name: "_x_ns_adg_stid", value: "99db302b717643ba_nkn0obq"),
        ]
        return components?.url
    }
}
