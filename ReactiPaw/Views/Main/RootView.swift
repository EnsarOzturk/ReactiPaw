//
//  RootView.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @StateObject private var dogProfileManager = DogProfileManager()
    @StateObject private var offlineManager = OfflineProfileManager()

    // Force reset for fresh start - always start with onboarding
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var isInitialized = false

    var body: some View {
        Group {
            if !isInitialized {
                // Loading screen while initializing
                VStack {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.pink)
                    Text("ReactiPaw")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    ProgressView()
                        .padding(.top)
                }
            }
            else if !hasCompletedOnboarding {
                // 1. ONBOARDING FIRST
                OnboardingView()
            }
            else if !authManager.isAuthenticated {
                // 2. AUTHENTICATION
                AuthenticationView()
            }
            else if !isUserProfileCompleted() {
                // 3. USER PROFILE SETUP
                UserProfileSetupView()
            }
            else if dogProfileManager.userDogs.isEmpty {
                // 4. DOG PROFILE SETUP
                DogProfileSetupView()
                    .environmentObject(dogProfileManager)
            }
            else {
                // 5. MAIN APP
                MainTabView()
                    .environmentObject(dogProfileManager)
            }
        }
        .task {
            // Initialize app state
            await initializeApp()
        }
        .onChange(of: authManager.isAuthenticated) { isAuth in
            if isAuth {
                Task {
                    await authManager.fetchCurrentUser()
                    if authManager.user?.isProfileCompleted == true {
                        await dogProfileManager.fetchUserDogs()
                    }
                }
            }
        }
        .onChange(of: authManager.user?.isProfileCompleted) { completed in
            if completed == true {
                Task {
                    await dogProfileManager.fetchUserDogs()
                }
            }
        }
    }

    private func initializeApp() async {
        print("🚀 ReactiPaw: Initializing app...")

        // Small delay to show splash
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second

        // Check if user is already authenticated
        if authManager.isAuthenticated {
            print("🔄 User already authenticated, fetching data...")
            await authManager.fetchCurrentUser()

            if authManager.user?.isProfileCompleted == true {
                await dogProfileManager.fetchUserDogs()
            }
        }

        await MainActor.run {
            isInitialized = true
            print("✅ App initialized successfully")
            print("  - Onboarding completed: \(hasCompletedOnboarding)")
            print("  - User authenticated: \(authManager.isAuthenticated)")
            print("  - Profile completed: \(authManager.user?.isProfileCompleted ?? false)")
            print("  - Offline profile exists: \(offlineManager.hasOfflineProfile())")
        }
    }

    // MARK: - Helper Functions

    private func isUserProfileCompleted() -> Bool {
        // Check both Firebase user status AND offline profile
        let firebaseCompleted = authManager.user?.isProfileCompleted == true
        let offlineCompleted = offlineManager.hasOfflineProfile()

        print("🔍 Profile completion check:")
        print("  - Firebase completed: \(firebaseCompleted)")
        print("  - Offline completed: \(offlineCompleted)")

        return firebaseCompleted || offlineCompleted
    }
}