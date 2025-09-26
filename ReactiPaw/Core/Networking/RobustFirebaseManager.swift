//
//  RobustFirebaseManager.swift
//  ReactiPaw
//
//  Created by Claude on 22.09.2025.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import UIKit

class RobustFirebaseManager: ObservableObject {
    private let firebaseManager = FirebaseManager.shared

    @Published var isLoading = false
    @Published var errorMessage: String?

    // MARK: - Robust Image Upload with Multiple Fallbacks

    func uploadImageWithFallbacks(_ image: UIImage, path: String) async -> String? {
        print("🔄 Starting robust image upload for path: \(path)")

        guard let currentUser = firebaseManager.auth.currentUser else {
            print("❌ No authenticated user")
            return nil
        }

        guard let imageData = compressImage(image) else {
            print("❌ Image compression failed")
            return nil
        }

        print("✅ Image compressed: \(imageData.count) bytes")

        // Try multiple upload strategies
        for strategyIndex in 1...3 {
            print("🔄 Trying upload strategy \(strategyIndex)/3")

            var url: String?

            switch strategyIndex {
            case 1:
                url = await uploadWithBasicStrategy(imageData: imageData, path: path, userId: currentUser.uid)
            case 2:
                url = await uploadWithRetryStrategy(imageData: imageData, path: path, userId: currentUser.uid)
            case 3:
                url = await uploadWithSimplifiedPath(imageData: imageData, userId: currentUser.uid)
            default:
                break
            }

            if let finalUrl = url {
                print("✅ Upload successful with strategy \(strategyIndex): \(finalUrl)")
                return finalUrl
            }

            print("❌ Strategy \(strategyIndex) failed, trying next...")

            // Wait between strategies
            if strategyIndex < 3 {
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            }
        }

        print("❌ All upload strategies failed")
        return nil
    }

    // MARK: - Upload Strategies

    private func uploadWithBasicStrategy(imageData: Data, path: String, userId: String) async -> String? {
        do {
            let timestamp = Int(Date().timeIntervalSince1970)
            let storageRef = firebaseManager.storage.reference()
            let imageRef = storageRef.child("\(path)/\(userId)_\(timestamp).jpg")

            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"

            print("📤 Basic strategy: uploading to \(path)/\(userId)_\(timestamp).jpg")

            let _ = try await imageRef.putData(imageData, metadata: metadata)

            // Wait for upload to be committed
            try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds

            let downloadURL = try await imageRef.downloadURL()
            return downloadURL.absoluteString

        } catch {
            print("❌ Basic strategy failed: \(error)")
            return nil
        }
    }

    private func uploadWithRetryStrategy(imageData: Data, path: String, userId: String) async -> String? {
        let maxRetries = 3

        for attempt in 1...maxRetries {
            do {
                let timestamp = Int(Date().timeIntervalSince1970)
                let storageRef = firebaseManager.storage.reference()
                let imageRef = storageRef.child("\(path)/retry_\(userId)_\(timestamp)_\(attempt).jpg")

                let metadata = StorageMetadata()
                metadata.contentType = "image/jpeg"
                metadata.customMetadata = ["retry_attempt": String(attempt)]

                print("🔄 Retry strategy attempt \(attempt)/\(maxRetries)")

                let _ = try await imageRef.putData(imageData, metadata: metadata)

                // Progressive wait time
                let waitTime = UInt64(attempt * 1_000_000_000) // 1, 2, 3 seconds
                try? await Task.sleep(nanoseconds: waitTime)

                // Try to get download URL with retries
                for urlAttempt in 1...3 {
                    do {
                        let downloadURL = try await imageRef.downloadURL()
                        print("✅ Retry strategy successful on attempt \(attempt), URL attempt \(urlAttempt)")
                        return downloadURL.absoluteString
                    } catch {
                        print("❌ URL attempt \(urlAttempt) failed: \(error)")
                        if urlAttempt < 3 {
                            try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
                        }
                    }
                }

            } catch {
                print("❌ Retry attempt \(attempt) failed: \(error)")
                if attempt < maxRetries {
                    try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
                }
            }
        }

        return nil
    }

