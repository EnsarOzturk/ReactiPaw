//
//  DogDetailView.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import SwiftUI

struct DogDetailView: View {
    let dogProfile: DogProfile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // Photo carousel
                    photoCarousel

                    // Dog information
                    dogInformation
                        .padding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Kapat") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        // Report action
                    }) {
                        Image(systemName: "ellipsis")
                    }
                }
            }
        }
    }

    private var photoCarousel: some View {
        TabView {
            ForEach(dogProfile.photos.isEmpty ? ["placeholder"] : dogProfile.photos, id: \.self) { photoURL in
                AsyncImage(url: URL(string: photoURL)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(
                            Image(systemName: "photo")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                        )
                }
                .frame(height: 400)
                .clipped()
            }
        }
        .tabViewStyle(PageTabViewStyle())
        .frame(height: 400)
    }

    private var dogInformation: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Basic info header
            basicInfoHeader

            Divider()

            // Details sections
            detailsSection

            Divider()

            // Story section
            if !dogProfile.story.isEmpty {
                storySection
                Divider()
            }

            // Action buttons
            actionButtons
        }
    }

    private var basicInfoHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(dogProfile.name)
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Spacer()

                Text("\(dogProfile.age) yaş")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text(dogProfile.breed)
                    .font(.title3)
                    .foregroundColor(.secondary)

                Spacer()

                Text(dogProfile.size.displayName)
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.2))
                    .foregroundColor(.blue)
                    .cornerRadius(12)
            }

            // Gender and neutered status
            HStack(spacing: 16) {
                Label(dogProfile.gender.displayName, systemImage: dogProfile.gender.iconName)
                    .foregroundColor(.secondary)

                Label(dogProfile.isNeutered ? "Kısırlaştırılmış" : "Kısırlaştırılmamış",
                      systemImage: dogProfile.isNeutered ? "checkmark.circle" : "xmark.circle")
                    .foregroundColor(dogProfile.isNeutered ? .green : .orange)
            }
            .font(.subheadline)
        }
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Özellikler")
                .font(.headline)

            // Energy level
            HStack {
                Text("Enerji Seviyesi")
                    .foregroundColor(.secondary)

                Spacer()

                EnergyLevelView(level: dogProfile.energyLevel)
            }

            // Weight
            HStack {
                Text("Ağırlık")
                    .foregroundColor(.secondary)

                Spacer()

                Text("\(String(format: "%.1f", dogProfile.weight)) kg")
                    .fontWeight(.medium)
            }

            // Play styles
            if !dogProfile.playStyle.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Oyun Tarzı")
                        .foregroundColor(.secondary)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                        ForEach(dogProfile.playStyle, id: \.self) { style in
                            HStack {
                                Text(style.playStyleEmoji)
                                Text(style.playStyleDisplayName)
                                    .font(.caption)
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                        }
                    }
                }
            }

            // Reactivity types (if any)
            if !dogProfile.reactivityTypes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Reaktivite Durumu")
                        .foregroundColor(.secondary)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 1), spacing: 8) {
                        ForEach(dogProfile.reactivityTypes, id: \.self) { type in
                            HStack {
                                Image(systemName: "exclamationmark.triangle")
                                    .foregroundColor(.orange)
                                Text(type.reactivityDisplayName)
                                    .font(.caption)
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.orange.opacity(0.1))
                            .cornerRadius(8)
                        }
                    }
                }
            }
        }
    }

    private var storySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hikayesi")
                .font(.headline)

            Text(dogProfile.story)
                .font(.body)
                .foregroundColor(.secondary)
                .lineSpacing(4)
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 16) {
            Button(action: {
                // Pass action
                dismiss()
            }) {
                HStack {
                    Image(systemName: "xmark")
                    Text("Geç")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red.opacity(0.1))
                .foregroundColor(.red)
                .cornerRadius(12)
            }

            Button(action: {
                // Like action
                dismiss()
            }) {
                HStack {
                    Image(systemName: "heart.fill")
                    Text("Beğen")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.green.opacity(0.1))
                .foregroundColor(.green)
                .cornerRadius(12)
            }
        }
        .padding(.top)
    }
}

// MARK: - Extensions

extension DogProfile.Gender {
    var displayName: String {
        switch self {
        case .male: return "Erkek"
        case .female: return "Dişi"
        }
    }

    var iconName: String {
        switch self {
        case .male: return "figure.dress.line.vertical.figure"
        case .female: return "figure.dress.line.vertical.figure"
        }
    }
}

extension DogProfile.PlayStyle {
    var displayName: String {
        switch self {
        case .gentle: return "Nazik"
        case .playful: return "Oyuncu"
        case .energetic: return "Enerjik"
        case .calm: return "Sakin"
        case .social: return "Sosyal"
        case .independent: return "Bağımsız"
        }
    }
}

extension DogProfile.ReactivityType {
    var displayName: String {
        switch self {
        case .dogReactive: return "Köpeklere karşı reaktif"
        case .humanReactive: return "İnsanlara karşı reaktif"
        case .resourceGuarding: return "Kaynak koruyucu"
        case .leashReactive: return "Tasma reaktivitesi"
        case .noiseReactive: return "Ses reaktivitesi"
        case .none: return "Reaktivite yok"
        }
    }
}

#Preview {
    DogDetailView(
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
            photos: ["https://images.unsplash.com/photo-1552053831-71594a27632d?w=400"],
            story: "Çok sevimli ve oyuncu bir köpek. Parkta koşmayı ve diğer köpeklerle oynamayı çok seviyor. Ailesiyle vakit geçirmeyi çok seviyor ve yeni dostluklar kurmaya her zaman hazır.",
            isNeutered: true,
            gender: .male,
            weight: 25.0,
            location: nil,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date()
        )
    )
}