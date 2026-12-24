import SwiftUI

// MARK: - Компактный чип сверху

struct SensorChipView: View {
    @ObservedObject var monitor: SensorMonitor
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.caption)
                VStack(alignment: .leading, spacing: 1) {
                    Text(coordText)
                        .font(.caption2.monospacedDigit())
                    Text(headingText)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassSurface(cornerRadius: 14, interactive: true)
        }
        .buttonStyle(.plain)
    }

    private var coordText: String {
        let lat = monitor.latitude.map { String(format: "%.4f", $0) } ?? "—"
        let lon = monitor.longitude.map { String(format: "%.4f", $0) } ?? "—"
        return "\(lat), \(lon)"
    }

    private var headingText: String {
        let h = monitor.trueHeading.map { String(format: "H:%.0f°", $0) } ?? "H:—"
        return h
    }
}

// MARK: - Выезжающая панель

struct SensorSidePanel: View {
    @ObservedObject var monitor: SensorMonitor
    @Binding var isPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Датчики")
                    .font(.headline)
                Spacer()
                Button {
                    withAnimation(.snappy) { isPresented = false }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    section("GPS")
                    row("lat", monitor.latitude, "%.6f")
                    row("lon", monitor.longitude, "%.6f")
                    row("alt", monitor.altitudeGPS, "%.1f", " m")
                    row("hAcc", monitor.horizontalAccuracy, "%.1f", " m")
                    row("vAcc", monitor.verticalAccuracy, "%.1f", " m")

                    section("Baro")
                    row("press", monitor.pressureHPa, "%.2f", " hPa")
                    row("relAlt", monitor.relativeAltitude, "%.2f", " m")
                    row("fused", monitor.altitudeFused, "%.2f", " m")

                    section("Compass")
                    row("true", monitor.trueHeading, "%.3f", "°")
                    row("mag", monitor.magneticHeading, "%.3f", "°")
                    row("acc", monitor.headingAccuracy, "%.1f", "°")

                    section("Motion")
                    row("pitch", monitor.pitchDeg, "%.3f", "°")
                    row("roll", monitor.rollDeg, "%.3f", "°")
                    row("yaw", monitor.yawDeg, "%.3f", "°")
                    row("gyro", monitor.rotationRateDeg, "%.1f", "°/s")
                    row("accel", monitor.userAccelG, "%.3f", " g")

                    Button("Сброс высоты") {
                        monitor.resetAltitudeFusion()
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .padding(.top, 6)
                }
                .padding()
            }
        }
        .frame(width: 300)
        .frame(maxHeight: .infinity)
        .glassPanel(cornerRadius: 24)
        .padding(.vertical, 60)
        .padding(.trailing, 12)
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    if value.translation.width > 60 {
                        withAnimation(.snappy) { isPresented = false }
                    }
                }
        )
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.top, 6)
    }

    private func row(_ title: String, _ value: Double?, _ format: String, _ unit: String = "") -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value.map { String(format: format, $0) + unit } ?? "—")
        }
        .font(.caption.monospacedDigit())
    }
}