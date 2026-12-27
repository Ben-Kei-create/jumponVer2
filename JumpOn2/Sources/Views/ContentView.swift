// ContentView.swift
// JumpOn 2: Event Horizon
//
// The root view. Routes between Title, Game, Lab, and Victory screens.
// Clinically white. Brutally minimal. Oddly satisfying.

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var state: GameState
    @EnvironmentObject var milestones: MilestoneManager

    var body: some View {
        ZStack {
            switch state.mode {
            case .title:
                TitleView()
                    .transition(.opacity)

            case .playing, .paused:
                GamePlayView()
                    .transition(.opacity)

            case .lab:
                LabView()
                    .transition(.move(edge: .bottom))

            case .gameOver:
                // Stickmen are immortal. This screen is a formality.
                GameOverView()
                    .transition(.opacity)

            case .victory:
                VictoryView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: state.mode)
        .onChange(of: state.progressEpoch) { _, _ in
            milestones.resetUnlockedMilestones()
        }
    }
}

// MARK: - Title View

struct TitleView: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                // Title
                VStack(spacing: 8) {
                    Text("JUMPON 2")
                        .font(.system(size: 48, weight: .ultraLight, design: .monospaced))
                        .tracking(12)

                    Text("EVENT HORIZON")
                        .font(.system(size: 14, weight: .light, design: .monospaced))
                        .tracking(8)
                        .foregroundColor(.gray)
                }

                // Minimalist stickman preview
                Canvas { context, size in
                    let cx = size.width / 2
                    let cy = size.height / 2

                    var path = Path()
                    // Head
                    path.addEllipse(in: CGRect(x: cx - 8, y: cy - 30, width: 16, height: 16))
                    // Body
                    path.move(to: CGPoint(x: cx, y: cy - 14))
                    path.addLine(to: CGPoint(x: cx, y: cy + 12))
                    // Arms
                    path.move(to: CGPoint(x: cx, y: cy - 5))
                    path.addLine(to: CGPoint(x: cx - 15, y: cy + 5))
                    path.move(to: CGPoint(x: cx, y: cy - 5))
                    path.addLine(to: CGPoint(x: cx + 15, y: cy + 5))
                    // Legs
                    path.move(to: CGPoint(x: cx, y: cy + 12))
                    path.addLine(to: CGPoint(x: cx - 10, y: cy + 30))
                    path.move(to: CGPoint(x: cx, y: cy + 12))
                    path.addLine(to: CGPoint(x: cx + 10, y: cy + 30))

                    context.stroke(path, with: .color(.black), lineWidth: 1.5)
                }
                .frame(width: 100, height: 80)

                // Distance label
                Text("0 m → 13,800,000,000 ly")
                    .font(.system(size: 11, weight: .light, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))

                if state.bestAltitude > 0 {
                    Text("BEST  \(state.bestAltitudeDisplay)")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(.gray)
                }

                Spacer()

                // Start button
                Button(action: { state.dispatch(.startGame) }) {
                    Text("TAP TO BEGIN")
                        .font(.system(size: 16, weight: .medium, design: .monospaced))
                        .tracking(4)
                        .foregroundColor(.black)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 2)
                                .stroke(Color.black, lineWidth: 1)
                        )
                }

                Spacer().frame(height: 80)
            }
        }
    }
}

// MARK: - Game Play View

struct GamePlayView: View {
    @EnvironmentObject var state: GameState
    @EnvironmentObject var milestones: MilestoneManager

    var body: some View {
        ZStack {
            // Game canvas (full screen tap target)
            GameCanvas()
                .ignoresSafeArea()
                .onTapGesture {
                    if state.mode == .playing {
                        state.dispatch(.tap)
                    }
                }

            // HUD overlay
            VStack {
                GameHUD()
                Spacer()
            }

            // Milestone popup
            if milestones.showMilestonePopup, let milestone = milestones.latestMilestone {
                MilestonePopup(milestone: milestone)
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .opacity
                    ))
            }

            // Tap quality feedback
            if state.showTapFeedback {
                TapFeedbackView(quality: state.lastTapQuality)
                    .transition(.scale.combined(with: .opacity))
            }

            // Pause overlay
            if state.mode == .paused {
                PauseOverlay()
            }
        }
        .animation(.easeOut(duration: 0.2), value: state.showTapFeedback)
        .animation(.spring(), value: milestones.showMilestonePopup)
        .onChange(of: state.altitude) { _, newAlt in
            milestones.checkMilestone(altitude: newAlt)
        }
        .onAppear {
            // Play stretch haptics when on trampoline
            // (handled in state updates)
        }
    }
}

// MARK: - Game HUD

