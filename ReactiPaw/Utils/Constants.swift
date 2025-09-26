//
//  Constants.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import Foundation

struct Constants {
    // MARK: - Firebase Collections
    struct Collections {
        static let users = "users"
        static let dogs = "dogs"
        static let conversations = "conversations"
        static let messages = "messages"
        static let matches = "matches"
        static let meetups = "meetups"
    }
    
    // MARK: - User Defaults Keys
    struct UserDefaults {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let hasCreatedProfile = "hasCreatedProfile"
        static let hasCreatedDogProfile = "hasCreatedDogProfile"
        static let filterPreferences = "filterPreferences"
    }
    
    // MARK: - App Configuration
    struct App {
        static let appName = "ReactiPaw"
        static let version = "1.0.0"
        static let supportEmail = "support@reactipaw.com"
        static let privacyPolicyURL = "https://reactipaw.com/privacy"
        static let termsOfServiceURL = "https://reactipaw.com/terms"
    }
    
    // MARK: - Limits
    struct Limits {
        static let maxPhotosPerDog = 6
        static let maxDogNameLength = 30
        static let maxBioLength = 500
        static let maxStoryLength = 300
        static let minPasswordLength = 6
        static let maxDistanceKm = 50
        static let minDistanceKm = 1
    }
    
    // MARK: - UI
    struct UI {
        static let cornerRadius: CGFloat = 12
        static let shadowRadius: CGFloat = 4
        static let animationDuration: Double = 0.3
    }
}
