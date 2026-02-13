// GameCanvas.swift
// JumpOn 2: Event Horizon
//
// All rendering via SwiftUI Canvas. No SpriteKit. No images.
// Everything is math, lines, and existential dread.
// The stickman is drawn procedurally. Its limbs flail based on velocity.
// The trampoline bends with Bézier curves driven by spring physics.

import SwiftUI

// MARK: - GameCanvas

struct GameCanvas: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        Canvas { context, size in
            let phase = state.currentPhase

            // Background
            drawBackground(context: context, size: size, phase: phase)

            // Stars (visible in space and beyond)
            if phase != .ground && phase != .atmosphere {
                drawStars(context: context, size: size, phase: phase)
            }

            // Ground line (only visible at low altitudes)
            if state.altitude < 1000 {
                drawGround(context: context, size: size, phase: phase)
            }

            // Trampoline
            drawTrampoline(context: context, size: size, phase: phase)

            // Stickman
            drawStickman(context: context, size: size, phase: phase)

            // Altitude indicator line (left side)
            drawAltitudeBar(context: context, size: size)

            // Phase indicator particles
            if phase == .eventHorizon {
                drawEventHorizonEffect(context: context, size: size)
            }
        }
        .modifier(ScreenShakeModifier(intensity: state.screenShakeIntensity))
        .colorInvert(state.invertColors)
    }

    // MARK: - Background

    private func drawBackground(context: GraphicsContext, size: CGSize, phase: WorldPhase) {
        let whiteness = phase.backgroundWhiteness
        let color = Color(white: whiteness)
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .color(color)
        )
    }

    // MARK: - Stars

    private func drawStars(context: GraphicsContext, size: CGSize, phase: WorldPhase) {
        // Deterministic star positions based on a seed
        let starCount = min(Int(50 + state.altitude / 1e12), 200)
        var rng = SeededRandomNumberGenerator(seed: 42)

        let strokeColor = Color(white: phase.strokeWhiteness)

        for _ in 0..<starCount {
            let x = CGFloat.random(in: 0..<size.width, using: &rng)
            let y = CGFloat.random(in: 0..<size.height, using: &rng)
            let radius = CGFloat.random(in: 0.5...2.0, using: &rng)

            var starPath = Path()
            starPath.addEllipse(in: CGRect(
                x: x - radius, y: y - radius,
                width: radius * 2, height: radius * 2
            ))
            context.fill(starPath, with: .color(strokeColor.opacity(0.6)))
        }
    }

    // MARK: - Ground

    private func drawGround(context: GraphicsContext, size: CGSize, phase: WorldPhase) {
        let groundY = trampolineBaseY(size: size) + 5
        let strokeColor = Color(white: phase.strokeWhiteness)

        var path = Path()
        path.move(to: CGPoint(x: 0, y: groundY))
        path.addLine(to: CGPoint(x: size.width, y: groundY))
        context.stroke(path, with: .color(strokeColor.opacity(0.3)), lineWidth: 1)
    }

    // MARK: - Trampoline

    private func drawTrampoline(context: GraphicsContext, size: CGSize, phase: WorldPhase) {
        let baseY = trampolineBaseY(size: size)
        let trampolineWidth: CGFloat = size.width * 0.4
        let startX = (size.width - trampolineWidth) / 2
        let endX = startX + trampolineWidth

        let strokeColor = Color(white: phase.strokeWhiteness)
        let depression = CGFloat(state.trampolineDepression) * 30 // Scale for screen

        // Trampoline surface (Bézier curve)
        var surfacePath = Path()
        surfacePath.move(to: CGPoint(x: startX, y: baseY))
        surfacePath.addQuadCurve(
            to: CGPoint(x: endX, y: baseY),
            control: CGPoint(x: size.width / 2, y: baseY + depression)
        )

        let lineWidth: CGFloat = state.isOnTrampoline ? 3.0 : 2.0
        context.stroke(surfacePath, with: .color(strokeColor), lineWidth: lineWidth)

        // Trampoline legs
        var legsPath = Path()
        // Left leg
        legsPath.move(to: CGPoint(x: startX, y: baseY))
        legsPath.addLine(to: CGPoint(x: startX + 10, y: baseY + 30))
        // Right leg
        legsPath.move(to: CGPoint(x: endX, y: baseY))
        legsPath.addLine(to: CGPoint(x: endX - 10, y: baseY + 30))

        context.stroke(legsPath, with: .color(strokeColor.opacity(0.5)), lineWidth: 1.5)

        // Tension indicator (glow when near perfect tap)
        if state.trampolineTension > 0.8 {
            let glowOpacity = (state.trampolineTension - 0.8) * 5.0 // 0 to 1 in the last 20%
            var glowPath = Path()
            glowPath.addQuadCurve(
                to: CGPoint(x: endX, y: baseY),
                control: CGPoint(x: size.width / 2, y: baseY + depression)
            )
            context.stroke(
                surfacePath,
                with: .color(.red.opacity(glowOpacity)),
                lineWidth: 4.0
            )
        }
    }

    // MARK: - Stickman

    private func drawStickman(context: GraphicsContext, size: CGSize, phase: WorldPhase) {
        let strokeColor = Color(white: phase.strokeWhiteness)

        // COORDINATE SYSTEM NOTE:
        // Physics: y-axis points UP (altitude increases upward, velocity > 0 = rising)
        // Canvas:  y-axis points DOWN (0,0 is top-left, y increases downward)
        // Therefore: screenVelocity = -physicsVelocity for visual effects
        let trampolineY = trampolineBaseY(size: size)
        let depression = CGFloat(state.trampolineDepression) * 30

        let bodyY: CGFloat
        if state.isOnTrampoline {
            // On trampoline: stickman sinks WITH the depression (canvas Y increases downward)
            bodyY = trampolineY + depression - 40
        } else {
            // In air: camera follows — stickman stays near center-upper screen
            // Slight vertical offset based on velocity direction for "feel"
            let velocityOffset = CGFloat(-state.velocity / 500.0).clamped(to: -20...20)
            bodyY = size.height * 0.4 + velocityOffset
        }

        let centerX = size.width / 2

        // Velocity-based limb offset (procedural flailing)
        // Physics velocity > 0 means rising; on screen, limbs should trail downward (positive canvas Y)
        let screenVelocity = -state.velocity // Invert for canvas coordinates
        let velocityNorm = CGFloat(screenVelocity / 100.0)
        let limbSwing = sin(CGFloat(state.altitude) * 0.1) * min(abs(velocityNorm), 15)

        // === SPAGHETTIFICATION ===
        // As velocity approaches c, tidal forces stretch the stickman vertically.
        // This is physically correct (gravitational tidal stretching near compact objects)
        // and visually hilarious (棒人間がビヨーンと伸びる).
        let c = PhysicsConstants.speedOfLight
        let speedRatio = min(abs(state.velocity) / c, 0.9999)
        let onsetThreshold = PhysicsConstants.spaghettificationOnset
        let stretchFactor: CGFloat
        if speedRatio > onsetThreshold {
            // Quadratic ramp from 1.0 to maxStretch
            let normalized = (speedRatio - onsetThreshold) / (1.0 - onsetThreshold)
            stretchFactor = CGFloat(1.0 + normalized * normalized * (PhysicsConstants.spaghettificationMaxStretch - 1.0))
        } else {
            stretchFactor = 1.0
        }

        // Horizontal squeeze (conservation of volume — as it stretches, it narrows)
        let squeezeFactor: CGFloat = 1.0 / sqrt(stretchFactor)

        // === RELATIVISTIC REDSHIFT ===
        // Color shifts from stroke color → red → deep red as speed increases
        let stickmanColor: Color
        if speedRatio > 0.5 {
            let redIntensity = (speedRatio - 0.5) / 0.5 // 0→1 over 0.5c to 1.0c
            stickmanColor = Color(
                red: Double(phase.strokeWhiteness) + redIntensity * (1.0 - Double(phase.strokeWhiteness)),
                green: Double(phase.strokeWhiteness) * (1.0 - redIntensity * 0.8),
                blue: Double(phase.strokeWhiteness) * (1.0 - redIntensity * 0.9)
            )
        } else {
            stickmanColor = strokeColor
        }

        // Check for aerodynamic head mutation
        let hasAeroHead = state.activeMutations.contains { $0.id == "aerodynamic_head" }

        // Spaghettified body dimensions
        let headSize: CGFloat = 20 * squeezeFactor
        let headHeight: CGFloat = 20 * stretchFactor
        let headY = bodyY - 15 * stretchFactor - headHeight
        let neckY = bodyY - 15 * stretchFactor
        let hipY = bodyY + 20 * stretchFactor
        let shoulderY = bodyY - 5 * stretchFactor
        let armLength: CGFloat = 20 * squeezeFactor
        let legSpread: CGFloat = 15 * squeezeFactor
        let legLength: CGFloat = 25 * stretchFactor

        // Head
        var headPath = Path()
        if hasAeroHead {
            // Cone-shaped head (aerodynamic mutation) — also stretches
            headPath.move(to: CGPoint(x: centerX, y: headY))
            headPath.addLine(to: CGPoint(x: centerX - 8 * squeezeFactor, y: neckY))
            headPath.addLine(to: CGPoint(x: centerX + 8 * squeezeFactor, y: neckY))
            headPath.closeSubpath()
        } else {
            // Head ellipse (stretches vertically with spaghettification)
            headPath.addEllipse(in: CGRect(
                x: centerX - headSize / 2, y: headY,
                width: headSize, height: headHeight
            ))
        }
        context.stroke(headPath, with: .color(stickmanColor), lineWidth: 2)

        // Spine
        var spinePath = Path()
        spinePath.move(to: CGPoint(x: centerX, y: neckY))
        spinePath.addLine(to: CGPoint(x: centerX, y: hipY))
        context.stroke(spinePath, with: .color(stickmanColor), lineWidth: 2)

        // Arms (flail based on velocity, squeezed horizontally)
        var armsPath = Path()
        // Left arm
        armsPath.move(to: CGPoint(x: centerX, y: shoulderY))
        armsPath.addLine(to: CGPoint(
            x: centerX - armLength - limbSwing * squeezeFactor,
            y: shoulderY + 10 * stretchFactor + abs(limbSwing) * 0.5
        ))
        // Right arm
        armsPath.move(to: CGPoint(x: centerX, y: shoulderY))
        armsPath.addLine(to: CGPoint(
            x: centerX + armLength + limbSwing * squeezeFactor,
            y: shoulderY + 10 * stretchFactor + abs(limbSwing) * 0.5
        ))
        context.stroke(armsPath, with: .color(stickmanColor), lineWidth: 2)

        // Legs (also spaghettified)
        var legsPath = Path()
        // Left leg
        legsPath.move(to: CGPoint(x: centerX, y: hipY))
        legsPath.addLine(to: CGPoint(
            x: centerX - legSpread + limbSwing * 0.5 * squeezeFactor,
            y: hipY + legLength
        ))
        // Right leg
        legsPath.move(to: CGPoint(x: centerX, y: hipY))
        legsPath.addLine(to: CGPoint(
            x: centerX + legSpread - limbSwing * 0.5 * squeezeFactor,
            y: hipY + legLength
        ))
        context.stroke(legsPath, with: .color(stickmanColor), lineWidth: 2)

        // === GLITCH NOISE (>0.9c) ===
        // Horizontal scan lines appear when approaching light speed
        if speedRatio > 0.9 {
            let glitchIntensity = (speedRatio - 0.9) / 0.1 // 0→1
            let glitchCount = Int(glitchIntensity * 8) + 1
            var rng = SeededRandomNumberGenerator(seed: UInt64(state.altitude * 100))

            for _ in 0..<glitchCount {
                let y = CGFloat.random(in: headY...hipY + legLength, using: &rng)
                let xOffset = CGFloat.random(in: -30...30, using: &rng) * CGFloat(glitchIntensity)
                var glitchLine = Path()
                glitchLine.move(to: CGPoint(x: centerX + xOffset - 15, y: y))
                glitchLine.addLine(to: CGPoint(x: centerX + xOffset + 15, y: y))
                context.stroke(
                    glitchLine,
                    with: .color(.cyan.opacity(glitchIntensity * 0.7)),
                    lineWidth: 1
                )
            }
        }

        // Velocity trail (when moving fast)
        // Trail appears BEHIND the stickman (opposite to direction of travel)
        // Rising (physics velocity > 0) → trail below (canvas Y+) → trailSign = +1
        // Falling (physics velocity < 0) → trail above (canvas Y-) → trailSign = -1
        if abs(state.velocity) > 50 {
            let trailLength = min(abs(velocityNorm) * 2, 100) * stretchFactor
            let trailSign: CGFloat = state.velocity > 0 ? 1 : -1

            for i in 0..<5 {
                let offset = CGFloat(i) * trailLength / 5.0 * trailSign
                let opacity = 1.0 - Double(i) / 5.0
                let anchorY = state.velocity > 0 ? hipY + legLength : headY
                var trailDot = Path()
                trailDot.addEllipse(in: CGRect(
                    x: centerX - 1,
                    y: anchorY + offset,
                    width: 2, height: 2
                ))
                context.fill(trailDot, with: .color(stickmanColor.opacity(opacity * 0.3)))
            }
        }
    }

    // MARK: - Altitude Bar

    private func drawAltitudeBar(context: GraphicsContext, size: CGSize) {
        let barX: CGFloat = 15
        let barTop: CGFloat = 60
        let barBottom: CGFloat = size.height - 60
        let barHeight = barBottom - barTop

        let phase = state.currentPhase
        let strokeColor = Color(white: phase.strokeWhiteness)

        // Bar track
        var trackPath = Path()
        trackPath.move(to: CGPoint(x: barX, y: barTop))
        trackPath.addLine(to: CGPoint(x: barX, y: barBottom))
        context.stroke(trackPath, with: .color(strokeColor.opacity(0.2)), lineWidth: 1)

        // Current position
        let scaler = LogarithmicScaler(screenMin: 0.0, screenMax: 1.0)
        let normalizedAlt = scaler.normalize(max(state.altitude, 1))
        let dotY = barBottom - (normalizedAlt * barHeight)

        var dotPath = Path()
        dotPath.addEllipse(in: CGRect(x: barX - 3, y: dotY - 3, width: 6, height: 6))
        context.fill(dotPath, with: .color(strokeColor))

        // Phase markers
        let phaseAltitudes: [(Double, String)] = [
            (100_000, "K"),     // Kármán line
            (3.844e8, "M"),     // Moon
            (1.496e11, "S"),    // Sun
            (4.014e16, "★"),    // Proxima Centauri
            (9.461e20, "G"),    // Galaxy edge
            (1.305e26, "∞")     // Event Horizon
        ]

        for (alt, label) in phaseAltitudes {
            let y = barBottom - (scaler.normalize(alt) * barHeight)
            var tickPath = Path()
            tickPath.move(to: CGPoint(x: barX - 5, y: y))
            tickPath.addLine(to: CGPoint(x: barX + 5, y: y))
            context.stroke(tickPath, with: .color(strokeColor.opacity(0.4)), lineWidth: 1)

            context.draw(
                Text(label).font(.system(size: 8, weight: .light, design: .monospaced))
                    .foregroundColor(Color(white: phase.strokeWhiteness)),
                at: CGPoint(x: barX + 14, y: y)
            )
        }
    }

    // MARK: - Event Horizon Effect

    private func drawEventHorizonEffect(context: GraphicsContext, size: CGSize) {
        // Concentric rings collapsing inward — visual representation of spacetime curvature
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let maxRadius = max(size.width, size.height) * 0.6

        for i in 0..<10 {
            let progress = Double(i) / 10.0
            let radius = maxRadius * (1.0 - progress)
            let opacity = progress * 0.3

            var ringPath = Path()
            ringPath.addEllipse(in: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
            context.stroke(
                ringPath,
                with: .color(.white.opacity(opacity)),
                lineWidth: 0.5
            )
        }
    }

    // MARK: - Helpers

    private func trampolineBaseY(size: CGSize) -> CGFloat {
        size.height * 0.75
    }
}

// MARK: - Color Invert Modifier

extension View {
    func colorInvert(_ active: Bool) -> some View {
        modifier(ConditionalColorInvert(active: active))
    }
}

struct ConditionalColorInvert: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        if active {
            content.colorInvert()
        } else {
            content
        }
    }
}

// MARK: - Screen Shake

struct ScreenShakeModifier: ViewModifier {
    let intensity: Double

    func body(content: Content) -> some View {
        content.offset(
            x: intensity > 0 ? CGFloat.random(in: -intensity * 10...intensity * 10) : 0,
            y: intensity > 0 ? CGFloat.random(in: -intensity * 10...intensity * 10) : 0
        )
    }
}

// MARK: - CGFloat Clamping

extension CGFloat {
    func clamped(to range: ClosedRange<CGFloat>) -> CGFloat {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - Seeded RNG (for deterministic star positions)

struct SeededRandomNumberGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        // xorshift64
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}
