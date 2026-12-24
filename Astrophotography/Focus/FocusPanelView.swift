import SwiftUI

struct FocusPanelView: View {
    @ObservedObject var focus: FocusManager
    var compact: Bool = false

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(compact ? focus.focusModeText : "Фокус: \(focus.focusModeText)")
                    .font(.caption.monospacedDigit())
                Spacer()
                Text(String(format: "%.2f", focus.currentLensPosition))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if !compact {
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
        }
        .padding(12)
        .glassSurface(cornerRadius: 18, interactive: true)
    }
}