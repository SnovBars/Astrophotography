import Foundation
import Combine
import AVFoundation

@MainActor
final class FocusManager: ObservableObject {

    @Published var focusModeText: String = "—"
    @Published var currentLensPosition: Float = 0.5
    @Published var manualLensPosition: Double = 0.5
    @Published var isManualAdjusting: Bool = false
    @Published var isLocked: Bool = false

    private var device: AVCaptureDevice?
    private var timer: Timer?
    private var lockWorkItem: DispatchWorkItem?
    private var lensApplyWorkItem: DispatchWorkItem?
    private var pendingLensPosition: Float?

    func attach(device: AVCaptureDevice) {
        self.device = device
        manualLensPosition = Double(device.lensPosition)
        refresh()
    }

    func startMonitoring() {
        stopMonitoring()
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refresh()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Focus actions

    func tapToFocus(devicePoint: CGPoint) {
        guard let device = device else { return }
        cancelPendingLock()
        isManualAdjusting = false

        do {
            try device.lockForConfiguration()
            device.isSubjectAreaChangeMonitoringEnabled = false

            if device.isFocusPointOfInterestSupported {
                device.focusPointOfInterest = devicePoint
            }
            if device.isFocusModeSupported(.autoFocus) {
                device.focusMode = .autoFocus
            }
            device.unlockForConfiguration()

            isLocked = false
            focusModeText = "autoFocus"
            scheduleAutoLock()
        } catch {
            // logger.log("tapToFocus error: \(error)")
        }
    }

    func lockCurrent(completion: (() -> Void)? = nil) {
        cancelPendingLock()
        guard let device = device else {
            completion?()
            return
        }

        do {
            try device.lockForConfiguration()
            device.isSubjectAreaChangeMonitoringEnabled = false
            if device.isFocusModeSupported(.locked) {
                device.focusMode = .locked
            }
            device.unlockForConfiguration()

            isLocked = true
            focusModeText = "locked"
            completion?()
        } catch {
            // logger.log("lockCurrent error: \(error)")
            completion?()
        }
    }

    func unlockAuto() {
        cancelPendingLock()
        guard let device = device else { return }

        do {
            try device.lockForConfiguration()
            device.isSubjectAreaChangeMonitoringEnabled = true
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            device.unlockForConfiguration()

            isLocked = false
            focusModeText = "continuousAuto"
        } catch {
            // logger.log("unlockAuto error: \(error)")
        }
    }

    func setLensPosition(_ pos: Float) {
        manualLensPosition = Double(pos)
        pendingLensPosition = pos

        lensApplyWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.applyPendingLensPosition()
            }
        }
        lensApplyWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03, execute: work)
    }

    func applyLensPositionImmediately() {
        lensApplyWorkItem?.cancel()
        applyPendingLensPosition()
    }

    private func applyPendingLensPosition() {
        let pos = pendingLensPosition ?? Float(manualLensPosition)
        pendingLensPosition = nil
        guard let device = device else { return }

        do {
            try device.lockForConfiguration()
            if device.isLockingFocusWithCustomLensPositionSupported {
                device.setFocusModeLocked(lensPosition: pos, completionHandler: nil)
                device.isSubjectAreaChangeMonitoringEnabled = false
                isLocked = true
                focusModeText = "locked (manual)"
            }
            device.unlockForConfiguration()
        } catch {
            // logger.log("setLensPosition error: \(error)")
        }
    }

    private func scheduleAutoLock() {
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.lockCurrent()
            }
        }
        lockWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
    }

    private func cancelPendingLock() {
        lockWorkItem?.cancel()
        lockWorkItem = nil
    }

    private func refresh() {
        guard let device = device else { return }
        currentLensPosition = device.lensPosition

        if !isManualAdjusting {
            manualLensPosition = Double(device.lensPosition)
        }

        switch device.focusMode {
        case .locked: focusModeText = "locked"
        case .autoFocus: focusModeText = "autoFocus"
        case .continuousAutoFocus: focusModeText = "continuousAuto"
        @unknown default: focusModeText = "unknown"
        }
        isLocked = (device.focusMode == .locked)
    }
}