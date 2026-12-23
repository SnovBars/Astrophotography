import Foundation
import Combine
import CoreLocation
import CoreMotion

final class SensorMonitor: NSObject, ObservableObject, CLLocationManagerDelegate {

    // GPS
    @Published var latitude: Double?
    @Published var longitude: Double?
    @Published var altitudeGPS: Double?
    @Published var horizontalAccuracy: Double?
    @Published var verticalAccuracy: Double?

    // Barometer
    @Published var pressureHPa: Double?
    @Published var relativeAltitude: Double?
    @Published var altitudeFused: Double?

    // Compass
    @Published var trueHeading: Double?
    @Published var magneticHeading: Double?
    @Published var headingAccuracy: Double?

    // Motion
    @Published var pitchDeg: Double?
    @Published var rollDeg: Double?
    @Published var yawDeg: Double?
    @Published var rotationRateDeg: Double?
    @Published var userAccelG: Double?

    private let locationManager = CLLocationManager()
    private let altimeter = CMAltimeter()
    private let motionManager = CMMotionManager()

    private var baseGpsAltitude: Double?
    private var baseRelativeAltitude: Double?

    override init() {
        super.init()
        locationManager.delegate = self
    }

    func start() {
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = kCLDistanceFilterNone
        locationManager.headingFilter = 0.1

        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }

        locationManager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            locationManager.startUpdatingHeading()
        }

        if CMAltimeter.isRelativeAltitudeAvailable() {
            altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
                guard let self = self, let data = data else { return }
                self.pressureHPa = data.pressure.doubleValue * 10.0 // kPa -> hPa
                self.relativeAltitude = data.relativeAltitude.doubleValue
                if self.baseRelativeAltitude == nil {
                    self.baseRelativeAltitude = data.relativeAltitude.doubleValue
                }
                self.recalcFusedAltitude()
            }
        }

        if motionManager.isDeviceMotionAvailable {
            motionManager.deviceMotionUpdateInterval = 1.0 / 20.0
            motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
                guard let self = self, let motion = motion else { return }

                let att = motion.attitude
                self.pitchDeg = att.pitch * 180.0 / .pi
                self.rollDeg = att.roll * 180.0 / .pi
                self.yawDeg = att.yaw * 180.0 / .pi

                let rr = motion.rotationRate
                self.rotationRateDeg = sqrt(rr.x * rr.x + rr.y * rr.y + rr.z * rr.z) * 180.0 / .pi

                let ua = motion.userAcceleration
                self.userAccelG = sqrt(ua.x * ua.x + ua.y * ua.y + ua.z * ua.z)
            }
        }
    }

    func stop() {
        locationManager.stopUpdatingLocation()
        locationManager.stopUpdatingHeading()
        altimeter.stopRelativeAltitudeUpdates()
        motionManager.stopDeviceMotionUpdates()
    }

    func resetAltitudeFusion() {
        baseGpsAltitude = nil
        baseRelativeAltitude = relativeAltitude
        altitudeFused = nil
    }

    private func recalcFusedAltitude() {
        guard let baseGps = baseGpsAltitude,
              let baseRel = baseRelativeAltitude,
              let rel = relativeAltitude else {
            altitudeFused = nil
            return
        }
        altitudeFused = baseGps + (rel - baseRel)
    }

    // MARK: - Metadata snapshot

    func makeMetadata() -> [String: Any] {
        var meta: [String: Any] = [:]
        meta["timestamp"] = ISO8601DateFormatter().string(from: Date())

        var gps: [String: Any] = [:]
        if let v = latitude { gps["lat"] = v }
        if let v = longitude { gps["lon"] = v }
        if let v = altitudeGPS { gps["alt_gps_m"] = v }
        if let v = altitudeFused { gps["alt_fused_m"] = v }
        if let v = horizontalAccuracy { gps["h_acc_m"] = v }
        if let v = verticalAccuracy { gps["v_acc_m"] = v }
        meta["gps"] = gps

        var baro: [String: Any] = [:]
        if let v = pressureHPa { baro["pressure_hpa"] = v }
        if let v = relativeAltitude { baro["relative_alt_m"] = v }
        meta["baro"] = baro

        var compass: [String: Any] = [:]
        if let v = trueHeading { compass["true_heading_deg"] = v }
        if let v = magneticHeading { compass["magnetic_heading_deg"] = v }
        if let v = headingAccuracy { compass["heading_accuracy_deg"] = v }
        meta["compass"] = compass

        var motion: [String: Any] = [:]
        if let v = pitchDeg { motion["pitch_deg"] = v }
        if let v = rollDeg { motion["roll_deg"] = v }
        if let v = yawDeg { motion["yaw_deg"] = v }
        if let v = rotationRateDeg { motion["rotation_rate_deg_s"] = v }
        if let v = userAccelG { motion["user_accel_g"] = v }
        meta["motion"] = motion

        return meta
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        latitude = loc.coordinate.latitude
        longitude = loc.coordinate.longitude
        altitudeGPS = loc.altitude
        horizontalAccuracy = loc.horizontalAccuracy
        verticalAccuracy = loc.verticalAccuracy

        if baseGpsAltitude == nil,
           loc.verticalAccuracy > 0, loc.verticalAccuracy < 50,
           loc.horizontalAccuracy > 0, loc.horizontalAccuracy < 30 {
            baseGpsAltitude = loc.altitude
        }
        recalcFusedAltitude()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        magneticHeading = newHeading.magneticHeading
        trueHeading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : nil
        headingAccuracy = newHeading.headingAccuracy >= 0 ? newHeading.headingAccuracy : nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // logger.log("Location error: \(error.localizedDescription)")
    }
}