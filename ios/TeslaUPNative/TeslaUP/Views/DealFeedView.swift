import SwiftUI

/// The Deals tab: every accessory on file with its Buy/Hold mark, filtered by
/// category, model and year, sorted like the site.
struct DealFeedView: View {
    @Environment(DealStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    @State private var search = ""
    @State private var category: DealCategory?
    @State private var model: TeslaModel?
    @State private var year: Int?
    @State private var sort: DealSort = .signal
    @State private var showHowItWorks = false
    @State private var outbound: OutboundLink?
    @AppStorage("referralNoteDismissed") private var referralDismissed = false

    private var filtered: [Deal] {
        let base = store.deals.enumerated().filter { _, deal in
            (category == nil || deal.category == category?.rawValue)
                && deal.fits(model: model, year: year)
                && deal.matches(search: search)
        }
        // Stable sort: ties keep the site's order.
        let sorted = base.sorted { lhs, rhs in
            let a = lhs.element, b = rhs.element
            switch sort {
            case .signal:
                let sa = a.score ?? Int.min, sb = b.score ?? Int.min
                if sa != sb { return sa > sb }
            case .lowestPrice:
                let pa = a.best?.price ?? .infinity, pb = b.best?.price ?? .infinity
                if pa != pb { return pa < pb }
            case .biggestCut:
                if a.cut != b.cut { return a.cut > b.cut }
            }
            return lhs.offset < rhs.offset
        }
        return sorted.map(\.element)
    }

    private var hasFilters: Bool { category != nil || model != nil || year != nil || !search.isEmpty }

    var body: some View {
        NavigationStack {
            List {
                header
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))

                filterBar
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))

                if filtered.isEmpty {
                    emptyState
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                } else {
                    ForEach(filtered) { deal in
                        NavigationLink(value: deal.slug) {
                            DealRowView(deal: deal, buyLine: store.buyLine)
                        }
                        .listRowBackground(Theme.surface)
                        .listRowSeparatorTint(Theme.line)
                    }
                }

                Button {
                    showHowItWorks = true
                } label: {
                    Label("How the mark is set", systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Deals")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(Theme.background, for: .navigationBar)
            .searchable(text: $search, prompt: "Search accessories")
            .refreshable { await store.refresh() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { sortMenu }
            }
            .navigationDestination(for: String.self) { slug in
                if let deal = store.deal(slug: slug) {
                    DealDetailView(deal: deal, buyLine: store.buyLine)
                } else {
                    ContentUnavailableView("Deal not found", systemImage: "tag.slash")
                }
            }
            .sheet(isPresented: $showHowItWorks) { HowTheMarkWorksView() }
            .sheet(item: $outbound) { link in
                SafariView(url: link.url).ignoresSafeArea()
            }
        }
        .task { await store.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.refresh() } }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !referralDismissed {
                HStack(alignment: .top, spacing: 10) {
                    Button {
                        outbound = OutboundLink(url: Links.teslaReferral)
                    } label: {
                        (Text("Support the app").underline().foregroundColor(Theme.foreground)
                            + Text(" \u{2014} a buyer gets 3 months of FSD on a new Model 3, Y, or Cybertruck.")
                            .foregroundColor(Theme.muted))
                            .font(.footnote)
                            .multilineTextAlignment(.leading)
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                    Button {
                        withAnimation { referralDismissed = true }
                    } label: {
                        Image(systemName: "xmark").font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.muted)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss referral note")
                }
                .padding(12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Text("ACCESSORY DESK")
                .font(.caption.weight(.semibold)).tracking(1.5)
                .foregroundStyle(Theme.brand)
            Text("Best price. Right time.")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.foreground)
            Text("Pick a category, model, and year, then start with the parts worth buying now.")
                .font(.subheadline)
                .foregroundStyle(Theme.muted)

            HStack(spacing: 12) {
                HStack(spacing: 6) { SignalBadge(signal: .buy, compact: true); Text("take it") }
                HStack(spacing: 6) { SignalBadge(signal: .hold, compact: true); Text("wait") }
            }
            .font(.caption)
            .foregroundStyle(Theme.muted)

            statusLine
        }
    }

