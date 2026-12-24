import SwiftUI

struct ManualSettingsSheet: View {
    @ObservedObject var viewModel: AstrophotographyViewModel
    @ObservedObject var focusManager: FocusManager

    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(.white.opacity(0.35))
                .frame(width: 44, height: 5)
                .padding(.top, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Ручные настройки")
                        .font(.headline)

                    // ISO
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ISO: \(Int(viewModel.iso))")
                            .font(.caption.monospacedDigit())
                        Slider(
                            value: Binding(
                                get: { Double(viewModel.iso) },
                                set: { viewModel.iso = Float($0) }
                            ),
                            in: 16...800,
                            step: 1
                        )
                        .tint(.yellow)
                    }

                    // Выдержка
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Выдержка: \(String(format: "%.3f", viewModel.shutterSpeedSeconds)) s")
                            .font(.caption.monospacedDigit())
                        Slider(
                            value: $viewModel.shutterSpeedSeconds,
                            in: 0.001...1.0,
                            step: 0.001
                        )
                        .tint(.yellow)
                    }

                    // Кадров
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Кадров (RAW): \(Int(viewModel.burstCount))")
                            .font(.caption.monospacedDigit())
                        Slider(
                            value: $viewModel.burstCount,
                            in: 1...100,
                            step: 1
                        )
                        .tint(.yellow)
                    }

                    // Название сессии
                    TextField("Название сессии (или оставь пустым)", text: $viewModel.sessionName)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    // Фокус
                    FocusPanelView(focus: focusManager, compact: false)
                }
                .padding()
            }
        }
        .glassPanel(cornerRadius: 28)
        .padding(.horizontal, 8)
    }
}