import SwiftUI

@main
struct TeslaUPApp: App {
    @State private var store = DealStore()

    var body: some Scene {
        WindowGroup {
            DealFeedView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Theme.buy)
        }
    }
}
