import SwiftUI

/// Renders the customizable in-app Privacy Display overlay across any view inside
/// this app. Hit-testing is disabled so underlying browsers, PDFs, and notes remain
/// fully interactive.
struct PrivacyOverlayView: View {
    let config: PrivacyConfiguration
    let effectiveIntensity: Double
    let effectiveDimming: Double
    var isShoulderShieldActive: Bool = false
    var detectedFaceCount: Int = 0
    var onDismissShield: (() -> Void)? = nil

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let strength = max(0, min(1, effectiveIntensity))
            let alpha = max(0, min(1, config.opacity * strength))

            ZStack {
                if config.isEnabled && (strength > 0.001 || effectiveDimming > 0.001) {
                    // 1. Global subtle dimming layer (simulates brightness drop).
                    Color.black
                        .opacity(effectiveDimming * 0.72)

                    // 2. Orientation + Shape Privacy Pattern Layer.
                    switch config.shape {
                    case .gradientBand:
                        gradientBandLayer(size: size, alpha: alpha)
                    case .microLouvers:
                        ZStack {
                            gradientBandLayer(size: size, alpha: alpha * 0.58)
                            microLouversLayer(size: size, alpha: alpha)
                        }
                    case .vignette:
                        vignetteLayer(size: size, alpha: alpha)
                    case .focusWindow:
                        focusWindowLayer(size: size, alpha: alpha)
                    }
                }

                if isShoulderShieldActive {
                    ShoulderSurfingShieldOverlay(
                        faceCount: detectedFaceCount,
                        onDismiss: onDismissShield
                    )
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            .animation(.easeOut(duration: 0.22), value: config.isEnabled)
            .animation(.easeOut(duration: 0.14), value: config.orientation)
            .animation(.easeOut(duration: 0.14), value: config.shape)
            .animation(.easeInOut(duration: 0.2), value: isShoulderShieldActive)
        }
        .allowsHitTesting(isShoulderShieldActive && onDismissShield != nil)
        .accessibilityHidden(!isShoulderShieldActive)
    }

    // MARK: - Gradient Band (All 5 Orientations)

