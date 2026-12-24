import SwiftUI
import AVFoundation
import UIKit

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    var onTapDevicePoint: (CGPoint) -> Void

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.attach(session)

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        view.addGestureRecognizer(tap)
        context.coordinator.view = view
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        uiView.attach(session)
        context.coordinator.onTap = onTapDevicePoint
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onTap: onTapDevicePoint)
    }

    final class Coordinator: NSObject {
        weak var view: PreviewUIView?
        var onTap: (CGPoint) -> Void

        init(onTap: @escaping (CGPoint) -> Void) {
            self.onTap = onTap
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = view else { return }
            let point = gesture.location(in: view)
            let devicePoint = view.previewLayer.captureDevicePointConverted(fromLayerPoint: point)
            onTap(devicePoint)
            showMarker(at: point, in: view)
        }

        private func showMarker(at point: CGPoint, in view: UIView) {
            let size: CGFloat = 60
            let marker = UIView(frame: CGRect(
                x: point.x - size / 2,
                y: point.y - size / 2,
                width: size,
                height: size
            ))
            marker.layer.borderColor = UIColor.systemYellow.cgColor
            marker.layer.borderWidth = 2
            marker.layer.cornerRadius = 6
            marker.backgroundColor = .clear
            view.addSubview(marker)

            UIView.animate(withDuration: 0.8, delay: 0.4, options: [.curveEaseOut]) {
                marker.alpha = 0
            } completion: { _ in
                marker.removeFromSuperview()
            }
        }
    }
}

final class PreviewUIView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    func attach(_ session: AVCaptureSession) {
        backgroundColor = .black
        if previewLayer.session !== session {
            previewLayer.session = session
        }
        previewLayer.videoGravity = .resizeAspectFill
    }
}