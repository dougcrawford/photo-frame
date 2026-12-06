import Combine
import SwiftUI

// MARK: - ClockOverlayView

/// Displays the current time and date as a semi-transparent overlay,
/// right-aligned to the bottom-right of its container. Updates every second.
struct ClockOverlayView: View {

    @State private var now = Date()

    // Tick every second to keep the time current
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // MARK: - Formatters (static to avoid re-creating on each render)

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .none
        f.timeStyle = .short   // respects the device's 12/24-hour preference
        return f
    }()

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, d MMMM yyyy"   // e.g. "Wednesday, 15 January 2025"
        return f
    }()

    // MARK: - Body

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Spacer()
            HStack {
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    // Time — larger and bold
                    Text(Self.timeFormatter.string(from: now))
                        .font(.system(size: 28, weight: .bold))

                    // Date — smaller, bold
                    Text(Self.dateFormatter.string(from: now))
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(.white.opacity(0.85))
                // Subtle shadow so text stays legible against any photo
                .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
                .multilineTextAlignment(.trailing)
                .padding(.trailing, 24)
                .padding(.bottom, 36)
            }
        }
        .onReceive(ticker) { now = $0 }
        .allowsHitTesting(false)   // don't intercept taps or swipes
    }
}