    private var statusLine: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if store.isRefreshing {
                    ProgressView().controlSize(.mini)
                } else {
                    Image(systemName: store.origin == .live ? "dot.radiowaves.left.and.right" : "internaldrive")
                }
                Text(statusText)
            }
            if let error = store.lastError {
                Text(error).foregroundStyle(Theme.hold)
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.muted)
    }

    private var statusText: String {
        var parts = ["Prices on file"]
        if let date = store.feed?.pricedAt {
            parts.append(date.formatted(date: .abbreviated, time: .shortened))
        }
        parts.append(store.origin.label)
        return parts.joined(separator: " \u{00B7} ")
    }

    // MARK: Filters

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    Picker("Category", selection: $category) {
                        Text("All categories").tag(DealCategory?.none)
                        ForEach(DealCategory.allCases) { item in
                            Label(item.label, systemImage: item.systemImage).tag(DealCategory?.some(item))
                        }
                    }
                } label: {
                    FilterChip(title: category?.label ?? "All categories", active: category != nil)
                }

                Menu {
                    Picker("Model", selection: $model) {
                        Text("All models").tag(TeslaModel?.none)
                        ForEach(TeslaModel.allCases) { item in
                            Text(item.label).tag(TeslaModel?.some(item))
                        }
                    }
                } label: {
                    FilterChip(title: model?.label ?? "All models", active: model != nil)
                }

                Menu {
                    Picker("Year", selection: $year) {
                        Text("All years").tag(Int?.none)
                        ForEach(DealYears.all, id: \.self) { item in
                            Text(String(item)).tag(Int?.some(item))
                        }
                    }
                } label: {
                    FilterChip(title: year.map { String($0) } ?? "All years", active: year != nil)
                }

                if hasFilters {
                    Button("Clear") {
                        withAnimation {
                            category = nil; model = nil; year = nil; search = ""
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 8)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort", selection: $sort) {
                ForEach(DealSort.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
    }

    private var emptyState: some View {
        Group {
            if store.deals.isEmpty {
                ContentUnavailableView {
                    Label("No prices yet", systemImage: "tag")
                } description: {
                    Text("Pull down to load today's deals from teslaup.shop.")
                }
            } else {
                ContentUnavailableView {
                    Label("Nothing fits those filters", systemImage: "line.3.horizontal.decrease.circle")
                } description: {
                    Text("Try another category, model, or year.")
                } actions: {
                    Button("Show all deals") {
                        category = nil; model = nil; year = nil; search = ""
                    }
                }
            }
        }
        .padding(.top, 24)
    }
}

private struct FilterChip: View {
    let title: String
    let active: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
            Image(systemName: "chevron.down").font(.caption2.weight(.bold))
        }
        .font(.subheadline.weight(.medium))
        .foregroundStyle(active ? Theme.background : Theme.foreground)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(active ? Theme.steel : Theme.surface, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.line, lineWidth: active ? 0 : 1))
    }
}

/// Static explanation copied from the site's "How the mark is set" section.
struct HowTheMarkWorksView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        SignalBadge(signal: .buy)
                        Text("means take it.")
                    }
                    HStack(spacing: 8) {
                        SignalBadge(signal: .hold)
                        Text("means the print just went up, or a better window is close.")
                    }
                    Divider().overlay(Theme.line)
                    Text("\u{002B} BUY is a score of 8 or better. Below that it is \u{2212} HOLD. The mark is there to point you at the better deal.")
                    Text("The score adds four things: whether the price just came down, whether a sale is close enough to wait, whether this is the season people usually buy the part, and whether the cheapest seller is clearly under the next one. A real cut counts. One price with no earlier print does not.")
                    Text("Prices update on their own every 3 hours on teslaup.shop. A search only filters this list.")
                        .foregroundStyle(Theme.muted)
                }
                .font(.body)
                .foregroundStyle(Theme.foreground)
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("How the mark is set")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
