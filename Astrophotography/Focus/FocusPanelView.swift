import SwiftUI

struct FocusPanelView: View {
    @ObservedObject var focus: FocusManager
    var embedded: Bool = false

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Фокус: \(focus.focusModeText)")
                    .font(.caption.monospacedDigit())
                Spacer()
                Text(String(format: "%.2f", focus.currentLensPosition))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Slider(
                value: Binding(
                    get: { focus.manualLensPosition },
                    set: { focus.setLensPosition(Float($0)) }
                ),
                in: 0...1,
                onEditingChanged: { editing in
                    focus.isManualAdjusting = editing
                    if !editing {
                        focus.applyLensPositionImmediately()
                    }
                }
            )
            .tint(.yellow)

            HStack(spacing: 12) {
                Button("Auto") { focus.unlockAuto() }
                Button("Lock") { focus.lockCurrent() }
            }
            .buttonStyle(.bordered)
            .font(.caption)
        }
        .padding(embedded ? 0 : 12)
        .modifier(FocusBackgroundModifier(embedded: embedded))
    }
}

private struct FocusBackgroundModifier: ViewModifier {
    let embedded: Bool

    func body(content: Content) -> some View {
        if embedded {
            content
        } else {
            content.glassSurface(cornerRadius: 18, interactive: true)
        }
    }
}