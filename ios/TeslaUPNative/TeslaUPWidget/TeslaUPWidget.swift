import SwiftUI
import WidgetKit

// Phase 1 placeholder. The real Home Screen and Lock Screen widgets (top deal for
// your car, watched item prices) arrive in a later phase. This target exists now
// so the App Group, signing and embedding are set up and verified early.

struct PlaceholderEntry: TimelineEntry {
    let date: Date
    let dealCount: Int
}

struct PlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry {
        PlaceholderEntry(date: .now, dealCount: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 3, to: .now) ?? .now.addingTimeInterval(10_800)
        completion(Timeline(entries: [makeEntry()], policy: .after(next)))
    }

    /// Reads the feed the app cached in the shared App Group container.
    private func makeEntry() -> PlaceholderEntry {
        PlaceholderEntry(date: .now, dealCount: FeedCache.load()?.deals.count ?? 0)
    }
}

struct PlaceholderWidgetView: View {
    let entry: PlaceholderEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("TeslaUP")
                .font(.headline.weight(.bold))
                .foregroundStyle(Theme.foreground)
            Text(entry.dealCount > 0 ? "\(entry.dealCount) accessory deals on file" : "Open TeslaUP to load deals")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(Theme.background, for: .widget)
    }
}

struct TeslaUPPlaceholderWidget: Widget {
    let kind = "TeslaUPPlaceholderWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PlaceholderProvider()) { entry in
            PlaceholderWidgetView(entry: entry)
        }
        .configurationDisplayName("TeslaUP")
        .description("Tesla accessory deals.")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct TeslaUPWidgetBundle: WidgetBundle {
    var body: some Widget {
        TeslaUPPlaceholderWidget()
    }
}
