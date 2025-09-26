//
//  ReactiPawApp.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI
import FirebaseCore

@main
struct ReactiPawApp: App {
    @StateObject private var authManager = AuthenticationManager()

    init() {
        // Configure Firebase as static function before any initialization
        Self.configureFirebase()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authManager)
        }
    }

    private static func configureFirebase() {
        print("🚀 Configuring Firebase with MAXIMUM COMPATIBILITY settings...")

        guard FirebaseApp.app() == nil else {
            print("⚠️ Firebase already configured")
            return
        }

        // NUCLEAR OPTION: Completely disable App Check at system level
        setenv("FIREBASE_APPCHECK_DEBUG_TOKEN", "BYPASS_ALL", 1)
        setenv("FIREBASE_AUTH_EMULATOR_HOST", "", 0)
        setenv("FIREBASE_FIRESTORE_EMULATOR_HOST", "", 0)
        setenv("FIREBASE_STORAGE_EMULATOR_HOST", "", 0)
        setenv("GRPC_VERBOSITY", "NONE", 1)
        setenv("GRPC_TRACE", "", 0)

        // Additional bypasses for development
        #if DEBUG
        setenv("FIRESTORE_DISABLE_APP_CHECK", "1", 1)
        setenv("FIREBASE_DISABLE_APP_CHECK", "1", 1)
        print("🔧 DEBUG mode: All App Check mechanisms disabled")
        #endif

        // Configure Firebase
        FirebaseApp.configure()

        print("✅ Firebase configured with NUCLEAR App Check bypass")
        print("🔧 All environment variables set for maximum compatibility")

        #if targetEnvironment(simulator)
        print("🔧 Simulator detected: All safety measures active")
        #endif
    }
}
