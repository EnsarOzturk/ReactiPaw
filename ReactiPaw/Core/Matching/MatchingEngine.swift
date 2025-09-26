//
//  MatchingEngine.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import Foundation
import FirebaseFirestore
import CoreLocation

struct MatchScore {
    let totalScore: Int
    let maxScore: Int
    let compatibilityPercentage: Int
    let breakdowns: MatchBreakdown

    var compatibilityLevel: CompatibilityLevel {
        switch compatibilityPercentage {
        case 90...100: return .perfect
        case 80..<90: return .excellent
        case 70..<80: return .good
        case 60..<70: return .fair
        default: return .poor
        }
    }
}

struct MatchBreakdown {
    let sizeScore: Int
    let energyScore: Int
    let playStyleScore: Int
    let distanceScore: Int
    let ageCompatibilityScore: Int
    let reactivityScore: Int

    let maxSizeScore: Int = 25
    let maxEnergyScore: Int = 20
    let maxPlayStyleScore: Int = 20
    let maxDistanceScore: Int = 15
    let maxAgeCompatibilityScore: Int = 10
    let maxReactivityScore: Int = 10
}

enum CompatibilityLevel: String, CaseIterable {
    case perfect = "Mükemmel Eşleşme"
    case excellent = "Harika Eşleşme"
    case good = "İyi Eşleşme"
    case fair = "Makul Eşleşme"
    case poor = "Düşük Eşleşme"

    var color: String {
        switch self {
        case .perfect: return "green"
        case .excellent: return "blue"
        case .good: return "orange"
        case .fair: return "yellow"
        case .poor: return "red"
        }
    }

    var emoji: String {
        switch self {
        case .perfect: return "💖"
        case .excellent: return "❤️"
        case .good: return "💛"
        case .fair: return "🧡"
        case .poor: return "💔"
        }
    }
}

@MainActor
class MatchingEngine: ObservableObject {
    private let locationManager: LocationManager

    init(locationManager: LocationManager = LocationManager()) {
        self.locationManager = locationManager
    }

    // MARK: - Main Matching Function

    func calculateMatchScore(myDog: DogProfile, otherDog: DogProfile, userLocation: CLLocation? = nil) -> MatchScore {

        let sizeScore = calculateSizeCompatibility(myDog: myDog, otherDog: otherDog)
        let energyScore = calculateEnergyCompatibility(myDog: myDog, otherDog: otherDog)
        let playStyleScore = calculatePlayStyleCompatibility(myDog: myDog, otherDog: otherDog)
        let distanceScore = calculateDistanceScore(myDog: myDog, otherDog: otherDog, userLocation: userLocation)
        let ageScore = calculateAgeCompatibility(myDog: myDog, otherDog: otherDog)
        let reactivityScore = calculateReactivityCompatibility(myDog: myDog, otherDog: otherDog)

        let breakdown = MatchBreakdown(
            sizeScore: sizeScore,
            energyScore: energyScore,
            playStyleScore: playStyleScore,
            distanceScore: distanceScore,
            ageCompatibilityScore: ageScore,
            reactivityScore: reactivityScore
        )

        let totalScore = sizeScore + energyScore + playStyleScore + distanceScore + ageScore + reactivityScore
        let maxScore = breakdown.maxSizeScore + breakdown.maxEnergyScore + breakdown.maxPlayStyleScore +
                      breakdown.maxDistanceScore + breakdown.maxAgeCompatibilityScore + breakdown.maxReactivityScore

        let compatibilityPercentage = Int((Double(totalScore) / Double(maxScore)) * 100)

        return MatchScore(
            totalScore: totalScore,
            maxScore: maxScore,
            compatibilityPercentage: compatibilityPercentage,
            breakdowns: breakdown
        )
    }

    // MARK: - Individual Compatibility Calculations

    private func calculateSizeCompatibility(myDog: DogProfile, otherDog: DogProfile) -> Int {
        let sizeDifference = abs(myDog.size.numericValue - otherDog.size.numericValue)

        switch sizeDifference {
        case 0: return 25      // Same size - perfect
        case 1: return 20      // One size difference - excellent
        case 2: return 10      // Two size difference - okay for supervised play
        case 3: return 5       // Three size difference - caution needed
        default: return 0      // Too big difference - not recommended
        }
    }

    private func calculateEnergyCompatibility(myDog: DogProfile, otherDog: DogProfile) -> Int {
        let energyDifference = abs(myDog.energyLevel - otherDog.energyLevel)

        switch energyDifference {
        case 0: return 20      // Same energy level - perfect match
        case 1: return 15      // One level difference - very good
        case 2: return 8       // Two levels difference - manageable
        case 3: return 3       // Three levels difference - challenging
        default: return 0      // Too different - difficult to manage
        }
    }

