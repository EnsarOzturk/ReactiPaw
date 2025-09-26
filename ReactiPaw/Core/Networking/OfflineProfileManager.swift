//
//  OfflineProfileManager.swift
//  ReactiPaw
//
//  Created by Claude on 22.09.2025.
//

import Foundation
import SwiftUI

class OfflineProfileManager: ObservableObject {
    @Published var isLoading = false
    @Published var profileCompleted = false

    private let userDefaults = UserDefaults.standard

    // MARK: - Offline Profile Storage

    func saveProfileOffline(
        bio: String,
        city: String,
        dateOfBirth: Date,
        profileImageURL: String?
    ) async -> Bool {

        print("💾 Saving profile offline...")

        await MainActor.run {
            isLoading = true
        }

        // Save to UserDefaults immediately
        let profileData: [String: Any] = [
            "bio": bio,
            "city": city,
            "dateOfBirth": dateOfBirth.timeIntervalSince1970,
            "profileImageURL": profileImageURL ?? "",
            "isProfileCompleted": true,
            "savedAt": Date().timeIntervalSince1970
        ]

        userDefaults.set(profileData, forKey: "user_profile_offline")
        userDefaults.synchronize()

        print("✅ Profile saved offline successfully")

        // Simulate small delay
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 second

        await MainActor.run {
            self.profileCompleted = true
            self.isLoading = false
        }

        return true
    }

    func loadOfflineProfile() -> [String: Any]? {
        return userDefaults.dictionary(forKey: "user_profile_offline")
    }

    func hasOfflineProfile() -> Bool {
        return userDefaults.dictionary(forKey: "user_profile_offline") != nil
    }

    func clearOfflineProfile() {
        userDefaults.removeObject(forKey: "user_profile_offline")
    }
}