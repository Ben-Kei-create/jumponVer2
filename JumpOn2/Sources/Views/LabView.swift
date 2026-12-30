// LabView.swift
// JumpOn 2: Event Horizon
//
// The Lab: where Dark Matter is spent to mutate a stickman
// beyond the boundaries of geometry and good taste.
// Each mutation is "scientifically justified" in the loosest possible sense.

import SwiftUI

struct LabView: View {
    @EnvironmentObject var state: GameState
    @State private var showResetConfirm = false

    private var availableMutations: [Mutation] {
        MutationCatalog.available(forMaxAltitude: state.labUnlockAltitude)
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                labHeader

                // Mutation list
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(availableMutations) { mutation in
                            MutationCard(
                                mutation: mutation,
                                isActive: state.activeMutations.contains(where: { $0.id == mutation.id }),
                                canAfford: state.stats.currentDarkMatter >= mutation.cost,
                                onApply: {
                                    state.dispatch(.applyMutation(mutation))
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                }

                // Active mutations summary
                if !state.activeMutations.isEmpty {
                    activeMutationsSummary
                }

                // Close button
                Button(action: { state.dispatch(.closeLab) }) {
                    Text("RETURN TO JUMPING")
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .overlay(
                            Rectangle()
                                .stroke(Color.black.opacity(0.2), lineWidth: 1)
                        )
                }

                Button(action: { showResetConfirm = true }) {
                    Text("RESET PROGRESS")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(.gray)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
            }
        }
        .alert("Reset Progress?", isPresented: $showResetConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                state.dispatch(.resetProgress)
            }
        } message: {
            Text("Best altitude, milestones, Dark Matter, and Lab upgrades will be erased on this device.")
        }
    }

    private var labHeader: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("THE LAB")
                        .font(.system(size: 24, weight: .ultraLight, design: .monospaced))
                        .tracking(6)

                    Text("Mutation Research Division")
                        .font(.system(size: 10, weight: .light, design: .monospaced))
                        .foregroundColor(.gray)
                }

                Spacer()

                // Dark matter balance
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "atom")
                            .font(.system(size: 12))
                        Text("\(state.stats.currentDarkMatter)")
                            .font(.system(size: 18, weight: .light, design: .monospaced))
                    }
                    Text("DARK MATTER")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundColor(.gray)
                        .tracking(2)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)
            .padding(.bottom, 16)

            Divider()
        }
    }

    private var activeMutationsSummary: some View {
        VStack(spacing: 4) {
            Divider()
            HStack {
                Text("ACTIVE:")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundColor(.gray)
                    .tracking(2)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(state.activeMutations) { mutation in
                            HStack(spacing: 4) {
                                Image(systemName: mutation.iconSymbol)
                                    .font(.system(size: 10))
                                Text(mutation.name)
                                    .font(.system(size: 10, weight: .light, design: .monospaced))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 2)
                                    .stroke(Color.black.opacity(0.2), lineWidth: 0.5)
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
        }
    }
}

// MARK: - Mutation Card

struct MutationCard: View {
    let mutation: Mutation
    let isActive: Bool
    let canAfford: Bool
    let onApply: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Title row
            HStack {
                Image(systemName: mutation.iconSymbol)
                    .font(.system(size: 16))
                    .frame(width: 24)

                Text(mutation.name.uppercased())
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .tracking(2)

                Spacer()

                if isActive {
                    Text("ACTIVE")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(.green)
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "atom")
                            .font(.system(size: 10))
                        Text("\(mutation.cost)")
                            .font(.system(size: 12, weight: .light, design: .monospaced))
                    }
                    .foregroundColor(canAfford ? .black : .gray)
                }
            }

            // Description
            Text(mutation.description)
                .font(.system(size: 11, weight: .light, design: .monospaced))
                .foregroundColor(.black.opacity(0.7))

            // Scientific note (the mad science part)
            Text(mutation.scientificNote)
                .font(.system(size: 10, weight: .light, design: .monospaced))
                .foregroundColor(.gray)
                .italic()

            // Apply button
            if !isActive {
                Button(action: onApply) {
                    Text("APPLY MUTATION")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(canAfford ? .black : .gray)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 2)
                                .stroke(canAfford ? Color.black : Color.gray.opacity(0.3), lineWidth: 0.5)
                        )
                }
                .disabled(!canAfford)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(isActive ? Color.green.opacity(0.3) : Color.black.opacity(0.1), lineWidth: 1)
        )
    }
}
