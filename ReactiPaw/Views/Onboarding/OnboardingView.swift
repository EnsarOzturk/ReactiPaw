//
//  OnboardingView.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var currentPage = 0
    
    let pages = [
        OnboardingPage(
            title: "Yakındaki Köpekleri Keşfet",
            subtitle: "Çevrendeki köpek dostlarını bul ve tanış",
            imageName: "location.fill",
            color: .blue
        ),
        OnboardingPage(
            title: "Uyumlu Eşleşmeler",
            subtitle: "Köpek kişiliklerine göre en uygun arkadaşları bul",
            imageName: "heart.fill",
            color: .pink
        ),
        OnboardingPage(
            title: "Güvenli Buluşmalar",
            subtitle: "Diğer köpek sahipleriyle güvenli ortamda tanış",
            imageName: "shield.fill",
            color: .green
        ),
        OnboardingPage(
            title: "Sosyal Ağ",
            subtitle: "Köpek dostları topluluğuna katıl",
            imageName: "person.3.fill",
            color: .purple
        )
    ]
    
    var body: some View {
        VStack {
            // Page Indicator
            HStack {
                ForEach(0..<pages.count, id: \.self) { index in
                    Circle()
                        .fill(index == currentPage ? Color.pink : Color.gray.opacity(0.3))
                        .frame(width: 8, height: 8)
                        .scaleEffect(index == currentPage ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.3), value: currentPage)
                }
                
                Spacer()
                
                Button("Atla") {
                    print("🔄 Onboarding: Atla butonuna basıldı")
                    completeOnboarding()
                }
                .font(.subheadline)
                .foregroundColor(.secondary)
            }
            .padding()
            
            // Content
            TabView(selection: $currentPage) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                    OnboardingPageView(page: page)
                        .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            
            // Navigation Buttons
            HStack {
                if currentPage > 0 {
                    Button("Geri") {
                        withAnimation {
                            currentPage -= 1
                        }
                    }
                    .font(.headline)
                    .foregroundColor(.pink)
                } else {
                    Spacer()
                }
                
                Spacer()
                
                Button(currentPage == pages.count - 1 ? "Başla" : "İleri") {
                    if currentPage == pages.count - 1 {
                        print("🔄 Onboarding: Başla butonuna basıldı")
                        completeOnboarding()
                    } else {
                        withAnimation {
                            currentPage += 1
                        }
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 30)
                .padding(.vertical, 12)
                .background(Color.pink)
                .cornerRadius(25)
            }
            .padding()
        }
    }

    private func completeOnboarding() {
        print("✅ Onboarding completed")

        // Sign out any existing user to ensure fresh start
        if authManager.isAuthenticated {
            print("🔄 Signing out existing user for fresh onboarding")
            authManager.signOut()
        }

        // Mark onboarding as completed
        hasCompletedOnboarding = true
        print("  - Onboarding marked as completed")
        print("  - Should navigate to AuthenticationView next")
    }
}

struct OnboardingPage {
    let title: String
    let subtitle: String
    let imageName: String
    let color: Color
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            Image(systemName: page.imageName)
                .font(.system(size: 80))
                .foregroundColor(page.color)
            
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text(page.subtitle)
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    OnboardingView()
}