struct GameHUD: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        HStack(alignment: .top) {
            // Left: Altitude & velocity
            VStack(alignment: .leading, spacing: 4) {
                Text(state.altitudeDisplay)
                    .font(.system(size: 24, weight: .light, design: .monospaced))

                Text(state.velocityDisplay)
                    .font(.system(size: 12, weight: .light, design: .monospaced))
                    .foregroundColor(hudTextColor.opacity(0.6))

                if state.lorentzFactor > 1.01 {
                    Text("γ = \(String(format: "%.3f", state.lorentzFactor))")
                        .font(.system(size: 10, weight: .light, design: .monospaced))
                        .foregroundColor(.red.opacity(0.7))
                }
            }

            Spacer()

            // Right: Phase & controls
            VStack(alignment: .trailing, spacing: 8) {
                Text(state.phaseDisplay)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(2)

                // Dark matter count
                HStack(spacing: 4) {
                    Image(systemName: "atom")
                        .font(.system(size: 10))
                    Text("\(state.stats.currentDarkMatter)")
                        .font(.system(size: 12, weight: .light, design: .monospaced))
                }
                .foregroundColor(hudTextColor.opacity(0.7))

                HStack(spacing: 12) {
                    // Lab button
                    Button(action: { state.dispatch(.openLab) }) {
                        Image(systemName: "flask")
                            .font(.system(size: 16))
                            .foregroundColor(hudTextColor)
                    }

                    // Pause button
                    Button(action: { state.dispatch(.pause) }) {
                        Image(systemName: "pause")
                            .font(.system(size: 16))
                            .foregroundColor(hudTextColor)
                    }
                }
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 60)
    }

    private var hudTextColor: Color {
        Color(white: state.currentPhase.strokeWhiteness)
    }
}

// MARK: - Tap Feedback

struct TapFeedbackView: View {
    let quality: Double

    var body: some View {
        VStack(spacing: 4) {
            Text(feedbackText)
                .font(.system(size: 20, weight: .bold, design: .monospaced))

            if quality >= 0.95 {
                Text("PERFECT")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .tracking(4)
                    .foregroundColor(.red)
            }
        }
        .foregroundColor(.black)
    }

    private var feedbackText: String {
        switch quality {
        case 0.95...:   return "SNAP!"
        case 0.8..<0.95: return "GOOD"
        case 0.5..<0.8:  return "OK"
        default:          return "WEAK"
        }
    }
}

// MARK: - Milestone Popup

struct MilestonePopup: View {
    let milestone: Milestone

    var body: some View {
        VStack(spacing: 8) {
            Text(milestone.title)
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .tracking(2)

            Text(milestone.surreal_comment)
                .font(.system(size: 11, weight: .light, design: .monospaced))
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)
                .padding(.horizontal, 20)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 24)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white.opacity(0.95))
                .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        )
        .padding(.top, 140)
    }
}

// MARK: - Pause Overlay

struct PauseOverlay: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        ZStack {
            Color.white.opacity(0.9).ignoresSafeArea()

            VStack(spacing: 30) {
                Text("PAUSED")
                    .font(.system(size: 24, weight: .ultraLight, design: .monospaced))
                    .tracking(8)

                VStack(spacing: 8) {
                    Text("Altitude: \(state.altitudeDisplay)")
                    Text("Jumps: \(state.stats.totalJumps)")
                    Text("Perfect: \(state.stats.perfectJumps)")
                    Text("Dark Matter: \(state.stats.currentDarkMatter)")
                }
                .font(.system(size: 12, weight: .light, design: .monospaced))
                .foregroundColor(.gray)

                HStack(spacing: 20) {
                    Button("RESUME") { state.dispatch(.resume) }
                    Button("QUIT") { state.dispatch(.reset) }
                }
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundColor(.black)
            }
        }
    }
}

// MARK: - Death Certificate (Shareable Game Over)

struct GameOverView: View {
    @EnvironmentObject var state: GameState
    @State private var showShareSheet = false

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer().frame(height: 80)

                // Death certificate card
                deathCertificateCard
                    .padding(.horizontal, 30)

                Spacer().frame(height: 30)

