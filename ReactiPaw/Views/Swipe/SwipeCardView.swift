//
//  SwipeCardView.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import SwiftUI

struct SwipeCardView: View {
    let dogProfile: DogProfile
    let matchScore: MatchScore?

    @State private var offset = CGSize.zero
    @State private var rotation: Double = 0
    @State private var opacity: Double = 1

    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void
    let onTap: () -> Void

    private let swipeThreshold: CGFloat = 100

    var body: some View {
        ZStack {
            // Main card background
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)

            VStack(spacing: 0) {
                // Dog photo section
                ZStack(alignment: .topTrailing) {
                    dogPhotoSection

                    // Match score badge
                    if let score = matchScore {
                        CompatibilityBadge(score: score)
                            .padding(12)
                    }
                }

                // Info section
                dogInfoSection
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))

            // Overlay indicators
            overlayIndicators
        }
        .frame(width: 320, height: 500)
        .offset(offset)
        .rotationEffect(.degrees(rotation))
        .opacity(opacity)
        .onTapGesture {
            onTap()
        }
        .gesture(
            DragGesture()
                .onChanged { value in
                    offset = value.translation
                    rotation = Double(value.translation.x / 10)
                }
                .onEnded { value in
                    handleSwipeEnd(value: value)
                }
        )
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: offset)
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: rotation)
    }

    private var dogPhotoSection: some View {
        AsyncImage(url: URL(string: dogProfile.photos.first ?? "")) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .overlay(
                    Image(systemName: "photo")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                )
        }
        .frame(height: 350)
        .clipped()
    }

    private var dogInfoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(dogProfile.name)
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                Text("\(dogProfile.age) yaş")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text(dogProfile.breed)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Text(dogProfile.size.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.2))
                    .foregroundColor(.blue)
                    .cornerRadius(8)
            }

            if !dogProfile.story.isEmpty {
                Text(dogProfile.story)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            // Energy level and play styles
            HStack {
                EnergyLevelView(level: dogProfile.energyLevel)

                Spacer()

                if !dogProfile.playStyle.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(dogProfile.playStyle.prefix(2), id: \.self) { style in
                            Text(style.playStyleEmoji)
                                .font(.caption)
                        }
                    }
                }
            }
        }
        .padding(16)
    }

    private var overlayIndicators: some View {
        ZStack {
            // Like indicator (right swipe)
            if offset.width > 50 {
                VStack {
                    HStack {
                        Spacer()
                        Text("❤️ BEĞEN")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                            .padding()
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(10)
                        Spacer()
                    }
                    Spacer()
                }
                .opacity(min(Double(offset.width / 100), 1.0))
            }

            // Pass indicator (left swipe)
            if offset.width < -50 {
                VStack {
                    HStack {
                        Spacer()
                        Text("❌ GEÇ")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                            .padding()
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(10)
                        Spacer()
                    }
                    Spacer()
                }
                .opacity(min(Double(-offset.width / 100), 1.0))
            }
        }
    }

    private func handleSwipeEnd(value: DragGesture.Value) {
        let swipeDistance = value.translation.width

        if swipeDistance > swipeThreshold {
            // Swipe right - Like
            swipeRight()
        } else if swipeDistance < -swipeThreshold {
            // Swipe left - Pass
            swipeLeft()
        } else {
            // Return to center
            returnToCenter()
        }
    }

    private func swipeRight() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            offset = CGSize(width: 500, height: 0)
            rotation = 15
            opacity = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            onSwipeRight()
        }
    }

    private func swipeLeft() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            offset = CGSize(width: -500, height: 0)
            rotation = -15
            opacity = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            onSwipeLeft()
        }
    }

    private func returnToCenter() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            offset = .zero
            rotation = 0
        }
    }
}

// MARK: - Supporting Views

struct CompatibilityBadge: View {
    let score: MatchScore

    var body: some View {
        HStack(spacing: 4) {
            Text(score.compatibilityLevel.emoji)
                .font(.caption)

            Text("\(score.compatibilityPercentage)%")
                .font(.caption)
                .fontWeight(.bold)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(backgroundColorForScore)
                .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
        )
        .foregroundColor(.white)
    }

    private var backgroundColorForScore: Color {
        switch score.compatibilityLevel {
        case .perfect: return .green
        case .excellent: return .blue
        case .good: return .orange
        case .fair: return Color(red: 0.9, green: 0.7, blue: 0.2) // Custom yellow-orange
        case .poor: return .red
        }
    }
}

struct EnergyLevelView: View {
    let level: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { index in
                Circle()
                    .fill(index <= level ? Color.orange : Color.gray.opacity(0.3))
                    .frame(width: 8, height: 8)
            }
        }
    }
}

// MARK: - Extensions

extension DogProfile.DogSize {
    var displayName: String {
        switch self {
        case .toy: return "Oyuncak"
        case .small: return "Küçük"
        case .medium: return "Orta"
        case .large: return "Büyük"
        case .giant: return "Dev"
        }
    }
}

extension DogProfile.PlayStyle {
    var emoji: String {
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

#Preview {
    SwipeCardView(
        dogProfile: DogProfile(
            id: "preview",
            ownerID: "owner1",
            name: "Buddy",
            breed: "Golden Retriever",
            age: 3,
            size: .medium,
            energyLevel: 4,
            reactivityTypes: [],
            playStyle: [.playful, .social],
            photos: [],
            story: "Çok sevimli ve oyuncu bir köpek. Parkta koşmayı ve diğer köpeklerle oynamayı çok seviyor.",
            isNeutered: true,
            gender: .male,
            weight: 25.0,
            location: nil,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date()
        ),
        matchScore: MatchScore(
            totalScore: 85,
            maxScore: 100,
            compatibilityPercentage: 85,
            breakdowns: MatchBreakdown(
                sizeScore: 20,
                energyScore: 15,
                playStyleScore: 18,
                distanceScore: 12,
                ageCompatibilityScore: 10,
                reactivityScore: 10
            )
        ),
        onSwipeLeft: {},
        onSwipeRight: {},
        onTap: {}
    )
    .padding()
}