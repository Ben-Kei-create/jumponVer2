// JumpOn2App.swift
// JumpOn 2: Event Horizon
// The sequel nobody asked for, but the universe demanded.

import SwiftUI

@main
struct JumpOn2App: App {
    @StateObject private var gameState = GameState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gameState)
                .preferredColorScheme(.light)
        }
    }
}
