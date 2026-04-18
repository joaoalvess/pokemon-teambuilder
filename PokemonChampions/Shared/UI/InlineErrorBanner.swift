import SwiftUI

struct InlineErrorBanner: View {
    let error: DisplayableError

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(error.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.red)
            Text(error.message)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }
}
