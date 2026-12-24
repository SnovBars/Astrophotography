import SwiftUI

struct FocusPanelView: View {
    @ObservedObject var focus: FocusManager

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Фокус: \(focus.focusModeText)")
                Spacer()
                Text(String(format: "%.2f", focus.currentLensPosition))
            }
            .font(.system(.caption, design: .monospaced))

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

            HStack(spacing: 10) {
                Button("Auto") { focus.unlockAuto() }
                Button("Lock") { focus.lockCurrent() }
            }
            .buttonStyle(.bordered)
            .font(.caption)
        }
        .padding(10)
        .frame(maxWidth: 320)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}