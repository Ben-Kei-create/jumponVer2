// HapticsManager.swift
// JumpOn 2: Event Horizon
//
// Custom haptic patterns using CoreHaptics.
// The "Stretch": a growing low-frequency hum as the trampoline sinks.
// The "Release": a sharp transient crack when the stickman launches.
// The "Perfect": screen-shaking intensity reserved for flawless timing.

import CoreHaptics
import UIKit

final class HapticsManager {
    private var engine: CHHapticEngine?
    private var stretchPlayer: CHHapticAdvancedPatternPlayer?
    private var isEngineReady = false

    // MARK: - Engine Lifecycle

    func prepareEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }

        do {
            engine = try CHHapticEngine()
            engine?.playsHapticsOnly = true

            engine?.stoppedHandler = { [weak self] reason in
                self?.isEngineReady = false
            }

            engine?.resetHandler = { [weak self] in
                do {
                    try self?.engine?.start()
                    self?.isEngineReady = true
                } catch {
                    self?.isEngineReady = false
                }
            }

            try engine?.start()
            isEngineReady = true
        } catch {
            isEngineReady = false
        }
    }

    // MARK: - The "Stretch" (Trampoline Sinking)

    /// A continuous, low-intensity haptic that grows as the trampoline
    /// bends further. Feels like rubber stretching under your thumb.
    func playStretch(intensity: Float) {
        guard isEngineReady, let engine = engine else { return }

        let clampedIntensity = min(max(intensity, 0.0), 1.0)

        do {
            // Continuous low-frequency rumble
            let hapticIntensity = CHHapticEventParameter(
                parameterID: .hapticIntensity,
                value: clampedIntensity * 0.4 // Keep it subtle
            )
            let sharpness = CHHapticEventParameter(
                parameterID: .hapticSharpness,
                value: 0.1 // Very dull, bassy
            )

            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [hapticIntensity, sharpness],
                relativeTime: 0,
                duration: 0.05 // Short pulse, called repeatedly
            )

            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Haptic failure is non-fatal. The stickman doesn't care.
        }
    }

    // MARK: - The "Release" (Launch)

    /// A sharp, high-intensity transient. The snap of a rubber band.
    /// The crack of a whip. The sound of physics being violated.
    func playRelease() {
        guard isEngineReady, let engine = engine else { return }

        do {
            // Sharp transient hit
            let sharpHit = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                ],
                relativeTime: 0
            )

            // Follow-up rumble (the aftershock)
            let aftershock = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                ],
                relativeTime: 0.02,
                duration: 0.15
            )

            // Fade-out rumble
            let fadeOut = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.2),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                ],
                relativeTime: 0.17,
                duration: 0.1
            )

            let pattern = try CHHapticPattern(events: [sharpHit, aftershock, fadeOut], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Still non-fatal. Vibration is optional. Physics is not.
        }
    }

    // MARK: - The "Perfect" (God-Tier Tap)

    /// Reserved for the rarest of taps. A double-transient with a
    /// resonant decay. The user's finger will remember this.
    func playPerfect() {
        guard isEngineReady, let engine = engine else { return }

        do {
            let events: [CHHapticEvent] = [
                // First hit — the contact
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                    ],
                    relativeTime: 0
                ),
                // Brief silence (10ms) — the "hold"
                // Second hit — the RELEASE
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                    ],
                    relativeTime: 0.03
                ),
                // Deep resonant decay
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                    ],
                    relativeTime: 0.05,
                    duration: 0.25
                ),
                // Final whisper
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.1),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.05)
                    ],
                    relativeTime: 0.30,
                    duration: 0.15
                )
            ]

            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // At this point, if haptics fail, the user has bigger problems.
        }
    }

    // MARK: - The "Landing" (Touching the Trampoline)

    /// A soft thud when the stickman first contacts the trampoline.
    func playLanding() {
        guard isEngineReady, let engine = engine else { return }

        do {
            let thud = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                ],
                relativeTime: 0
            )

            let pattern = try CHHapticPattern(events: [thud], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }

    // MARK: - Stop

    func stopAll() {
        try? stretchPlayer?.stop(atTime: CHHapticTimeImmediate)
        stretchPlayer = nil
    }
}
