//
//  FilterManager.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import Foundation
import Combine
import CoreLocation

struct FilterPreferences: Codable {
    var distanceRange: ClosedRange<Double> = 1...50 // km
    var dogSizes: Set<DogProfile.DogSize> = Set(DogProfile.DogSize.allCases)
    var ageRange: ClosedRange<Int> = 0...15 // years
    var energyLevels: Set<Int> = Set(1...5)
    var playStylePreferences: Set<DogProfile.PlayStyle> = []
    var reactivityFilters: Set<DogProfile.ReactivityType> = []
    var genderPreference: GenderFilter = .any
    var isNeuteredPreference: NeuteredFilter = .any
    var minCompatibilityScore: Int = 50 // percentage

    enum GenderFilter: String, CaseIterable, Codable {
        case any = "Fark Etmez"
        case male = "Erkek"
        case female = "Dişi"

        var matches: [DogProfile.Gender]? {
            switch self {
            case .any: return nil
            case .male: return [.male]
            case .female: return [.female]
            }
        }
    }

    enum NeuteredFilter: String, CaseIterable, Codable {
        case any = "Fark Etmez"
        case neutered = "Kısırlaştırılmış"
        case notNeutered = "Kısırlaştırılmamış"

        var matches: Bool? {
            switch self {
            case .any: return nil
            case .neutered: return true
            case .notNeutered: return false
            }
        }
    }

    // MARK: - Convenience Properties

    var hasActiveFilters: Bool {
        return distanceRange != 1...50 ||
               dogSizes != Set(DogProfile.DogSize.allCases) ||
               ageRange != 0...15 ||
               energyLevels != Set(1...5) ||
               !playStylePreferences.isEmpty ||
               !reactivityFilters.isEmpty ||
               genderPreference != .any ||
               isNeuteredPreference != .any ||
               minCompatibilityScore > 50
    }

    var activeFilterCount: Int {
        var count = 0
        if distanceRange != 1...50 { count += 1 }
        if dogSizes != Set(DogProfile.DogSize.allCases) { count += 1 }
        if ageRange != 0...15 { count += 1 }
        if energyLevels != Set(1...5) { count += 1 }
        if !playStylePreferences.isEmpty { count += 1 }
        if !reactivityFilters.isEmpty { count += 1 }
        if genderPreference != .any { count += 1 }
        if isNeuteredPreference != .any { count += 1 }
        if minCompatibilityScore > 50 { count += 1 }
        return count
    }
}

@MainActor
class FilterManager: ObservableObject {
    @Published var currentFilters = FilterPreferences()
    @Published var filteredDogs: [DogProfile] = []

    private let userDefaults = UserDefaults.standard
    private let filterKey = "DogFilterPreferences"
    private var cancellables = Set<AnyCancellable>()

    init() {
        loadFiltersFromStorage()
        setupFilterPersistence()
    }

    // MARK: - Filter Application

    func applyFilters(to dogs: [DogProfile], userLocation: CLLocation?, myDog: DogProfile?, matchingEngine: MatchingEngine? = nil) -> [DogProfile] {
        var filtered = dogs

        // Distance filter
        if let userLocation = userLocation {
            filtered = filtered.filter { dog in
                guard let dogLocation = dog.location else { return false }
                let dogCLLocation = CLLocation(latitude: dogLocation.latitude, longitude: dogLocation.longitude)
                let distance = userLocation.distance(from: dogCLLocation) / 1000.0 // Convert to km
                return currentFilters.distanceRange.contains(distance)
            }
        }

        // Size filter
        filtered = filtered.filter { dog in
            currentFilters.dogSizes.contains(dog.size)
        }

        // Age filter
        filtered = filtered.filter { dog in
            currentFilters.ageRange.contains(dog.age)
        }

        // Energy level filter
        filtered = filtered.filter { dog in
            currentFilters.energyLevels.contains(dog.energyLevel)
        }

        // Play style filter (if specified, must have at least one matching style)
        if !currentFilters.playStylePreferences.isEmpty {
            filtered = filtered.filter { dog in
                let dogStyles = Set(dog.playStyle)
                return !dogStyles.intersection(currentFilters.playStylePreferences).isEmpty
            }
        }

        // Reactivity filter (exclude dogs with selected reactivity types)
        if !currentFilters.reactivityFilters.isEmpty {
            filtered = filtered.filter { dog in
                let dogReactivities = Set(dog.reactivityTypes)
                return dogReactivities.intersection(currentFilters.reactivityFilters).isEmpty
            }
        }

        // Gender filter
        if let genderMatches = currentFilters.genderPreference.matches {
            filtered = filtered.filter { dog in
                genderMatches.contains(dog.gender)
            }
        }

        // Neutered status filter
        if let neuteredMatch = currentFilters.isNeuteredPreference.matches {
            filtered = filtered.filter { dog in
                dog.isNeutered == neuteredMatch
            }
        }

        // Compatibility score filter (if we have user's dog and matching engine)
        if let myDog = myDog, let matchingEngine = matchingEngine {
            filtered = filtered.filter { dog in
                let score = matchingEngine.calculateMatchScore(myDog: myDog, otherDog: dog, userLocation: userLocation)
                return score.compatibilityPercentage >= currentFilters.minCompatibilityScore
            }
        }

        return filtered
    }

