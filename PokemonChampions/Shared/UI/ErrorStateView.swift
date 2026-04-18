import SwiftUI

struct ErrorStateView: View {
    let error: DisplayableError
    let retry: (() -> Void)?

    init(error: DisplayableError, retry: (() -> Void)? = nil) {
        self.error = error
        self.retry = retry
    }

    var body: some View {
        ContentUnavailableView {
            Label(error.title, systemImage: "exclamationmark.triangle")
        } description: {
            Text(error.message)
        } actions: {
            if let retry {
                Button("Tentar novamente", action: retry)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}
