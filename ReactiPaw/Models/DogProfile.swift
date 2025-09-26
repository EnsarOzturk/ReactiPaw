//
//  DogProfile.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import Foundation
import FirebaseFirestore


struct DogProfile: Identifiable, Codable {
    @DocumentID var id: String?
    let ownerID: String
    let name: String
    let breed: String
    let age: Int
    let size: DogProfile.DogSize
    let energyLevel: Int // 1-5 scale
    let reactivityTypes: [DogProfile.ReactivityType]
    let playStyle: [DogProfile.PlayStyle]
    let photos: [String] // Storage URLs
    let story: String
    let isVaccinated: Bool
    let isNeutered: Bool
    let gender: DogProfile.Gender
    let weight: Double
    let location: GeoPoint?
    let geohash: String?
    let isActive: Bool
    @ServerTimestamp var createdAt: Timestamp?
    @ServerTimestamp var updatedAt: Timestamp?

    // MARK: - Nested Enums

    enum DogSize: String, CaseIterable, Codable {
        case toy = "toy"
        case small = "small"
        case medium = "medium"
        case large = "large"
        case giant = "giant"

        var sizeDisplayName: String {
            switch self {
            case .toy: return "Oyuncak (< 4 kg)"
            case .small: return "Küçük (4-10 kg)"
            case .medium: return "Orta (10-25 kg)"
            case .large: return "Büyük (25-45 kg)"
            case .giant: return "Dev (> 45 kg)"
            }
        }
    }

    enum Gender: String, CaseIterable, Codable {
        case male = "male"
        case female = "female"

        var genderDisplayName: String {
            switch self {
            case .male: return "Erkek"
            case .female: return "Dişi"
            }
        }
    }

    enum PlayStyle: String, CaseIterable, Codable {
        case gentle = "gentle"
        case playful = "playful"
        case energetic = "energetic"
        case calm = "calm"
        case social = "social"
        case independent = "independent"

        var playStyleDisplayName: String {
            switch self {
            case .gentle: return "Nazik"
            case .playful: return "Oyuncu"
            case .energetic: return "Enerjik"
            case .calm: return "Sakin"
            case .social: return "Sosyal"
            case .independent: return "Bağımsız"
            }
        }

        var playStyleEmoji: String {
            switch self {
            case .gentle: return "🤗"
            case .playful: return "🎾"
            case .energetic: return "⚡"
            case .calm: return "😌"
            case .social: return "👥"
            case .independent: return "🔒"
            }
        }
    }

    enum ReactivityType: String, CaseIterable, Codable {
        case none = "none"
        case dogReactive = "dogReactive"
        case humanReactive = "humanReactive"
        case resourceGuarding = "resourceGuarding"
        case leashReactive = "leashReactive"
        case noiseReactive = "noiseReactive"

        var reactivityDisplayName: String {
            switch self {
            case .none: return "Reaktivite yok"
            case .dogReactive: return "Köpeklere karşı reaktif"
            case .humanReactive: return "İnsanlara karşı reaktif"
            case .resourceGuarding: return "Kaynak koruyucu"
            case .leashReactive: return "Tasma reaktivitesi"
            case .noiseReactive: return "Ses reaktivitesi"
            }
        }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case ownerID
        case name
        case breed
        case age
        case size
        case energyLevel
        case reactivityTypes
        case playStyle
        case photos
        case story
        case isVaccinated
        case isNeutered
        case gender
        case weight
        case location
        case geohash
        case isActive
        case createdAt
        case updatedAt
    }

    // Custom initializer for creating new dog profiles
    init(id: String? = nil,
         ownerID: String,
         name: String,
         breed: String,
         age: Int,
         size: DogProfile.DogSize,
         energyLevel: Int,
         reactivityTypes: [DogProfile.ReactivityType],
         playStyle: [DogProfile.PlayStyle],
         photos: [String],
         story: String,
         isVaccinated: Bool = false,
         isNeutered: Bool,
         gender: DogProfile.Gender,
         weight: Double,
         location: GeoPoint? = nil,
         isActive: Bool = true,
         createdAt: Date? = nil,
         updatedAt: Date? = nil) {
        self.id = id
        self.ownerID = ownerID
        self.name = name
        self.breed = breed
        self.age = age
        self.size = size
        self.energyLevel = energyLevel
        self.reactivityTypes = reactivityTypes
        self.playStyle = playStyle
        self.photos = photos
        self.story = story
        self.isVaccinated = isVaccinated
        self.isNeutered = isNeutered
        self.gender = gender
        self.weight = weight
        self.location = location
        self.geohash = location != nil ? Self.generateGeoHash(latitude: location!.latitude, longitude: location!.longitude) : nil
        self.isActive = isActive
        self.createdAt = createdAt != nil ? Timestamp(date: createdAt!) : nil
        self.updatedAt = updatedAt != nil ? Timestamp(date: updatedAt!) : nil
    }

    private static func generateGeoHash(latitude: Double, longitude: Double) -> String {
        // Simple geohash generation - in production, use a proper geohash library
        return "\(Int(latitude * 1000))_\(Int(longitude * 1000))"
    }
}