    @ViewBuilder
    private func gradientBandLayer(size: CGSize, alpha: Double) -> some View {
        let feather = max(0.05, config.gradientSoftness) * 0.42
        let cover = max(0.15, min(1.0, config.widthFactor))
        let pos = max(0.0, min(1.0, config.position))

        switch config.orientation {
        case .leftSide:
            let edge = min(0.95, cover * (0.45 + pos * 0.75))
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(alpha), location: 0.0),
                    .init(color: .black.opacity(alpha * 0.92), location: max(0, edge - feather)),
                    .init(color: .black.opacity(0.0), location: min(1.0, edge + feather))
                ],
                startPoint: .leading,
                endPoint: .trailing
            )

        case .rightSide:
            let edge = min(0.95, cover * (0.45 + (1.0 - pos) * 0.75))
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(alpha), location: 0.0),
                    .init(color: .black.opacity(alpha * 0.92), location: max(0, edge - feather)),
                    .init(color: .black.opacity(0.0), location: min(1.0, edge + feather))
                ],
                startPoint: .trailing,
                endPoint: .leading
            )

        case .bothSides:
            let clearHalf = max(0.06, (1.0 - cover) * 0.5)
            let center = min(max(pos, 0.15), 0.85)
            let leftSolid = max(0.0, center - clearHalf - feather)
            let leftClear = max(0.0, center - clearHalf)
            let rightClear = min(1.0, center + clearHalf)
            let rightSolid = min(1.0, center + clearHalf + feather)

            LinearGradient(
                stops: [
                    .init(color: .black.opacity(alpha), location: 0.0),
                    .init(color: .black.opacity(alpha * 0.95), location: leftSolid),
                    .init(color: .black.opacity(0.0), location: leftClear),
                    .init(color: .black.opacity(0.0), location: rightClear),
                    .init(color: .black.opacity(alpha * 0.95), location: rightSolid),
                    .init(color: .black.opacity(alpha), location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )

        case .vertical:
            let clearHalf = max(0.08, (1.0 - cover) * 0.5)
            let center = min(max(pos, 0.15), 0.85)
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(alpha), location: 0.0),
                    .init(color: .black.opacity(alpha * 0.94), location: max(0.0, center - clearHalf - feather)),
                    .init(color: .black.opacity(0.0), location: max(0.0, center - clearHalf)),
                    .init(color: .black.opacity(0.0), location: min(1.0, center + clearHalf)),
                    .init(color: .black.opacity(alpha * 0.94), location: min(1.0, center + clearHalf + feather)),
                    .init(color: .black.opacity(alpha), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

        case .horizontal:
            let halfBand = max(0.08, cover * 0.5)
            let center = min(max(pos, 0.05), 0.95)
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.0), location: max(0.0, center - halfBand - feather)),
                    .init(color: .black.opacity(alpha), location: max(0.0, center - halfBand)),
                    .init(color: .black.opacity(alpha), location: min(1.0, center + halfBand)),
                    .init(color: .black.opacity(0.0), location: min(1.0, center + halfBand + feather))
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    // MARK: - Micro-Louvers Pattern (Canvas for crisp, low-overhead rendering)

    private func microLouversLayer(size: CGSize, alpha: Double) -> some View {
        Canvas { context, canvasSize in
            let spacing = max(3.5, 6.0 / max(0.55, config.sizeScale))
            let lineWidth = max(1.4, spacing * (0.34 + effectiveIntensity * 0.3))
            let color = Color.black.opacity(min(0.88, alpha * 0.78))
            var path = Path()

            switch config.orientation {
            case .vertical, .leftSide, .rightSide, .bothSides:
                var x: CGFloat = 0
                while x <= canvasSize.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: canvasSize.height))
                    x += spacing
                }
            case .horizontal:
                var y: CGFloat = 0
                while y <= canvasSize.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: canvasSize.width, y: y))
                    y += spacing
                }
            }

            context.stroke(path, with: .color(color), lineWidth: lineWidth)
        }
    }

    // MARK: - Edge Vignette

    private func vignetteLayer(size: CGSize, alpha: Double) -> some View {
        let base = max(size.width, size.height)
        let center: UnitPoint = {
            switch config.orientation {
            case .leftSide: return UnitPoint(x: 0.78, y: config.position)
            case .rightSide: return UnitPoint(x: 0.22, y: config.position)
            case .horizontal: return UnitPoint(x: 0.5, y: config.position)
            case .vertical, .bothSides: return UnitPoint(x: config.position, y: 0.5)
            }
        }()

        let startRadius = max(24, base * 0.14 * config.sizeScale * (1.25 - config.widthFactor * 0.65))
        let endRadius = max(startRadius + 40, base * (0.58 + config.gradientSoftness * 0.38) * config.sizeScale)

        return RadialGradient(
            gradient: Gradient(colors: [
                .black.opacity(0.0),
                .black.opacity(alpha * 0.55),
                .black.opacity(alpha)
            ]),
            center: center,
            startRadius: startRadius,
            endRadius: endRadius
        )
    }

    // MARK: - Reading Slot / Focus Window

    private func focusWindowLayer(size: CGSize, alpha: Double) -> some View {
        let pos = max(0.08, min(0.92, config.position))
        let feather = max(0.0, config.gradientSoftness) * 28.0

        return ZStack {
            Color.black.opacity(alpha)

            Group {
                switch config.orientation {
                case .horizontal:
                    let slotHeight = max(48, size.height * 0.28 * config.sizeScale * (1.15 - config.widthFactor * 0.45))
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .frame(width: size.width * 0.96, height: slotHeight)
                        .position(x: size.width / 2, y: size.height * pos)

                case .vertical, .bothSides:
                    let slotWidth = max(64, size.width * 0.48 * config.sizeScale * (1.15 - config.widthFactor * 0.45))
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .frame(width: slotWidth, height: size.height * 0.92)
                        .position(x: size.width * pos, y: size.height / 2)

                case .leftSide:
                    let slotWidth = max(72, size.width * 0.56 * config.sizeScale * (1.15 - config.widthFactor * 0.45))
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .frame(width: slotWidth, height: size.height * 0.94)
                        .position(x: size.width - slotWidth / 2 - 8, y: size.height / 2)

                case .rightSide:
                    let slotWidth = max(72, size.width * 0.56 * config.sizeScale * (1.15 - config.widthFactor * 0.45))
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .frame(width: slotWidth, height: size.height * 0.94)
                        .position(x: slotWidth / 2 + 8, y: size.height / 2)
                }
            }
            .blur(radius: feather)
            .blendMode(.destinationOut)
        }
        .compositingGroup()
    }
}

private struct ShoulderSurfingShieldOverlay: View {
    let faceCount: Int
    var onDismiss: (() -> Void)?

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Color.black.opacity(0.68)

            VStack(spacing: 10) {
                Image(systemName: "person.2.slash.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(.white)

                Text("Extra Viewer Detected")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)

                Text("\(max(2, faceCount)) faces detected in view. Content is temporarily hidden.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.82))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                if let onDismiss {
                    Button {
                        onDismiss()
                    } label: {
                        Text("Reveal Temporarily")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(.white.opacity(0.18), in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 4)
                }
            }
        }
    }
}
