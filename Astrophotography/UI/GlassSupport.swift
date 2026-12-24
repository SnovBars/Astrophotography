import SwiftUI

// MARK: - Liquid Glass Surface

struct GlassSurfaceModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var tint: Color? = nil
    var interactive: Bool = false

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    glassStyle,
                    in: .rect(cornerRadius: cornerRadius)
                )
        } else {
            content
                .background(
                    .ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.15), lineWidth: 1)
                )
        }
    }

    @available(iOS 26.0, *)
    private var glassStyle: Glass {
        var g = Glass.regular
        if let tint {
            g = g.tint(tint)
        }
        if interactive {
            g = g.interactive()
        }
        return g
    }
}

extension View {
    /// Применяет Liquid Glass (iOS 26+) или fallback-материал.
    func glassSurface(
        cornerRadius: CGFloat = 16,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        modifier(GlassSurfaceModifier(
            cornerRadius: cornerRadius,
            tint: tint,
            interactive: interactive
        ))
    }

    /// Фон для больших панелей: стекло, но без интерактива.
    func glassPanel(cornerRadius: CGFloat = 24) -> some View {
        glassSurface(cornerRadius: cornerRadius, interactive: false)
    }
}