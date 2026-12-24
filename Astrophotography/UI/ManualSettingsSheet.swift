import SwiftUI

struct ManualSettingsSheet: View {
    @ObservedObject var viewModel: AstrophotographyViewModel
    @ObservedObject var focusManager: FocusManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Ручные настройки")
                    .font(.headline)
                    .padding(.top, 8)

                // ISO
                VStack(alignment: .leading, spacing: 6) {
                    Text("ISO: \(Int(viewModel.iso))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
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
                        .foregroundStyle(.secondary)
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
                        .foregroundStyle(.secondary)
                    Slider(
                        value: $viewModel.burstCount,
                        in: 1...1000,
                        step: 1
                    )
                    .tint(.yellow)

                    Text("Макс. 1000. Метаданные датчиков сохраняются каждые 100 кадров.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                // Название сессии
                TextField(
                    "",
                    text: $viewModel.sessionName,
                    prompt: Text("Название сессии (или оставь пустым)")
                        .foregroundStyle(.white.opacity(0.45))
                )
                .foregroundStyle(.white)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.white.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(.white.opacity(0.12), lineWidth: 1)
                )

                Divider()
                    .padding(.vertical, 4)

                // Фокус без собственного стеклянного фона
                FocusPanelView(focus: focusManager, embedded: true)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 36)
        }
    }
}