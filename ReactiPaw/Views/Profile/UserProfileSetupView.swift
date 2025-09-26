//
//  UserProfileSetupView.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI
import PhotosUI

struct UserProfileSetupView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @StateObject private var profileManager = UserProfileManager()
    @StateObject private var robustManager = RobustFirebaseManager()
    @StateObject private var offlineManager = OfflineProfileManager()
    
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var profileImage: UIImage?
    @State private var bio = ""
    @State private var selectedProvince = ""
    @State private var dateOfBirth = Date()
    @State private var isLoading = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var currentStep = 1
    
    let totalSteps = 3
    let provinces = ["Adana", "Adıyaman", "Afyonkarahisar", "Ağrı", "Amasya", "Ankara", "Antalya", "Artvin", "Aydın", "Balıkesir", "Bilecik", "Bingöl", "Bitlis", "Bolu", "Burdur", "Bursa", "Çanakkale", "Çankırı", "Çorum", "Denizli", "Diyarbakır", "Edirne", "Elazığ", "Erzincan", "Erzurum", "Eskişehir", "Gaziantep", "Giresun", "Gümüşhane", "Hakkâri", "Hatay", "Isparta", "Mersin", "İstanbul", "İzmir", "Kars", "Kastamonu", "Kayseri", "Kırklareli", "Kırşehir", "Kocaeli", "Konya", "Kütahya", "Malatya", "Manisa", "Kahramanmaraş", "Mardin", "Muğla", "Muş", "Nevşehir", "Niğde", "Ordu", "Rize", "Sakarya", "Samsun", "Siirt", "Sinop", "Sivas", "Tekirdağ", "Tokat", "Trabzon", "Tunceli", "Şanlıurfa", "Uşak", "Van", "Yozgat", "Zonguldak", "Aksaray", "Bayburt", "Karaman", "Kırıkkale", "Batman", "Şırnak", "Bartın", "Ardahan", "Iğdır", "Yalova", "Karabük", "Kilis", "Osmaniye", "Düzce"]
    
    private var canProceedStep1: Bool {
        true // Make profile image optional
    }
    
    private var canProceedStep2: Bool {
        !bio.isEmpty && bio.count >= 10
    }
    
    private var canProceedStep3: Bool {
        let canProceed = !selectedProvince.isEmpty
        print("🔍 Step 3 validation - Province: '\(selectedProvince)', CanProceed: \(canProceed)")
        return canProceed
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Progress Bar
                VStack(spacing: 16) {
                    HStack {
                        Text("Profil Oluştur")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Spacer()
                    }
                    
                    // Progress indicator
                    HStack(spacing: 8) {
                        ForEach(1...totalSteps, id: \.self) { step in
                            Circle()
                                .fill(step <= currentStep ? Color.pink : Color.gray.opacity(0.3))
                                .frame(width: 12, height: 12)
                        }
                        
                        Spacer()
                        
                        Text("\(currentStep)/\(totalSteps)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                
                // Content
                ScrollView {
                    VStack(spacing: 24) {
                        switch currentStep {
                        case 1:
                            profilePhotoStep
                        case 2:
                            bioStep
                        case 3:
                            locationStep
                        default:
                            EmptyView()
                        }
                    }
                    .padding()
                }
                
                // Bottom Navigation
                HStack {
                    if currentStep > 1 {
                        Button("Geri") {
                            withAnimation {
                                currentStep -= 1
                            }
                        }
                        .foregroundColor(.pink)
                        .font(.headline)
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        print("🔴 TAMAMLA BUTONUNA BASILDI! Step: \(currentStep), CanProceed: \(canProceed)")
                        handleNext()
                    }) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            }
                            Text(currentStep == totalSteps ? (isLoading ? "Yükleniyor..." : "Tamamla") : "İleri")
                        }
                    }
                    .disabled(!canProceed || isLoading)
                    .foregroundColor(.white)
                    .font(.headline)
                    .frame(width: 120, height: 50)
                    .background((canProceed && !isLoading) ? Color.pink : Color.gray)
                    .cornerRadius(25)
                }
                .padding()
            }
            .navigationBarHidden(true)
        }
        .alert("Hata", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .onChange(of: selectedPhoto) { newPhoto in
            loadSelectedPhoto(newPhoto)
        }
    }
    
    private var canProceed: Bool {
        switch currentStep {
        case 1: return canProceedStep1
        case 2: return canProceedStep2
        case 3: return canProceedStep3
        default: return false
        }
    }
    
    private var profilePhotoStep: some View {
        VStack(spacing: 24) {
            Text("Profil Fotoğrafın")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
            
            Text("Diğer köpek sahipleri seni tanısın için bir profil fotoğrafı ekle (isteğe bağlı)")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            // Profile Photo Picker
            VStack {
                if let profileImage = profileImage {
                    Image(uiImage: profileImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 150, height: 150)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(Color.pink, lineWidth: 3)
                        )
                } else {
                    Circle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 150, height: 150)
                        .overlay(
                            VStack {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 30))
                                    .foregroundColor(.gray)
                                Text("Fotoğraf Ekle")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        )
                }
            }
            .onTapGesture {
                // Photo picker will be triggered here
            }
            
            VStack(spacing: 12) {
                PhotosPicker(
                    selection: $selectedPhoto,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Text("Fotoğraf Seç")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color.pink)
                        .cornerRadius(25)
                }

                Button("Atla") {
                    withAnimation {
                        currentStep += 1
                    }
                }
                .foregroundColor(.pink)
                .font(.subheadline)
            }
        }
    }
    
    private var bioStep: some View {
        VStack(spacing: 24) {
            Text("Kendini Tanıt")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Diğer köpek sahipleri seni daha iyi tanısın için kendinden bahset")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Biyografi")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextEditor(text: $bio)
                    .frame(height: 120)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.pink.opacity(0.3), lineWidth: 1)
                    )
                
                HStack {
                    Text("\(bio.count)/300")
                        .font(.caption)
                        .foregroundColor(bio.count > 300 ? .red : .secondary)
                    
                    Spacer()
                    
                    if bio.count < 10 {
                        Text("En az 10 karakter gerekli")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Doğum Tarihi")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                DatePicker(
                    "Doğum Tarihi",
                    selection: $dateOfBirth,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(WheelDatePickerStyle())
                .labelsHidden()
            }
        }
    }
    
    private var locationStep: some View {
        VStack(spacing: 24) {
            Text("Konumun")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Yakındaki köpek sahipleriyle tanışmak için il/eyaletini seç")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("İl/Eyalet")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Menu {
                    ForEach(provinces, id: \.self) { province in
                        Button(province) {
                            selectedProvince = province
                        }
                    }
                } label: {
                    HStack {
                        Text(selectedProvince.isEmpty ? "İl/Eyalet seçin" : selectedProvince)
                            .foregroundColor(selectedProvince.isEmpty ? .gray : .primary)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.down")
                            .foregroundColor(.gray)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
            }
            
            Spacer(minLength: 50)
        }
    }
    
    private func loadSelectedPhoto(_ photoItem: PhotosPickerItem?) {
        guard let photoItem = photoItem else { return }
        
        Task {
            if let data = try? await photoItem.loadTransferable(type: Data.self) {
                if let uiImage = UIImage(data: data) {
                    DispatchQueue.main.async {
                        self.profileImage = uiImage
                    }
                }
            }
        }
    }
    
    private func handleNext() {
        if currentStep < totalSteps {
            withAnimation {
                currentStep += 1
            }
        } else {
            completeProfile()
        }
    }
    
    private func completeProfile() {
        guard !isLoading else {
            print("⚠️ Complete profile called while already loading")
            return
        }

        print("🚀 Starting profile completion...")
        print("📝 Profile data:")
        print("  - Bio: \(bio)")
        print("  - Province: \(selectedProvince)")
        print("  - Date of Birth: \(dateOfBirth)")
        print("  - Has Profile Image: \(profileImage != nil)")

        Task { @MainActor in
            isLoading = true

            // STEP 1: Save offline first (GUARANTEED SUCCESS)
            print("🚀 OFFLINE-FIRST: Saving profile offline...")

            let offlineSuccess = await offlineManager.saveProfileOffline(
                bio: bio,
                city: selectedProvince,
                dateOfBirth: dateOfBirth,
                profileImageURL: nil // We'll add image later
            )

            if offlineSuccess {
                print("✅ Profile saved offline successfully!")

                // Update auth manager immediately with offline data
                await authManager.markProfileAsCompleted()

                // Force navigation by refreshing the auth state
                await authManager.fetchCurrentUser()

                isLoading = false
                print("🏁 Profile completion finished (offline-first approach)")

                // STEP 2: Try Firebase in background (optional)
                Task.detached {
                    await self.tryFirebaseUploadInBackground()
                }

            } else {
                print("❌ Even offline save failed - this should never happen")
                alertMessage = "Profil kaydetme hatası"
                showAlert = true
                isLoading = false
            }
        }
    }

    // STEP 2: Background Firebase upload (non-blocking)
    private func tryFirebaseUploadInBackground() async {
        print("🔄 Background: Attempting Firebase upload...")

        do {
            var profileImageURL: String?

            // Try to upload profile image
            if let profileImage = profileImage {
                print("📸 Background: Uploading profile image...")
                profileImageURL = await robustManager.uploadImageWithFallbacks(profileImage, path: "profile_images")
            }

            // Try to update Firestore
            print("💾 Background: Updating Firestore...")
            try await robustManager.updateUserProfileRobustly(
                bio: bio,
                city: selectedProvince,
                dateOfBirth: dateOfBirth,
                profileImageURL: profileImageURL
            )

            print("✅ Background: Firebase upload successful!")

            // Clear offline data since Firebase is working
            await MainActor.run {
                offlineManager.clearOfflineProfile()
            }

        } catch {
            print("⚠️ Background: Firebase upload failed, keeping offline data: \(error)")
            // Keep offline data as backup
        }
    }
}

#Preview {
    UserProfileSetupView()
}