    // MARK: - Filter Management

    func updateFilters(_ newFilters: FilterPreferences) {
        currentFilters = newFilters
        saveFiltersToStorage()
    }

    func resetFilters() {
        currentFilters = FilterPreferences()
        saveFiltersToStorage()
    }

    func updateDistance(range: ClosedRange<Double>) {
        currentFilters.distanceRange = range
        saveFiltersToStorage()
    }

    func updateSizes(_ sizes: Set<DogProfile.DogSize>) {
        currentFilters.dogSizes = sizes
        saveFiltersToStorage()
    }

    func updateAgeRange(_ range: ClosedRange<Int>) {
        currentFilters.ageRange = range
        saveFiltersToStorage()
    }

    func updateEnergyLevels(_ levels: Set<Int>) {
        currentFilters.energyLevels = levels
        saveFiltersToStorage()
    }

    func updatePlayStyles(_ styles: Set<DogProfile.PlayStyle>) {
        currentFilters.playStylePreferences = styles
        saveFiltersToStorage()
    }

    func updateReactivities(_ reactivities: Set<DogProfile.ReactivityType>) {
        currentFilters.reactivityFilters = reactivities
        saveFiltersToStorage()
    }

    func updateGenderPreference(_ gender: FilterPreferences.GenderFilter) {
        currentFilters.genderPreference = gender
        saveFiltersToStorage()
    }

    func updateNeuteredPreference(_ neutered: FilterPreferences.NeuteredFilter) {
        currentFilters.isNeuteredPreference = neutered
        saveFiltersToStorage()
    }

    func updateMinCompatibilityScore(_ score: Int) {
        currentFilters.minCompatibilityScore = score
        saveFiltersToStorage()
    }

    // MARK: - Persistence

    private func setupFilterPersistence() {
        // Automatically save filters when they change
        $currentFilters
            .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.saveFiltersToStorage()
            }
            .store(in: &cancellables)
    }

    private func saveFiltersToStorage() {
        do {
            let data = try JSONEncoder().encode(currentFilters)
            userDefaults.set(data, forKey: filterKey)
            print("💾 Filters saved to storage")
        } catch {
            print("❌ Failed to save filters: \(error)")
        }
    }

    private func loadFiltersFromStorage() {
        guard let data = userDefaults.data(forKey: filterKey) else {
            print("📱 No saved filters found, using defaults")
            return
        }

        do {
            currentFilters = try JSONDecoder().decode(FilterPreferences.self, from: data)
            print("✅ Filters loaded from storage")
        } catch {
            print("❌ Failed to load filters: \(error), using defaults")
            currentFilters = FilterPreferences()
        }
    }

    // MARK: - Filter Statistics

    func getFilterSummary(for dogs: [DogProfile]) -> FilterSummary {
        return FilterSummary(
            totalDogs: dogs.count,
            filteredDogs: filteredDogs.count,
            activeFilters: currentFilters.activeFilterCount,
            topCompatibilityRange: getTopCompatibilityRange(),
            averageDistance: getAverageDistance(for: filteredDogs)
        )
    }

    private func getTopCompatibilityRange() -> String {
        if currentFilters.minCompatibilityScore >= 90 {
            return "Mükemmel Eşleşmeler"
        } else if currentFilters.minCompatibilityScore >= 80 {
            return "Harika Eşleşmeler"
        } else if currentFilters.minCompatibilityScore >= 70 {
            return "İyi Eşleşmeler"
        } else if currentFilters.minCompatibilityScore >= 60 {
            return "Makul Eşleşmeler"
        } else {
            return "Tüm Eşleşmeler"
        }
    }

    private func getAverageDistance(for dogs: [DogProfile]) -> Double {
        let distances = dogs.compactMap { dog -> Double? in
            guard let location = dog.location else { return nil }
            // This is a simplified calculation - in a real app, you'd use user's actual location
            return 5.0 // Placeholder average
        }
        return distances.isEmpty ? 0 : distances.reduce(0, +) / Double(distances.count)
    }
}

// MARK: - Supporting Types

struct FilterSummary {
    let totalDogs: Int
    let filteredDogs: Int
    let activeFilters: Int
    let topCompatibilityRange: String
    let averageDistance: Double

    var filterEfficiency: Double {
        return totalDogs > 0 ? Double(filteredDogs) / Double(totalDogs) : 0
    }

    var efficiencyDescription: String {
        let efficiency = filterEfficiency
        if efficiency >= 0.8 {
            return "Çok geniş filtre"
        } else if efficiency >= 0.5 {
            return "Dengeli filtre"
        } else if efficiency >= 0.2 {
            return "Seçici filtre"
        } else {
            return "Çok sıkı filtre"
        }
    }
}