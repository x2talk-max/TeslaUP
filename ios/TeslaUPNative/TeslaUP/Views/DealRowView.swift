import SwiftUI

/// One card in the deal feed, mirroring the site's list item.
struct DealRowView: View {
    let deal: Deal
    let buyLine: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                SignalBadge(signal: deal.signal(buyLine: buyLine), compact: true)
                Spacer()
                if let best = deal.best {
                    Text(Money.format(best.price))
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(Theme.foreground)
                }
            }

            Text(deal.name)
                .font(.headline)
                .foregroundStyle(Theme.foreground)

            Text(deal.fitLabel)
                .font(.caption)
                .foregroundStyle(Theme.muted)

            HStack(spacing: 6) {
                Text(DealTrend.text(for: deal))
                if let best = deal.best {
                    Text("\u{00B7}")
                    Text(best.seller).lineLimit(1)
                }
            }
            .font(.caption)
            .foregroundStyle(Theme.steel)

            if !deal.otherOffers.isEmpty {
                Text("Other prices: " + deal.otherOffers.map { "\($0.seller) \(Money.format($0.price))" }.joined(separator: ", "))
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}

/// The short price-movement line under each deal ("Was $265 · flat since Sep 17",
/// or "0.0% in 14 days"), built from the site's 90-day line.
enum DealTrend {
    static func text(for deal: Deal) -> String {
        if let step = deal.lastStep {
            var text = "Was \(Money.format(step.previous))"
            if let on = step.on {
                text += " \u{00B7} flat since \(on.formatted(.dateTime.month(.abbreviated).day()))"
            }
            return text
        }
        let change = deal.change14 ?? 0
        return "\(change.formatted(.number.precision(.fractionLength(1))))% in 14 days"
    }
}
