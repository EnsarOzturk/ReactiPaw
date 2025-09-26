//
//  DogProfileManager.swift
//  ReactiPaw
//
//  Created by Ensar on 16.09.2025.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import UIKit
import CoreLocation

class DogProfileManager: ObservableObject {
    private let firebaseManager = FirebaseManager.shared

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var userDogs: [DogProfile] = []

    // MARK: - Dog Photo Upload


    func uploadDogPhoto(_ image: UIImage) async throws -> String {
        print("🔄 DogProfileManager.uploadDogPhoto called")

        guard let currentUser = firebaseManager.auth.currentUser else {
            print("❌ No current user found for photo upload")
            throw DogProfileError.userNotAuthenticated
        }

        print("✅ Current user found: \(currentUser.uid)")

        // Compress image
        guard let imageData = compressImage(image) else {
            print("❌ Image compression failed")
            throw DogProfileError.imageCompressionFailed
        }

        print("✅ Image compressed: \(imageData.count) bytes")

        // Create storage reference with unique ID and timestamp
        let photoID = UUID().uuidString
        let timestamp = Int(Date().timeIntervalSince1970)
        let storageRef = firebaseManager.storage.reference()
        let photoRef = storageRef.child("dog_photos/\(currentUser.uid)/\(timestamp)_\(photoID).jpg")

        print("📁 Storage path: dog_photos/\(currentUser.uid)/\(timestamp)_\(photoID).jpg")

        // Upload image
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        metadata.customMetadata = [
            "uploadedBy": currentUser.uid,
            "uploadedAt": String(timestamp)
        ]

        do {
            print("📤 Starting image upload...")
            let _ = try await photoRef.putData(imageData, metadata: metadata)
            print("📤 Image uploaded successfully with size: \(imageData.count) bytes")

            // Wait a moment to ensure upload is fully committed
            try await Task.sleep(nanoseconds: 500_000_000) // 0.5 second

            // Get download URL after successful upload
            print("🔗 Getting download URL...")
            let downloadURL = try await photoRef.downloadURL()
            print("✅ Download URL obtained: \(downloadURL.absoluteString)")
            return downloadURL.absoluteString
        } catch let storageError as NSError {
            print("❌ Photo upload failed with error:")
            print("   Code: \(storageError.code)")
            print("   Domain: \(storageError.domain)")
            print("   Description: \(storageError.localizedDescription)")
            print("   User Info: \(storageError.userInfo)")
            throw DogProfileError.photoUploadFailed(storageError.localizedDescription)
        } catch {
            print("❌ Photo upload failed: \(error)")
            throw DogProfileError.photoUploadFailed(error.localizedDescription)
        }
    }

    // MARK: - Dog Profile Management

