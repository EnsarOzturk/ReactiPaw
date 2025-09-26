//
//  UserProfileManager.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import UIKit

class UserProfileManager: ObservableObject {
    private let firebaseManager = FirebaseManager.shared
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // MARK: - Profile Image Upload
    
    func uploadProfileImage(_ image: UIImage) async throws -> String {
        print("🔄 UserProfileManager.uploadProfileImage called")

        guard let currentUser = firebaseManager.auth.currentUser else {
            print("❌ No current user found for profile image upload")
            throw ProfileError.userNotAuthenticated
        }

        print("✅ Current user found: \(currentUser.uid)")

        // Compress image
        guard let imageData = compressImage(image) else {
            print("❌ Profile image compression failed")
            throw ProfileError.imageCompressionFailed
        }

        print("✅ Profile image compressed: \(imageData.count) bytes")

        // Create storage reference with timestamp for uniqueness
        let timestamp = Int(Date().timeIntervalSince1970)
        let storageRef = firebaseManager.storage.reference()
        let profileImageRef = storageRef.child("profile_images/\(currentUser.uid)_\(timestamp).jpg")

        print("📁 Storage path: profile_images/\(currentUser.uid)_\(timestamp).jpg")

        // Upload image
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        metadata.customMetadata = [
            "uploadedBy": currentUser.uid,
            "uploadedAt": String(timestamp)
        ]

        do {
            print("📤 Starting profile image upload...")
            let uploadResult = try await profileImageRef.putData(imageData, metadata: metadata)
            print("📤 Profile image uploaded successfully with size: \(imageData.count) bytes")

            // Wait longer to ensure upload is fully committed
            print("⏳ Waiting for upload to be fully committed...")
            try await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds

            // Try to get download URL with retry logic
            print("🔗 Getting profile image download URL...")

            var downloadURL: URL?
            var attempts = 0
            let maxAttempts = 3

            while attempts < maxAttempts && downloadURL == nil {
                attempts += 1
                print("🔄 Download URL attempt \(attempts)/\(maxAttempts)...")

                do {
                    downloadURL = try await profileImageRef.downloadURL()
                    print("✅ Profile image download URL obtained: \(downloadURL?.absoluteString ?? "nil")")
                } catch {
                    print("❌ Download URL attempt \(attempts) failed: \(error)")
                    if attempts < maxAttempts {
                        print("⏳ Waiting before retry...")
                        try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
                    }
                }
            }

            guard let finalURL = downloadURL else {
                print("❌ Failed to get download URL after \(maxAttempts) attempts")
                throw ProfileError.uploadFailed
            }

            return finalURL.absoluteString

        } catch let storageError as NSError {
            print("❌ Profile image upload failed with error:")
            print("   Code: \(storageError.code)")
            print("   Domain: \(storageError.domain)")
            print("   Description: \(storageError.localizedDescription)")
            print("   User Info: \(storageError.userInfo)")

            // Try to provide more specific error information
            switch storageError.code {
            case 17026: // StorageErrorCodeUnauthenticated
                print("❌ Authentication error - user not authenticated")
            case 17025: // StorageErrorCodeUnauthorized
                print("❌ Authorization error - insufficient permissions")
            case 17020: // StorageErrorCodeObjectNotFound
                print("❌ Object not found error")
            default:
                print("❌ Unknown storage error code: \(storageError.code)")
            }

            throw ProfileError.uploadFailed
        } catch {
            print("❌ Profile image upload failed: \(error)")
            throw ProfileError.uploadFailed
        }
    }
    
    // MARK: - Profile Update
    
    func updateUserProfile(
        bio: String,
        city: String,
        dateOfBirth: Date,
        profileImageURL: String?
    ) async throws {

        print("🔄 UserProfileManager.updateUserProfile called")

        guard let currentUser = firebaseManager.auth.currentUser else {
            print("❌ No current user found")
            throw ProfileError.userNotAuthenticated
        }

        print("✅ Current user: \(currentUser.uid)")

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

        print("📝 Updating Firestore with: \(updateData.keys.joined(separator: ", "))")

        // Add shorter timeout for Firestore operation
        try await withTimeout(seconds: 5) {
            try await userRef.updateData(updateData)
        }

        print("✅ User profile updated successfully")
    }

    // Helper function for timeout
    private func withTimeout<T>(seconds: Double, operation: @escaping () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }

            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                print("⏰ Firestore operation timed out after \(seconds) seconds")
                throw ProfileError.updateTimeout
            }

            guard let result = try await group.next() else {
                throw ProfileError.updateFailed
            }

            group.cancelAll()
            return result
        }
    }
    
    // MARK: - Helper Methods
    
    private func compressImage(_ image: UIImage) -> Data? {
        // Resize image to max 800x800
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
        
        // Compress to JPEG with 0.8 quality
        return resizedImage?.jpegData(compressionQuality: 0.8)
    }
}

// MARK: - Profile Errors

enum ProfileError: LocalizedError {
    case userNotAuthenticated
    case imageCompressionFailed
    case uploadFailed
    case updateFailed
    case updateTimeout
    case allStrategiesFailed

    var errorDescription: String? {
        switch self {
        case .userNotAuthenticated:
            return "Kullanıcı girişi yapılmamış"
        case .imageCompressionFailed:
            return "Fotoğraf işlenemedi"
        case .uploadFailed:
            return "Yükleme başarısız"
        case .updateFailed:
            return "Profil güncelleme başarısız"
        case .updateTimeout:
            return "Bağlantı zaman aşımı - tekrar deneyin"
        case .allStrategiesFailed:
            return "Tüm yöntemler başarısız - internet bağlantınızı kontrol edin"
        }
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let userProfileUpdated = Notification.Name("userProfileUpdated")
}