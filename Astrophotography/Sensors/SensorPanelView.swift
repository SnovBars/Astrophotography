import SwiftUI

struct SensorPanelView: View {
    @ObservedObject var monitor: SensorMonitor
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { expanded.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                    Text("Датчики")
                    Spacer()
                    Text(compactSummary).foregroundStyle(.secondary)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                }
                .font(.system(.caption, design: .monospaced))
            }
            .buttonStyle(.plain)

            if expanded {
                Divider()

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
                    .padding(.top, 4)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: 280, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var compactSummary: String {
        let lat = monitor.latitude.map { String(format: "%.4f", $0) } ?? "—"
        let lon = monitor.longitude.map { String(format: "%.4f", $0) } ?? "—"
        let h = monitor.trueHeading.map { String(format: "%.0f°", $0) } ?? "—"
        return "\(lat),\(lon) H:\(h)"
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.system(.caption2, design: .monospaced))
            .foregroundStyle(.secondary)
            .padding(.top, 2)
    }

    private func row(_ title: String, _ value: Double?, _ format: String, _ unit: String = "") -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value.map { String(format: format, $0) + unit } ?? "—")
        }
        .font(.system(.caption, design: .monospaced))
    }
}