    func createDogProfile(
        name: String,
        breed: String,
        age: Int,
        size: DogProfile.DogSize,
        energyLevel: Int,
        playStyles: [DogProfile.PlayStyle],
        reactivityTypes: [DogProfile.ReactivityType],
        story: String,
        isVaccinated: Bool,
        isNeutered: Bool,
        gender: String,
        photoURLs: [String]
    ) async throws {

        guard let currentUser = firebaseManager.auth.currentUser else {
            print("❌ No current user for dog profile creation")
            throw DogProfileError.userNotAuthenticated
        }

        print("📋 Creating dog profile for user: \(currentUser.uid)")
        print("📸 Photo URLs count: \(photoURLs.count)")

        // Get user's location (for now, we'll use a default location)
        // In production, this should come from the user's actual location
        let location = GeoPoint(latitude: 41.0082, longitude: 28.9784) // Istanbul coordinates
        let geohash = generateGeoHash(latitude: location.latitude, longitude: location.longitude)

        let dogProfile = DogProfile(
            id: nil,
            ownerID: currentUser.uid,
            name: name,
            breed: breed,
            age: age,
            size: size,
            energyLevel: energyLevel,
            reactivityTypes: reactivityTypes,
            playStyle: playStyles,
            photos: photoURLs,
            story: story,
            isVaccinated: isVaccinated,
            isNeutered: isNeutered,
            gender: DogProfile.Gender(rawValue: gender) ?? .male,
            weight: 20.0, // Default weight, could be a parameter
            location: location,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date()
        )

        // Save to Firestore
        let dogRef = firebaseManager.firestore.collection("dogs").document()

        do {
            try dogRef.setData(from: dogProfile)
            print("✅ Dog profile created successfully in Firestore")
            print("📄 Document ID: \(dogRef.documentID)")

            // Update user's dog list immediately
            print("🔄 Fetching updated dogs list...")
            await fetchUserDogs()
            print("📊 After fetch - Dogs count: \(userDogs.count)")

        } catch {
            print("❌ Failed to create dog profile: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            throw DogProfileError.profileCreationFailed
        }
    }

    func fetchUserDogs() async {
        guard let currentUser = firebaseManager.auth.currentUser else {
            print("❌ No current user for fetchUserDogs")
            return
        }

        print("🔍 Fetching dogs for user: \(currentUser.uid)")

        do {
            let snapshot = try await firebaseManager.firestore
                .collection("dogs")
                .whereField("ownerID", isEqualTo: currentUser.uid)
                .getDocuments()

            print("📄 Found \(snapshot.documents.count) documents")

            let dogs = try snapshot.documents.compactMap { document in
                do {
                    let dog = try document.data(as: DogProfile.self)
                    print("🐕 Loaded dog: \(dog.name)")
                    return dog
                } catch {
                    print("❌ Failed to parse dog document: \(error)")
                    return nil
                }
            }

            await MainActor.run {
                self.userDogs = dogs
                print("✅ Updated userDogs array: \(dogs.count) dogs")
            }

        } catch {
            print("❌ Failed to fetch user dogs: \(error)")
            await MainActor.run {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func updateDogProfile(_ dog: DogProfile) async throws {
        guard let dogID = dog.id else {
            throw DogProfileError.invalidDogID
        }

        let dogRef = firebaseManager.firestore.collection("dogs").document(dogID)

        var updatedDog = dog
        // Update timestamp - we need to create a mutable copy
        let updatedDate = Date()

        let updateData: [String: Any] = [
            "name": dog.name,
            "breed": dog.breed,
            "age": dog.age,
            "size": dog.size.rawValue,
            "energyLevel": dog.energyLevel,
            "reactivityTypes": dog.reactivityTypes.map { $0.rawValue },
            "playStyle": dog.playStyle.map { $0.rawValue },
            "photos": dog.photos,
            "story": dog.story,
            "isVaccinated": dog.isVaccinated,
            "isNeutered": dog.isNeutered,
            "gender": dog.gender,
            "updatedAt": Timestamp(date: updatedDate)
        ]

        try await dogRef.updateData(updateData)
        await fetchUserDogs()
    }

    func deleteDogProfile(_ dogID: String) async throws {
        let dogRef = firebaseManager.firestore.collection("dogs").document(dogID)

        try await dogRef.delete()
        await fetchUserDogs()
    }

    // MARK: - Discovery

    func fetchNearbyDogs(userLocation: GeoPoint, radiusKm: Double = 10.0) async throws -> [DogProfile] {
        print("🔄 Fetching dogs near (\(userLocation.latitude), \(userLocation.longitude)) within \(radiusKm)km")

        // Calculate bounding box for efficient querying
        let boundingBox = calculateBoundingBox(center: userLocation, radiusKm: radiusKm)

        let snapshot = try await firebaseManager.firestore
            .collection("dogs")
            .whereField("location.latitude", isGreaterThan: boundingBox.minLat)
            .whereField("location.latitude", isLessThan: boundingBox.maxLat)
            .whereField("isActive", isEqualTo: true)
            .limit(to: 100)
            .getDocuments()

        let allDogs = try snapshot.documents.compactMap { document -> DogProfile? in
            try document.data(as: DogProfile.self)
        }

        // Filter by actual distance and longitude bounds
        let nearbyDogs = allDogs.filter { dog in
            guard let dogLocation = dog.location else { return false }

            // Check longitude bounds
            if dogLocation.longitude < boundingBox.minLon || dogLocation.longitude > boundingBox.maxLon {
                return false
            }

            // Calculate actual distance
            let distance = calculateDistance(
                from: userLocation,
                to: dogLocation
            )

            return distance <= radiusKm
        }

        print("✅ Found \(nearbyDogs.count) dogs within \(radiusKm)km radius")
        return nearbyDogs
    }

    // MARK: - Geospatial Helper Methods

    private func calculateBoundingBox(center: GeoPoint, radiusKm: Double) -> (minLat: Double, maxLat: Double, minLon: Double, maxLon: Double) {
        let earthRadiusKm = 6371.0
        let latDelta = radiusKm / earthRadiusKm * (180.0 / .pi)
        let lonDelta = radiusKm / (earthRadiusKm * cos(center.latitude * .pi / 180.0)) * (180.0 / .pi)

        return (
            minLat: center.latitude - latDelta,
            maxLat: center.latitude + latDelta,
            minLon: center.longitude - lonDelta,
            maxLon: center.longitude + lonDelta
        )
    }

    private func calculateDistance(from: GeoPoint, to: GeoPoint) -> Double {
        let earthRadiusKm = 6371.0

        let dLat = (to.latitude - from.latitude) * .pi / 180.0
        let dLon = (to.longitude - from.longitude) * .pi / 180.0

        let a = sin(dLat/2) * sin(dLat/2) +
                cos(from.latitude * .pi / 180.0) * cos(to.latitude * .pi / 180.0) *
                sin(dLon/2) * sin(dLon/2)
        let c = 2 * atan2(sqrt(a), sqrt(1-a))

        return earthRadiusKm * c
    }

    // MARK: - Helper Methods

    private func compressImage(_ image: UIImage) -> Data? {
        // Resize image to max 1000x1000
        let maxSize: CGFloat = 1000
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

    private func generateGeoHash(latitude: Double, longitude: Double) -> String {
        // Simple geohash generation - in production, use a proper geohash library
        return "\(Int(latitude * 1000))_\(Int(longitude * 1000))"
    }
}

// MARK: - Dog Profile Errors

enum DogProfileError: LocalizedError {
    case userNotAuthenticated
    case imageCompressionFailed
    case profileCreationFailed
    case invalidDogID
    case photoUploadFailed(String)

    var errorDescription: String? {
        switch self {
        case .userNotAuthenticated:
            return "Kullanıcı girişi yapılmamış"
        case .imageCompressionFailed:
            return "Fotoğraf işlenemedi"
        case .profileCreationFailed:
            return "Köpek profili oluşturulamadı"
        case .invalidDogID:
            return "Geçersiz köpek ID'si"
        case .photoUploadFailed(let message):
            return "Fotoğraf yükleme hatası: \(message)"
        }
    }
}