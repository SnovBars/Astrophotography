import SwiftUI
import AVFoundation

struct CameraView: View {
    @EnvironmentObject var viewModel: AstrophotographyViewModel
    @Binding var appState: AppState

    @StateObject private var sensorMonitor = SensorMonitor()
    @StateObject private var focusManager = FocusManager()

    @State private var showSensorPanel = false
    @State private var showSettingsSheet = false
    @State private var selectedMode: CameraMode = .photo

    enum CameraMode: String, CaseIterable {
        case video = "ВИДЕО"
        case photo = "ФОТО"
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // 1. Превью камеры + сетка/горизонт
            CameraPreviewView(session: viewModel.cameraManager.session) { devicePoint in
                focusManager.tapToFocus(devicePoint: devicePoint)
            }
            .ignoresSafeArea()
            .overlay(alignment: .topLeading) { gridAndHorizonOverlay }

            // 2. Верхний правый чип датчиков
            VStack {
                HStack {
                    Spacer()
                    SensorChipView(monitor: sensorMonitor) {
                        showSensorPanel.toggle()
                    }
                    .padding(.trailing, 12)
                    .padding(.top, 50)
                }
                Spacer()
            }

            // 3. Нижняя зона управления (как в стоковой камере)
            VStack(spacing: 0) {
                Spacer()

                // Строка статуса + кнопка шторки
                HStack(spacing: 12) {
                    statusPill
                    Spacer()
                    settingsButton
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

                // Кнопка съёмки + переключатель режимов
                bottomBar
                    .padding(.bottom, 18)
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
                .presentationBackground(.clear)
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
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .glassSurface(cornerRadius: 8)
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
                .foregroundStyle(.white.opacity(0.9))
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

    // MARK: - Bottom Bar (в стиле стоковой камеры)

    private var bottomBar: some View {
        VStack(spacing: 12) {
            // Переключатель режимов (как в стоковой камере)
            HStack(spacing: 4) {
                ForEach(CameraMode.allCases, id: \.self) { mode in
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedMode = mode
                        }
                    } label: {
                        Text(mode.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(selectedMode == mode ? .yellow : .white.opacity(0.7))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .glassSurface(cornerRadius: 22)

            // Кнопка съёмки + миниатюра/настройки
            HStack {
                // Левая кнопка — заглушка под миниатюру/настройки (пока просто иконка)
                Button {
                    // можно позже открыть последний кадр
                } label: {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 20))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .glassSurface(cornerRadius: 26, interactive: true)
                }
                .opacity(0.0) // визуально скрыта, чтобы не перегружать; можно включить позже

                Spacer()

                // Кнопка съёмки серии
                Button {
                    focusManager.lockCurrent {
                        let metadata = sensorMonitor.makeMetadata()
                        Task { await viewModel.startBurstCapture(metadata: metadata) }
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(.white)
                            .frame(width: 78, height: 78)
                        if viewModel.isBursting {
                            ProgressView()
                                .tint(.black)
                        }
                    }
                    .overlay {
                        if #available(iOS 26.0, *) {
                            Circle()
                                .strokeBorder(.white.opacity(0.35), lineWidth: 2)
                                .frame(width: 86, height: 86)
                        }
                    }
                }
                .disabled(viewModel.isBursting)

                Spacer()

                // Правая кнопка — переключение фокуса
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
                        .frame(width: 52, height: 52)
                        .glassSurface(cornerRadius: 26, interactive: true)
                }
            }
            .padding(.horizontal, 28)
        }
    }
}