    private func calculatePlayStyleCompatibility(myDog: DogProfile, otherDog: DogProfile) -> Int {
        let myPlayStyles = Set(myDog.playStyle)
        let otherPlayStyles = Set(otherDog.playStyle)
        let commonStyles = myPlayStyles.intersection(otherPlayStyles)
        let totalUniqueStyles = myPlayStyles.union(otherPlayStyles)

        if totalUniqueStyles.isEmpty {
            return 10 // Default score if no play styles specified
        }

        let overlapPercentage = Double(commonStyles.count) / Double(totalUniqueStyles.count)

        return Int(overlapPercentage * 20) // Max 20 points
    }

    private func calculateDistanceScore(myDog: DogProfile, otherDog: DogProfile, userLocation: CLLocation?) -> Int {
        guard let userLocation = userLocation ?? locationManager.getCurrentLocation(),
              let otherLocation = otherDog.location else {
            return 5 // Default middle score if location unavailable
        }

        let otherCLLocation = CLLocation(latitude: otherLocation.latitude, longitude: otherLocation.longitude)
        let distanceKm = locationManager.distance(from: userLocation, to: otherCLLocation)

        switch distanceKm {
        case 0..<1: return 15      // Very close - excellent
        case 1..<3: return 12      // Close - very good
        case 3..<5: return 10      // Nearby - good
        case 5..<10: return 7      // Moderate distance - fair
        case 10..<20: return 4     // Far - okay
        default: return 1          // Very far - challenging
        }
    }

    private func calculateAgeCompatibility(myDog: DogProfile, otherDog: DogProfile) -> Int {
        let ageDifference = abs(myDog.age - otherDog.age)

        // Age compatibility is less critical but still matters for play energy
        switch ageDifference {
        case 0...1: return 10      // Very close in age
        case 2...3: return 8       // Close in age
        case 4...5: return 6       // Moderate age difference
        case 6...8: return 3       // Significant age difference
        default: return 1          // Large age gap
        }
    }

    private func calculateReactivityCompatibility(myDog: DogProfile, otherDog: DogProfile) -> Int {
        let myReactivities = Set(myDog.reactivityTypes)
        let otherReactivities = Set(otherDog.reactivityTypes)

        // Both dogs have no reactivity issues - perfect
        if myReactivities.isEmpty && otherReactivities.isEmpty {
            return 10
        }

        // Check for conflicting reactivities
        let conflictingTypes: Set<DogProfile.ReactivityType> = [.dogReactive, .resourceGuarding, .leashReactive]

        let myConflicts = myReactivities.intersection(conflictingTypes)
        let otherConflicts = otherReactivities.intersection(conflictingTypes)

        // If either dog has major reactivity issues, lower score significantly
        if !myConflicts.isEmpty || !otherConflicts.isEmpty {
            return 2
        }

        // Minor reactivity issues are manageable
        if !myReactivities.isEmpty || !otherReactivities.isEmpty {
            return 6
        }

        return 8
    }

    // MARK: - Batch Processing

    func calculateMatchScores(myDog: DogProfile, otherDogs: [DogProfile], userLocation: CLLocation? = nil) -> [(DogProfile, MatchScore)] {
        return otherDogs.map { otherDog in
            let score = calculateMatchScore(myDog: myDog, otherDog: otherDog, userLocation: userLocation)
            return (otherDog, score)
        }
        .sorted { $0.1.compatibilityPercentage > $1.1.compatibilityPercentage } // Sort by best matches first
    }

    // MARK: - Smart Filtering

    func filterCompatibleDogs(myDog: DogProfile, candidates: [DogProfile], minCompatibility: Int = 50, userLocation: CLLocation? = nil) -> [DogProfile] {
        return calculateMatchScores(myDog: myDog, otherDogs: candidates, userLocation: userLocation)
            .compactMap { dogScorePair in
                return dogScorePair.1.compatibilityPercentage >= minCompatibility ? dogScorePair.0 : nil
            }
    }
}

// MARK: - Extensions

extension DogProfile.DogSize {
    var numericValue: Int {
        switch self {
        case .toy: return 1
        case .small: return 2
        case .medium: return 3
        case .large: return 4
        case .giant: return 5
        }
    }
}

extension DogProfile.ReactivityType {
    var severity: Int {
        switch self {
        case .none: return 0
        case .noiseReactive: return 1
        case .humanReactive: return 2
        case .leashReactive: return 3
        case .resourceGuarding: return 4
        case .dogReactive: return 5
        }
    }
}