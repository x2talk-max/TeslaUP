import Foundation

/// Shared storage for the app and its widget extension.
/// The App Group must exist in the Apple Developer portal and be enabled on both
/// targets (see ios/TeslaUPNative/README.md).
enum AppGroup {
    static let identifier = "group.com.teslaup.app"

    /// Shared container, or the app's own Application Support folder if the
    /// App Group entitlement is missing (so the app still runs while signing is set up).
    static var containerURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) {
            return url
        }
        let fallback = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }

    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
