import Charts
import SwiftUI

/// Deal detail: price, seller, 90-day line, why it is Buy or Hold, and every
/// price on file with a "Go now" button that opens the retailer.
struct DealDetailView: View {
    let deal: Deal
    let buyLine: Int

    @State private var outbound: OutboundLink?

    private var signal: DealSignal { deal.signal(buyLine: buyLine) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                summaryCard
                if let series = deal.series, series.count > 1 {
                    PriceHistoryChart(series: series)
                }
                if let factors = deal.factors, !factors.isEmpty {
                    factorsSection(factors)
                }
                offersSection
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle(deal.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let url = deal.best.flatMap({ Links.retailerURL($0.url) }) {
                    ShareLink(item: url, subject: Text(deal.name)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .sheet(item: $outbound) { link in
            SafariView(url: link.url).ignoresSafeArea()
        }
    }

    // MARK: Summary

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                SignalBadge(signal: signal)
                Text(DealTrend.text(for: deal))
                    .font(.caption)
                    .foregroundStyle(Theme.steel)
                Spacer()
                if let score = deal.score {
                    Text("Score \(score) \u{00B7} buy line \(buyLine)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                }
            }

            Text(deal.name)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.foreground)
            Text(deal.fitLabel)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)

            if let best = deal.best {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Money.format(best.price))
                        .font(.system(size: 40, weight: .bold).monospacedDigit())
                        .foregroundStyle(Theme.foreground)
                    if let was = best.was, was > best.price {
                        Text(Money.format(was))
                            .strikethrough()
                            .foregroundStyle(Theme.muted)
                    }
                }
                Text(lowestPrintLine(best))
                    .font(.footnote)
                    .foregroundStyle(Theme.steel)

                if let url = Links.retailerURL(best.url) {
                    Button {
                        outbound = OutboundLink(url: url)
                    } label: {
                        Label("Go now \u{00B7} \(best.seller)", systemImage: "arrow.up.right.square")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.buy)
                    .foregroundStyle(Theme.background)
                }
            }

            if let summary = deal.summary, !summary.isEmpty {
                Text(summary)
                    .font(.body)
                    .foregroundStyle(Theme.foreground)
                    .padding(.top, 4)
            }
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func lowestPrintLine(_ best: Offer) -> String {
        var line = "Lowest print \u{00B7} \(best.seller)"
        if let checked = DateParsing.day(deal.checked) {
            line += " \u{00B7} checked \(checked.formatted(.dateTime.month(.abbreviated).day().year()))"
        }
        return line
    }

    // MARK: Why this mark

    private func factorsSection(_ factors: [Factor]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Why this mark")
            ForEach(factors) { factor in
                HStack(alignment: .top, spacing: 12) {
                    Text(factor.impact > 0 ? "+\(factor.impact)" : "\(factor.impact)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(factor.impact > 0 ? Theme.buy : (factor.impact < 0 ? Theme.hold : Theme.muted))
                        .frame(width: 44, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(factor.label).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.foreground)
                        Text(factor.detail).font(.footnote).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: Prices on file

    private var offersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Prices on file")
            ForEach(Array(deal.sortedOffers.enumerated()), id: \.offset) { _, offer in
                OfferRow(offer: offer) { url in outbound = OutboundLink(url: url) }
                Divider().overlay(Theme.line)
            }
            if let temu = Links.temuSearch(for: deal.name) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Temu").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.foreground)
                        Text("Not scored due to website restrictions and changing price.")
                            .font(.footnote).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    GoNowButton { outbound = OutboundLink(url: temu) }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct OfferRow: View {
    let offer: Offer
    let open: (URL) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(offer.seller).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.foreground)
                if let note = offer.note, !note.isEmpty {
                    Text(note).font(.footnote).foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(Money.format(offer.price))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Theme.foreground)
                if let was = offer.was, was != offer.price {
                    Text("was \(Money.format(was))")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                if let url = Links.retailerURL(offer.url) {
                    GoNowButton { open(url) }
                }
            }
        }
    }
}

private struct GoNowButton: View {
    let action: () -> Void

    var body: some View {
        Button("Go now", action: action)
            .font(.caption.weight(.bold))
            .buttonStyle(.bordered)
            .tint(Theme.buy)
    }
}

private struct SectionTitle: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(1.2)
            .foregroundStyle(Theme.muted)
    }
}

/// Native Swift Charts version of the site's "90-day line".
private struct PriceHistoryChart: View {
    let series: [PricePoint]

    private struct ChartPoint: Identifiable {
        let date: Date
        let price: Double
        var id: Date { date }
    }

    private var points: [ChartPoint] {
        series.compactMap { point in point.day.map { ChartPoint(date: $0, price: point.price) } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("90-day line")
            Chart(points) { point in
                AreaMark(x: .value("Date", point.date), y: .value("Price", point.price))
                    .interpolationMethod(.stepStart)
                    .foregroundStyle(Theme.steel.opacity(0.14))
                LineMark(x: .value("Date", point.date), y: .value("Price", point.price))
                    .interpolationMethod(.stepStart)
                    .foregroundStyle(Theme.steel)
            }
            .chartYScale(domain: yDomain)
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(Theme.line)
                    AxisValueLabel {
                        if let price = value.as(Double.self) { Text(Money.format(price)) }
                    }
                }
            }
            .frame(height: 160)
            Text("Flat at the prior print, then any observed step. Not a tick-by-tick scrape.")
                .font(.caption2)
                .foregroundStyle(Theme.muted)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Price over the last 90 days")
    }

    private var yDomain: ClosedRange<Double> {
        let prices = points.map(\.price)
        guard let low = prices.min(), let high = prices.max() else { return 0...1 }
        let pad = max((high - low) * 0.25, high * 0.05, 1)
        return max(0, low - pad)...(high + pad)
    }
}