                // Share button
                Button(action: { showShareSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14))
                        Text("SHARE DEATH CERTIFICATE")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .tracking(2)
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Color.black, lineWidth: 1)
                    )
                }

                Spacer().frame(height: 16)

                Button("TRY AGAIN") { state.dispatch(.reset) }
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.gray)

                Spacer()
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [deathCertificateText])
        }
    }

    // The certificate itself
    private var deathCertificateCard: some View {
        VStack(spacing: 16) {
            // Header
            Text("DEATH CERTIFICATE")
                .font(.system(size: 18, weight: .ultraLight, design: .monospaced))
                .tracking(6)

            Rectangle()
                .fill(Color.black)
                .frame(height: 0.5)
                .padding(.horizontal, 20)

            // Patient info
            VStack(spacing: 8) {
                certificateRow(label: "PATIENT", value: "Stickman (70kg)")
                certificateRow(label: "SPECIES", value: "Line Drawing")
                certificateRow(label: "ALTITUDE", value: state.altitudeDisplay)
                certificateRow(label: "VELOCITY", value: state.velocityDisplay)
                certificateRow(label: "PHASE", value: state.phaseDisplay)
            }

            Rectangle()
                .fill(Color.black.opacity(0.3))
                .frame(height: 0.5)
                .padding(.horizontal, 20)

            // Cause of death
            VStack(spacing: 6) {
                Text("CAUSE OF DEATH")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .tracking(3)
                    .foregroundColor(.gray)

                Text(causeOfDeath)
                    .font(.system(size: 13, weight: .light, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }

            Rectangle()
                .fill(Color.black.opacity(0.3))
                .frame(height: 0.5)
                .padding(.horizontal, 20)

            // Stats
            VStack(spacing: 4) {
                certificateRow(label: "JUMPS", value: "\(state.stats.totalJumps)")
                certificateRow(label: "PERFECT", value: "\(state.stats.perfectJumps)")
                certificateRow(label: "LORENTZ", value: String(format: "γ = %.3f", state.lorentzFactor))
            }

            Spacer().frame(height: 8)

            // Footer
            Text("JumpOn 2: Event Horizon")
                .font(.system(size: 8, weight: .light, design: .monospaced))
                .foregroundColor(.gray.opacity(0.5))
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.black, lineWidth: 1)
        )
    }

    private func certificateRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .tracking(2)
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .light, design: .monospaced))
        }
        .padding(.horizontal, 20)
    }

    // Scientifically accurate cause of death based on altitude/phase
    private var causeOfDeath: String {
        let alt = state.altitude
        let v = abs(state.velocity)
        let c = PhysicsConstants.speedOfLight

        if v > c * 0.9 {
            return "Spaghettification due to tidal forces.\nVertical elongation exceeded structural integrity of line segments."
        } else if alt > 1e20 {
            return "Heat death of patience.\nThe void consumed all remaining motivation."
        } else if alt > 1e11 {
            return "Solar radiation exposure.\nUV index: undefined. SPF required: also undefined."
        } else if alt > 100_000 {
            return "Explosive decompression.\nInternal pressure: 1 atm. External: 0. Math is cruel."
        } else if alt > 10_000 {
            return "Hypoxia at \(state.altitudeDisplay).\nBrain requires oxygen. Stickmen lack brains. Death still occurred."
        } else {
            return "Impact with ground at \(state.velocityDisplay).\nNewton's third law remains undefeated."
        }
    }

    private var deathCertificateText: String {
        """
        DEATH CERTIFICATE
        Patient: Stickman (70kg)
        Altitude: \(state.altitudeDisplay)
        Velocity: \(state.velocityDisplay)
        Cause: \(causeOfDeath.replacingOccurrences(of: "\n", with: " "))
        Jumps: \(state.stats.totalJumps) | Perfect: \(state.stats.perfectJumps)
        — JumpOn 2: Event Horizon
        """
    }
}

// MARK: - Share Sheet (UIKit Bridge)

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Victory View

struct VictoryView: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 30) {
                Spacer()

                Text("EVENT HORIZON")
                    .font(.system(size: 28, weight: .ultraLight, design: .monospaced))
                    .tracking(8)
                    .foregroundColor(.white)

                Text("13,800,000,000 light-years")
                    .font(.system(size: 14, weight: .light, design: .monospaced))
                    .foregroundColor(.white.opacity(0.5))

                Spacer().frame(height: 40)

                Text("You reached the edge of the observable universe.")
                    .font(.system(size: 12, weight: .light, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))

                Text("Beyond this, light hasn't had time to reach us\nsince the Big Bang.")
                    .font(.system(size: 11, weight: .light, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .multilineTextAlignment(.center)

                Spacer().frame(height: 20)

                Text("The universe was the trampoline all along.")
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.8))
                    .italic()

                Spacer()

                VStack(spacing: 8) {
                    Text("Total Jumps: \(state.stats.totalJumps)")
                    Text("Perfect Jumps: \(state.stats.perfectJumps)")
                    Text("Dark Matter Collected: \(state.stats.totalDarkMatter)")
                    Text("Mutations Applied: \(state.activeMutations.count)")
                }
                .font(.system(size: 11, weight: .light, design: .monospaced))
                .foregroundColor(.white.opacity(0.5))

                Button("COLLAPSE UNIVERSE") { state.dispatch(.reset) }
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)
                    .padding()
                    .overlay(
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    )

                Spacer().frame(height: 60)
            }
        }
    }
}
