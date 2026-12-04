import SwiftUI

/// "+ BUY" / "− HOLD" mark, styled like the site's signal pill.
struct SignalBadge: View {
    let signal: DealSignal
    var compact = false

    var body: some View {
        HStack(spacing: 4) {
            Text(signal.symbol).fontWeight(.heavy)
            Text(signal.label).fontWeight(.bold).tracking(0.8)
        }
        .font(compact ? .caption2 : .caption)
        .foregroundStyle(signal == .buy ? Theme.background : Theme.foreground)
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, compact ? 2 : 4)
        .background(Theme.color(for: signal), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(signal == .buy ? "Buy now" : "Hold")
    }
}

#Preview {
    HStack { SignalBadge(signal: .buy); SignalBadge(signal: .hold) }
        .padding()
        .background(Theme.background)
}
