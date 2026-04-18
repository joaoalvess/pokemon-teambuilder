import SwiftUI

struct UsageBadge: View {
    let usagePercent: Double

    var body: some View {
        Text(usagePercent.formatted(.number.precision(.fractionLength(2))) + "%")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color.accentColor.opacity(0.14))
            )
    }
}
