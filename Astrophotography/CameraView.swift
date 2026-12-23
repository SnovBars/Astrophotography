import SwiftUI
import AVFoundation

struct CameraView: View {
    @EnvironmentObject var viewModel: AstrophotographyViewModel
    @Binding var appState: AppState

    @StateObject private var sensorMonitor = SensorMonitor()
    @StateObject private var focusManager = FocusManager()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            CameraPreviewView(session: viewModel.cameraManager.session) { devicePoint in
                focusManager.tapToFocus(devicePoint: devicePoint)
            }
            .ignoresSafeArea()
            .overlay(alignment: .topLeading) { gridAndHorizonOverlay }
            .overlay(alignment: .topTrailing) {
                SensorPanelView(monitor: sensorMonitor)
                    .padding(.top, 50)
                    .padding(.trailing, 12)
            }

            VStack(spacing: 8) {
                Spacer()

                FocusPanelView(focus: focusManager)
                    .padding(.horizontal)

                controlPanel
                    .padding()
                    .background(.ultraThinMaterial)
                    .cornerRadius(20)
                    .padding(.horizontal)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            sensorMonitor.start()
            if viewModel.isSessionRunning, let device = viewModel.videoDevice {
                focusManager.attach(device: device)
                focusManager.startMonitoring()
            }
        }
        .onDisappear {
            sensorMonitor.stop()
            focusManager.stopMonitoring()
            viewModel.stopSession()
        }
        .onChange(of: viewModel.isSessionRunning) { _, running in
            if running, let device = viewModel.videoDevice {
                focusManager.attach(device: device)
                focusManager.startMonitoring()
            } else if !running {
                focusManager.stopMonitoring()
            }
        }
        .onChange(of: viewModel.iso) { _, _ in viewModel.updateExposure() }
        .onChange(of: viewModel.shutterSpeedSeconds) { _, _ in viewModel.updateExposure() }
    }

    // MARK: - Overlay

    private var gridAndHorizonOverlay: some View {
        GeometryReader { geo in
            ZStack {
                Path { path in
                    let w = geo.size.width, h = geo.size.height
                    path.move(to: CGPoint(x: w / 3, y: 0))
                    path.addLine(to: CGPoint(x: w / 3, y: h))
                    path.move(to: CGPoint(x: 2 * w / 3, y: 0))
                    path.addLine(to: CGPoint(x: 2 * w / 3, y: h))
                    path.move(to: CGPoint(x: 0, y: h / 3))
                    path.addLine(to: CGPoint(x: w, y: h / 3))
                    path.move(to: CGPoint(x: 0, y: 2 * h / 3))
                    path.addLine(to: CGPoint(x: w, y: 2 * h / 3))
                }
                .stroke(Color.white.opacity(0.3), lineWidth: 1)

                VStack {
                    Text("⏤ \(Int(sensorMonitor.rollDeg ?? 0))° ⏤")
                        .font(.caption)
                        .foregroundColor(abs(sensorMonitor.rollDeg ?? 0) < 1 ? .green : .red)
                        .padding(4)
                        .background(.black.opacity(0.6))
                        .cornerRadius(6)
                    Spacer()
                }
                .padding(.top, 50)
            }
        }
    }

    // MARK: - Control Panel

    private var controlPanel: some View {
        VStack(spacing: 12) {
            HStack {
                controlSlider(
                    title: "ISO",
                    value: Binding(
                        get: { Double(viewModel.iso) },
                        set: { viewModel.iso = Float($0) }
                    ),
                    range: 16...800,
                    step: 1,
                    formatter: { String(format: "%.0f", $0) }
                )

                controlSlider(
                    title: "Shutter",
                    value: $viewModel.shutterSpeedSeconds,
                    range: 0.001...1.0,
                    step: 0.001,
                    formatter: { String(format: "%.3f s", $0) }
                )
            }

            controlSlider(
                title: "Кадров (RAW)",
                value: $viewModel.burstCount,
                range: 1...100,
                step: 1,
                formatter: { String(format: "%.0f", $0) }
            )

            TextField("Название сессии (или оставь пустым для даты)", text: $viewModel.sessionName)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(.horizontal)
                .disabled(viewModel.isBursting)
                .opacity(viewModel.isBursting ? 0.5 : 1.0)

            if viewModel.isBursting {
                Text("Съемка: \(viewModel.burstProgress) / \(Int(viewModel.burstCount))")
                    .foregroundColor(.green)
                    .font(.caption)
                    .bold()
            }

            Button {
                focusManager.lockCurrent {
                    let metadata = sensorMonitor.makeMetadata()
                    Task { await viewModel.startBurstCapture(metadata: metadata) }
                }
            } label: {
                Text(viewModel.isBursting ? "Идет съемка..." : "Старт серии (RAW)")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(viewModel.isBursting ? .gray : .white)
            .disabled(viewModel.isBursting)
        }
        .buttonStyle(.bordered)
        .tint(.white)
    }

    private func controlSlider(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        formatter: @escaping (Double) -> String = { "\($0)" }
    ) -> some View {
        VStack {
            Text("\(title): \(formatter(value.wrappedValue))")
                .font(.caption)
            Slider(value: value, in: range, step: step)
                .tint(.white)
        }
    }
}