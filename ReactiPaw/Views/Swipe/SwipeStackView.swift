//
//  SwipeStackView.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import SwiftUI

struct SwipeStackView: View {
    @StateObject private var dogProfileManager = DogProfileManager()
    @StateObject private var matchingEngine = MatchingEngine()
    @StateObject private var filterManager = FilterManager()
    @State private var currentDogs: [DogProfile] = []
    @State private var currentDogsWithScores: [(DogProfile, MatchScore?)] = []
    @State private var currentIndex = 0
    @State private var isLoading = true
    @State private var showDetailView = false
    @State private var showFilterView = false
    @State private var selectedDog: DogProfile?
    @State private var myDog: DogProfile?

    private let maxVisibleCards = 3

    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color.pink.opacity(0.1), Color.blue.opacity(0.1)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack {
                    // Header
                    headerView

                    Spacer()

                    // Cards stack
                    if isLoading {
                        loadingView
                    } else if currentDogsWithScores.isEmpty {
                        emptyStateView
                    } else {
                        cardStackView
                    }

                    Spacer()

                    // Action buttons
                    actionButtonsView
                }
                .padding()
            }
            .navigationBarHidden(true)
            .onAppear {
                loadDogs()
            }
            .sheet(isPresented: $showDetailView) {
                if let dog = selectedDog {
                    DogDetailView(dogProfile: dog)
                }
            }
            .sheet(isPresented: $showFilterView) {
                FilterView(currentFilters: filterManager.currentFilters) { newFilters in
                    filterManager.updateFilters(newFilters)
                    applyFiltersAndReload()
                }
            }
        }
    }

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Keşfet")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                HStack {
                    Text("Yakındaki köpekler")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    if filterManager.currentFilters.hasActiveFilters {
                        Text("• \(filterManager.currentFilters.activeFilterCount) filtre")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }

            Spacer()

            Button(action: {
                showFilterView = true
            }) {
                ZStack {
                    Image(systemName: "slider.horizontal.3")
                        .font(.title2)
                        .foregroundColor(.primary)

                    if filterManager.currentFilters.hasActiveFilters {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 8, height: 8)
                            .offset(x: 8, y: -8)
                    }
                }
                .padding(8)
                .background(Color.white)
                .clipShape(Circle())
                .shadow(radius: 2)
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)

            Text("Yakındaki köpekler aranıyor...")
                .font(.headline)
                .foregroundColor(.secondary)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "pawprint.circle")
                .font(.system(size: 80))
                .foregroundColor(.gray)

            Text("Yakında köpek bulunamadı")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Arama kriterlerinizi genişletmeyi deneyin")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Filtreleri Güncelle") {
                // Open filters
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var cardStackView: some View {
        ZStack {
            ForEach(visibleCardIndices, id: \.self) { index in
                if index < currentDogsWithScores.count {
                    let dogWithScore = currentDogsWithScores[index]
                    SwipeCardView(
                        dogProfile: dogWithScore.0,
                        matchScore: dogWithScore.1,
                        onSwipeLeft: {
                            handleSwipeLeft(dogProfile: dogWithScore.0)
                        },
                        onSwipeRight: {
                            handleSwipeRight(dogProfile: dogWithScore.0)
                        },
                        onTap: {
                            selectedDog = dogWithScore.0
                            showDetailView = true
                        }
                    )
                    .scaleEffect(scaleForIndex(index))
                    .offset(y: offsetForIndex(index))
                    .zIndex(Double(currentDogsWithScores.count - index))
                    .opacity(opacityForIndex(index))
                }
            }
        }
    }

    private var actionButtonsView: some View {
        HStack(spacing: 40) {
            // Pass button
            Button(action: {
                if currentIndex < currentDogsWithScores.count {
                    handleSwipeLeft(dogProfile: currentDogsWithScores[currentIndex].0)
                }
            }) {
                Image(systemName: "xmark")
                    .font(.title2)
                    .foregroundColor(.red)
                    .frame(width: 60, height: 60)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(radius: 4)
            }

            // Super like button
            Button(action: {
                if currentIndex < currentDogsWithScores.count {
                    handleSuperLike(dogProfile: currentDogsWithScores[currentIndex].0)
                }
            }) {
                Image(systemName: "star.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                    .frame(width: 50, height: 50)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(radius: 4)
            }

            // Like button
            Button(action: {
                if currentIndex < currentDogsWithScores.count {
                    handleSwipeRight(dogProfile: currentDogsWithScores[currentIndex].0)
                }
            }) {
                Image(systemName: "heart.fill")
                    .font(.title2)
                    .foregroundColor(.green)
                    .frame(width: 60, height: 60)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(radius: 4)
            }
        }
        .opacity(currentDogsWithScores.isEmpty ? 0 : 1)
    }

    // MARK: - Helper Properties

    private var visibleCardIndices: [Int] {
        Array(currentIndex..<min(currentIndex + maxVisibleCards, currentDogsWithScores.count))
    }

    // MARK: - Helper Functions

    private func scaleForIndex(_ index: Int) -> CGFloat {
        let position = index - currentIndex
        return 1.0 - (CGFloat(position) * 0.05)
    }

    private func offsetForIndex(_ index: Int) -> CGFloat {
        let position = index - currentIndex
        return CGFloat(position * 10)
    }

    private func opacityForIndex(_ index: Int) -> Double {
        let position = index - currentIndex
        return position == 0 ? 1.0 : max(0.3, 1.0 - (Double(position) * 0.3))
    }

    private func loadDogs() {
        isLoading = true

        Task {
            // First get user's first dog for comparison
            await dogProfileManager.fetchUserDogs()
            myDog = dogProfileManager.userDogs.first

            // Simulate loading nearby dogs
            try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5 seconds

            await MainActor.run {
                let allDogs = createSampleDogs()

                // Apply filters first
                let filteredDogs = filterManager.applyFilters(
                    to: allDogs,
                    userLocation: nil, // In a real app, get from LocationManager
                    myDog: myDog,
                    matchingEngine: matchingEngine
                )

                // Calculate match scores if we have a dog to compare with
                if let myDog = myDog {
                    currentDogsWithScores = filteredDogs.map { dog in
                        let score = matchingEngine.calculateMatchScore(myDog: myDog, otherDog: dog)
                        return (dog, score)
                    }
                    // Sort by best matches first
                    currentDogsWithScores.sort { $0.1?.compatibilityPercentage ?? 0 > $1.1?.compatibilityPercentage ?? 0 }
                } else {
                    // No user dog, show without scores
                    currentDogsWithScores = filteredDogs.map { ($0, nil) }
                }

                currentIndex = 0
                isLoading = false
                print("✅ Loaded \(currentDogsWithScores.count) dogs after filtering (from \(allDogs.count) total)")
            }
        }
    }

    private func handleSwipeLeft(dogProfile: DogProfile) {
        print("❌ Passed: \(dogProfile.name)")
        moveToNextCard()
    }

    private func handleSwipeRight(dogProfile: DogProfile) {
        print("❤️ Liked: \(dogProfile.name)")

        // In a real app, you would:
        // 1. Save the like to backend
        // 2. Check if it's a mutual match
        // 3. If match, show match celebration and option to message

        // For demo purposes, simulate a match
        let isMatch = Bool.random() // 50% chance of match

        if isMatch {
            showMatchCelebration(with: dogProfile)
        }

        moveToNextCard()
    }

    private func showMatchCelebration(with dogProfile: DogProfile) {
        // In a real app, this would show a match celebration modal
        // and option to start messaging
        print("🎉 It's a match with \(dogProfile.name)!")

        // Here you could:
        // 1. Show a celebration animation
        // 2. Offer to start chatting
        // 3. Create a conversation automatically
    }

    private func handleSuperLike(dogProfile: DogProfile) {
        print("⭐ Super liked: \(dogProfile.name)")
        // Handle super like action
        moveToNextCard()
    }

    private func moveToNextCard() {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentIndex += 1
        }

        // Load more dogs if we're running low
        if currentIndex >= currentDogsWithScores.count - 2 {
            loadMoreDogs()
        }
    }

    private func loadMoreDogs() {
        // In a real app, this would fetch more dogs from the backend
        let moreDogs = createSampleDogs()

        // Add match scores to new dogs
        let moreDogsWithScores: [(DogProfile, MatchScore?)] = moreDogs.map { dog in
            if let myDog = myDog {
                let score = matchingEngine.calculateMatchScore(myDog: myDog, otherDog: dog)
                return (dog, score)
            } else {
                return (dog, nil)
            }
        }

        currentDogsWithScores.append(contentsOf: moreDogsWithScores)
    }

    private func applyFiltersAndReload() {
        // Reset to beginning and reload with new filters
        currentIndex = 0
        loadDogs()
    }

    private func createSampleDogs() -> [DogProfile] {
        return [
            DogProfile(
                id: UUID().uuidString,
                ownerID: "owner1",
                name: "Buddy",
                breed: "Golden Retriever",
                age: 3,
                size: .medium,
                energyLevel: 4,
                reactivityTypes: [],
                playStyle: [.playful, .social],
                photos: ["https://images.unsplash.com/photo-1552053831-71594a27632d?w=400"],
                story: "Çok sevimli ve oyuncu bir köpek. Parkta koşmayı ve diğer köpeklerle oynamayı çok seviyor.",
                isNeutered: true,
                gender: .male,
                weight: 25.0,
                location: nil,
                isActive: true,
                createdAt: Date(),
                updatedAt: Date()
            ),
            DogProfile(
                id: UUID().uuidString,
                ownerID: "owner2",
                name: "Luna",
                breed: "Labrador",
                age: 2,
                size: .medium,
                energyLevel: 5,
                reactivityTypes: [],
                playStyle: [.energetic, .playful],
                photos: ["https://images.unsplash.com/photo-1518717758536-85ae29035b6d?w=400"],
                story: "Enerjik ve neşeli bir kız köpek. Su oyunlarını çok seviyor!",
                isNeutered: true,
                gender: .female,
                weight: 28.0,
                location: nil,
                isActive: true,
                createdAt: Date(),
                updatedAt: Date()
            ),
            DogProfile(
                id: UUID().uuidString,
                ownerID: "owner3",
                name: "Max",
                breed: "German Shepherd",
                age: 4,
                size: .large,
                energyLevel: 3,
                reactivityTypes: [],
                playStyle: [.calm, .gentle],
                photos: ["https://images.unsplash.com/photo-1589941013453-ec89f33b5e95?w=400"],
                story: "Sakin ve koruyucu yapısı var. Ailesiyle vakit geçirmeyi çok seviyor.",
                isNeutered: true,
                gender: .male,
                weight: 35.0,
                location: nil,
                isActive: true,
                createdAt: Date(),
                updatedAt: Date()
            )
        ]
    }
}

#Preview {
    SwipeStackView()
}