    private func uploadWithSimplifiedPath(imageData: Data, userId: String) async -> String? {
        do {
            let timestamp = Int(Date().timeIntervalSince1970)
            let storageRef = firebaseManager.storage.reference()

            // Use very simple path structure
            let imageRef = storageRef.child("images/\(timestamp).jpg")

            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"
            metadata.customMetadata = ["user_id": userId]

            print("📤 Simplified strategy: uploading to images/\(timestamp).jpg")

            let _ = try await imageRef.putData(imageData, metadata: metadata)

            // Wait longer for simplified path
            try? await Task.sleep(nanoseconds: 3_000_000_000) // 3 seconds

            let downloadURL = try await imageRef.downloadURL()
            return downloadURL.absoluteString

        } catch {
            print("❌ Simplified strategy failed: \(error)")
            return nil
        }
    }

    // MARK: - Robust Firestore Update

    func updateUserProfileRobustly(
        bio: String,
        city: String,
        dateOfBirth: Date,
        profileImageURL: String?
    ) async throws {

        print("🔄 Starting robust Firestore update")

        guard let currentUser = firebaseManager.auth.currentUser else {
            throw ProfileError.userNotAuthenticated
        }

        let userRef = firebaseManager.firestore.collection("users").document(currentUser.uid)

        var updateData: [String: Any] = [
            "bio": bio,
            "city": city,
            "dateOfBirth": Timestamp(date: dateOfBirth),
            "isProfileCompleted": true,
            "updatedAt": Timestamp(date: Date())
        ]

        if let profileImageURL = profileImageURL {
            updateData["profileImageURL"] = profileImageURL
        }

        print("📝 Update data prepared: \(updateData.keys.joined(separator: ", "))")

        // Try multiple update strategies
        var lastError: Error?

        for strategyIndex in 1...3 {
            do {
                print("🔄 Firestore strategy \(strategyIndex)/3")

                try await withTimeout(seconds: 3) {
                    switch strategyIndex {
                    case 1:
                        print("🔄 Strategy 1: Direct update")
                        try await userRef.updateData(updateData)
                    case 2:
                        print("🔄 Strategy 2: Set with merge")
                        try await userRef.setData(updateData, merge: true)
                    case 3:
                        print("🔄 Strategy 3: Batch write")
                        let batch = self.firebaseManager.firestore.batch()
                        batch.setData(updateData, forDocument: userRef, merge: true)
                        try await batch.commit()
                    default:
                        break
                    }
                }

                print("✅ Firestore update successful with strategy \(strategyIndex)")
                return

            } catch {
                print("❌ Strategy \(strategyIndex) failed: \(error)")
                lastError = error

                // Wait between strategies
                if strategyIndex < 3 {
                    do {
                        try await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
                    } catch {
                        // Sleep interrupted, continue anyway
                        print("⚠️ Sleep interrupted: \(error)")
                    }
                }
            }
        }

        // If all strategies failed
        print("❌ All Firestore update strategies failed")
        throw lastError ?? ProfileError.updateFailed
    }

    // MARK: - Helper Methods

    private func compressImage(_ image: UIImage) -> Data? {
        let maxSize: CGFloat = 800
        let size = image.size

        var newSize = size
        if size.width > maxSize || size.height > maxSize {
            let aspectRatio = size.width / size.height
            if size.width > size.height {
                newSize = CGSize(width: maxSize, height: maxSize / aspectRatio)
            } else {
                newSize = CGSize(width: maxSize * aspectRatio, height: maxSize)
            }
        }

        UIGraphicsBeginImageContextWithOptions(newSize, false, 0.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return resizedImage?.jpegData(compressionQuality: 0.7)
    }

    private func withTimeout<T>(seconds: Double, operation: @escaping () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }

            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw ProfileError.updateTimeout
            }

            guard let result = try await group.next() else {
                throw ProfileError.updateFailed
            }

            group.cancelAll()
            return result
        }
    }
}

// MARK: - Enhanced Profile Errors
// Note: ProfileError is defined in UserProfileManager.swift