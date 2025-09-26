//
//  MainTabView.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI
import FirebaseFirestore

struct MainTabView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Discover Tab
            SwipeStackView()
                .tabItem {
                    Image(systemName: selectedTab == 0 ? "heart.fill" : "heart")
                    Text("Keşfet")
                }
                .tag(0)
            
            // Map Tab
            MapDiscoveryView()
                .tabItem {
                    Image(systemName: selectedTab == 1 ? "map.fill" : "map")
                    Text("Harita")
                }
                .tag(1)
            
            // Messages Tab
            ConversationListView()
                .tabItem {
                    Image(systemName: selectedTab == 2 ? "message.fill" : "message")
                    Text("Mesajlar")
                }
                .tag(2)
            
            // Profile Tab
            ProfileView()
                .tabItem {
                    Image(systemName: selectedTab == 3 ? "person.fill" : "person")
                    Text("Profil")
                }
                .tag(3)
        }
        .accentColor(.pink)
    }
}

// Placeholder Views for Tabs

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}



struct ProfileView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var dogProfileManager: DogProfileManager

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Profile Header
                    VStack(spacing: 12) {
                        AsyncImage(url: URL(string: authManager.user?.profileImageURL ?? "")) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 40))
                                        .foregroundColor(.gray)
                                )
                        }
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())

                        Text(authManager.user?.displayName ?? "Kullanıcı")
                            .font(.title2)
                            .fontWeight(.semibold)

                        if let bio = authManager.user?.bio {
                            Text(bio)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }

                    // Dogs Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Köpeklerim")
                                .font(.title3)
                                .fontWeight(.semibold)

                            Spacer()

                            NavigationLink(destination: DogProfileSetupView()) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.pink)
                            }
                        }

                        if dogProfileManager.userDogs.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "pawprint.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray.opacity(0.6))

                                Text("Henüz köpek profili oluşturmadınız")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)

                                NavigationLink(destination: DogProfileSetupView()) {
                                    Text("Köpek Profili Oluştur")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 24)
                                        .padding(.vertical, 12)
                                        .background(Color.pink)
                                        .cornerRadius(20)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 32)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(dogProfileManager.userDogs) { dog in
                                        DogProfileCard(dog: dog)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }

                    Spacer(minLength: 50)

                    // Sign Out Button
                    Button(action: {
                        authManager.signOut()
                    }) {
                        Text("Çıkış Yap")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Color.red)
                            .cornerRadius(25)
                    }
                    .padding(.horizontal)
                }
                .padding()
            }
            .navigationTitle("Profil")
        }
        .task {
            await dogProfileManager.fetchUserDogs()
        }
    }
}

struct DogProfileCard: View {
    let dog: DogProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Dog Photo
            AsyncImage(url: URL(string: dog.photos.first ?? "")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .overlay(
                        Image(systemName: "pawprint")
                            .font(.title)
                            .foregroundColor(.gray)
                    )
            }
            .frame(width: 120, height: 120)
            .cornerRadius(12)

            // Dog Info
            VStack(alignment: .leading, spacing: 4) {
                Text(dog.name)
                    .font(.headline)
                    .foregroundColor(.primary)

                Text(dog.breed)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("\(dog.age) yaş")
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack(spacing: 2) {
                    ForEach(0..<dog.energyLevel, id: \.self) { _ in
                        Image(systemName: "bolt.fill")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                    ForEach(dog.energyLevel..<5, id: \.self) { _ in
                        Image(systemName: "bolt")
                            .font(.caption2)
                            .foregroundColor(.gray.opacity(0.4))
                    }
                }
            }
        }
        .frame(width: 120)
    }
}

#Preview {
    MainTabView()
}
