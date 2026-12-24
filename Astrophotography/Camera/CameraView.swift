import SwiftUI
import AVFoundation

struct CameraView: View {
    @EnvironmentObject var viewModel: AstrophotographyViewModel
    @Binding var appState: AppState

    @StateObject private var sensorMonitor = SensorMonitor()
    @StateObject private var focusManager = FocusManager()

    @State private var showSensorPanel = false
    @State private var showSettingsSheet = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            CameraPreviewView(session: viewModel.cameraManager.session) { devicePoint in
                focusManager.tapToFocus(devicePoint: devicePoint)
            }
            .ignoresSafeArea()
            .overlay(alignment: .topLeading) { gridAndHorizonOverlay }

            // Верхний правый чип датчиков
            VStack {
                HStack {
                    Spacer()
                    SensorChipView(monitor: sensorMonitor) {
                        withAnimation(.snappy(duration: 0.25)) {
                            showSensorPanel = true
                        }
                    }
                    .padding(.trailing, 12)
                    .padding(.top, 50)
                }
                Spacer()
            }

            // Нижняя зона управления
            VStack(spacing: 14) {
                Spacer()

                HStack(spacing: 12) {
                    statusPill
                    Spacer()
                    settingsButton
                }
                .padding(.horizontal, 20)

                ZStack {
                    shutterButton
                    HStack {
                        Spacer()
                        lockFocusButton
                    }
                    .padding(.horizontal, 28)
                }
                .padding(.bottom, 22)
            }
        }
        .preferredColorScheme(.dark)
        .overlay(alignment: .trailing) {
            if showSensorPanel {
                SensorSidePanel(monitor: sensorMonitor, isPresented: $showSensorPanel)
                    .transition(.move(edge: .trailing))
            }
        }
        .sheet(isPresented: $showSettingsSheet) {
            ManualSettingsSheet(viewModel: viewModel, focusManager: focusManager)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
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
                .stroke(Color.white.opacity(0.22), lineWidth: 0.5)

                VStack {
                    Text("⏤ \(Int(sensorMonitor.rollDeg ?? 0))° ⏤")
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(abs(sensorMonitor.rollDeg ?? 0) < 1 ? .green : .red)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .glassSurface(cornerRadius: 10)
                    Spacer()
                }
                .padding(.top, 100)
            }
        }
    }

    // MARK: - Status Pill

    private var statusPill: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(viewModel.isBursting ? .red : .green)
                .frame(width: 6, height: 6)
            Text(statusText)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.95))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .glassSurface(cornerRadius: 14)
    }

    private var statusText: String {
        if viewModel.isBursting {
            return "RAW \(viewModel.burstProgress)/\(Int(viewModel.burstCount))"
        }
        return "ISO \(Int(viewModel.iso)) · \(String(format: "%.3f", viewModel.shutterSpeedSeconds))s · \(Int(viewModel.burstCount)) RAW"
    }

    private var settingsButton: some View {
        Button {
            showSettingsSheet = true
        } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .glassSurface(cornerRadius: 21, interactive: true)
        }
    }

    // MARK: - Shutter & Focus Lock

    private var shutterButton: some View {
        Button {
            focusManager.lockCurrent {
                let monitor = sensorMonitor
                Task {
                    await viewModel.startBurstCapture(metadataProvider: {
                        monitor.makeMetadata()
                    })
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(.white)
                    .frame(width: 76, height: 76)

                if viewModel.isBursting {
                    ProgressView()
                        .tint(.black)
                        .scaleEffect(1.1)
                }
            }
            .overlay {
                Circle()
                    .strokeBorder(.white.opacity(0.35), lineWidth: 2)
                    .frame(width: 84, height: 84)
            }
        }
        .disabled(viewModel.isBursting)
        .buttonStyle(.plain)
    }

    private var lockFocusButton: some View {
        Button {
            if focusManager.isLocked {
                focusManager.unlockAuto()
            } else {
                focusManager.lockCurrent()
            }
        } label: {
            Image(systemName: focusManager.isLocked ? "lock.fill" : "lock.open")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .glassSurface(cornerRadius: 25, interactive: true)
        }
    }
}