//
//  DogProfileSetupView.swift
//  ReactiPaw
//
//  Created by Ensar on 16.09.2025.
//

import SwiftUI
import PhotosUI

struct DogProfileSetupView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var dogProfileManager: DogProfileManager
    @StateObject private var robustManager = RobustFirebaseManager()

    @State private var name = ""
    @State private var breed = ""
    @State private var age = 1
    @State private var selectedSize = DogProfile.DogSize.medium
    @State private var energyLevel = 3
    @State private var selectedPlayStyles: Set<DogProfile.PlayStyle> = []
    @State private var selectedReactivityTypes: Set<DogProfile.ReactivityType> = [.none]
    @State private var story = ""
    @State private var isVaccinated = true
    @State private var isNeutered = false
    @State private var gender: DogProfile.Gender = .male
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var dogImages: [UIImage] = []

    @State private var currentStep = 1
    @State private var isLoading = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var uploadProgress = ""

    let totalSteps = 4
    let breeds = ["Golden Retriever", "Labrador", "German Shepherd", "Bulldog", "Beagle", "Poodle", "Husky", "Chihuahua", "Karışık"]

    private var canProceedStep1: Bool {
        !name.isEmpty && !breed.isEmpty && age > 0
    }

    private var canProceedStep2: Bool {
        energyLevel >= 1 && energyLevel <= 5
    }

    private var canProceedStep3: Bool {
        !selectedPlayStyles.isEmpty
    }

    private var canProceedStep4: Bool {
        !dogImages.isEmpty && !story.isEmpty && story.count >= 10
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Progress Bar
                VStack(spacing: 16) {
                    HStack {
                        Text("Köpek Profili Oluştur")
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
                            basicInfoStep
                        case 2:
                            personalityStep
                        case 3:
                            playStyleStep
                        case 4:
                            photosAndStoryStep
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
                        handleNext()
                    }) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            }
                            Text(currentStep == totalSteps ? (isLoading ? (uploadProgress.isEmpty ? "Oluşturuluyor..." : uploadProgress) : "Tamamla") : "İleri")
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
        .onChange(of: selectedPhotos) { newPhotos in
            loadSelectedPhotos(newPhotos)
        }
    }

    private var canProceed: Bool {
        switch currentStep {
        case 1: return canProceedStep1
        case 2: return canProceedStep2
        case 3: return canProceedStep3
        case 4: return canProceedStep4
        default: return false
        }
    }

    private var basicInfoStep: some View {
        VStack(spacing: 24) {
            Text("Temel Bilgiler")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Köpeğinizin Adı")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    TextField("Örn: Buddy", text: $name)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Cins")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Menu {
                        ForEach(breeds, id: \.self) { breedOption in
                            Button(breedOption) {
                                breed = breedOption
                            }
                        }
                    } label: {
                        HStack {
                            Text(breed.isEmpty ? "Cins seçin" : breed)
                                .foregroundColor(breed.isEmpty ? .gray : .primary)

                            Spacer()

                            Image(systemName: "chevron.down")
                                .foregroundColor(.gray)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Yaş")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    HStack {
                        Text("\(age) yaş")

                        Spacer()

                        Stepper("", value: $age, in: 1...20)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Boyut")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Picker("Boyut", selection: $selectedSize) {
                        ForEach(DogProfile.DogSize.allCases, id: \.self) { size in
                            Text((size as DogProfile.DogSize).sizeDisplayName).tag(size)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }

                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Cinsiyet")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        Picker("Cinsiyet", selection: $gender) {
                            ForEach(DogProfile.Gender.allCases, id: \.self) { genderOption in
                                Text(genderOption.genderDisplayName).tag(genderOption)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }

                    Spacer()
                }
            }
        }
    }

    private var personalityStep: some View {
        VStack(spacing: 24) {
            Text("Kişilik ve Davranış")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Enerji Seviyesi: \(energyLevel)/5")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Slider(value: Binding(
                        get: { Double(energyLevel) },
                        set: { energyLevel = Int($0) }
                    ), in: 1...5, step: 1)
                    .accentColor(.pink)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Reaktivite Türleri")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 8) {
                        ForEach(DogProfile.ReactivityType.allCases, id: \.self) { reactivity in
                            Button(action: {
                                if selectedReactivityTypes.contains(reactivity) {
                                    selectedReactivityTypes.remove(reactivity)
                                } else {
                                    selectedReactivityTypes.insert(reactivity)
                                }
                            }) {
                                Text((reactivity as DogProfile.ReactivityType).reactivityDisplayName)
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(selectedReactivityTypes.contains(reactivity) ? Color.pink : Color(.systemGray5))
                                    .foregroundColor(selectedReactivityTypes.contains(reactivity) ? .white : .primary)
                                    .cornerRadius(16)
                            }
                        }
                    }
                }

                HStack {
                    VStack {
                        Toggle("Aşılı", isOn: $isVaccinated)
                        Toggle("Kısırlaştırılmış", isOn: $isNeutered)
                    }
                    Spacer()
                }
            }
        }
    }

    private var playStyleStep: some View {
        VStack(spacing: 24) {
            Text("Oyun Tarzı")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Köpeğinizin sevdiği oyun türlerini seçin")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(DogProfile.PlayStyle.allCases, id: \.self) { playStyle in
                    Button(action: {
                        if selectedPlayStyles.contains(playStyle) {
                            selectedPlayStyles.remove(playStyle)
                        } else {
                            selectedPlayStyles.insert(playStyle)
                        }
                    }) {
                        VStack(spacing: 8) {
                            Circle()
                                .fill(selectedPlayStyles.contains(playStyle) ? Color.pink : Color(.systemGray5))
                                .frame(width: 60, height: 60)
                                .overlay(
                                    Text((playStyle as DogProfile.PlayStyle).playStyleDisplayName.prefix(1))
                                        .font(.title2)
                                        .fontWeight(.bold)
                                        .foregroundColor(selectedPlayStyles.contains(playStyle) ? .white : .primary)
                                )

                            Text((playStyle as DogProfile.PlayStyle).playStyleDisplayName)
                                .font(.caption)
                                .foregroundColor(.primary)
                                .multilineTextAlignment(.center)
                        }
                    }
                }
            }
        }
    }

    private var photosAndStoryStep: some View {
        VStack(spacing: 24) {
            Text("Fotoğraflar ve Hikaye")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Fotoğraflar (En az 1, en fazla 6)")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Array(dogImages.enumerated()), id: \.offset) { index, image in
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 80, height: 80)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }

                            if dogImages.count < 6 {
                                PhotosPicker(
                                    selection: $selectedPhotos,
                                    maxSelectionCount: 6 - dogImages.count,
                                    matching: .images,
                                    photoLibrary: .shared()
                                ) {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(.systemGray5))
                                        .frame(width: 80, height: 80)
                                        .overlay(
                                            VStack {
                                                Image(systemName: "camera.fill")
                                                    .font(.title2)
                                                    .foregroundColor(.gray)
                                                Text("Ekle")
                                                    .font(.caption)
                                                    .foregroundColor(.gray)
                                            }
                                        )
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Köpeğinizin Hikayesi")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    TextEditor(text: $story)
                        .frame(height: 120)
                        .padding(8)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)

                    HStack {
                        Text("\(story.count)/500")
                            .font(.caption)
                            .foregroundColor(story.count > 500 ? .red : .secondary)

                        Spacer()

                        if story.count < 10 {
                            Text("En az 10 karakter gerekli")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                }
            }
        }
    }

    private func loadSelectedPhotos(_ photoItems: [PhotosPickerItem]) {
        for photoItem in photoItems {
            Task {
                if let data = try? await photoItem.loadTransferable(type: Data.self) {
                    if let uiImage = UIImage(data: data) {
                        DispatchQueue.main.async {
                            self.dogImages.append(uiImage)
                        }
                    }
                }
            }
        }
        selectedPhotos.removeAll()
    }

    private func handleNext() {
        if currentStep < totalSteps {
            withAnimation {
                currentStep += 1
            }
        } else {
            completeDogProfile()
        }
    }

    private func completeDogProfile() {
        guard !isLoading else {
            print("⚠️ Complete dog profile called while already loading")
            return
        }

        print("🐕 Starting dog profile completion...")
        print("📝 Dog data:")
        print("  - Name: \(name)")
        print("  - Breed: \(breed)")
        print("  - Age: \(age)")
        print("  - Size: \(selectedSize)")
        print("  - Energy Level: \(energyLevel)")
        print("  - Play Styles: \(selectedPlayStyles)")
        print("  - Story: \(story)")
        print("  - Photos count: \(dogImages.count)")

        Task { @MainActor in
            isLoading = true
            uploadProgress = ""

            do {
                // Upload dog photos
                var photoURLs: [String] = []
                print("📸 Uploading \(dogImages.count) dog photos...")

                for (index, image) in dogImages.enumerated() {
                    uploadProgress = "Fotoğraf \(index + 1)/\(dogImages.count) yükleniyor..."
                    print("📷 Uploading photo \(index + 1)/\(dogImages.count) with robust manager...")

                    if let url = await robustManager.uploadImageWithFallbacks(image, path: "dog_photos") {
                        photoURLs.append(url)
                        print("✅ Photo \(index + 1) uploaded successfully: \(url)")
                    } else {
                        print("⚠️ Photo \(index + 1) upload failed with all strategies, continuing...")
                    }
                }

                uploadProgress = "Profil oluşturuluyor..."
                print("📤 Creating dog profile with \(photoURLs.count) photos...")

                // Create dog profile (even with 0 photos if all uploads failed)
                try await dogProfileManager.createDogProfile(
                    name: name,
                    breed: breed,
                    age: age,
                    size: selectedSize,
                    energyLevel: energyLevel,
                    playStyles: Array(selectedPlayStyles),
                    reactivityTypes: Array(selectedReactivityTypes),
                    story: story,
                    isVaccinated: isVaccinated,
                    isNeutered: isNeutered,
                    gender: gender,
                    photoURLs: photoURLs
                )

                print("✅ Dog profile created successfully!")
                uploadProgress = "Tamamlanıyor..."

                // Refresh dogs list to trigger navigation
                await dogProfileManager.fetchUserDogs()
                print("🔄 Dogs list refreshed - found \(dogProfileManager.userDogs.count) dogs")

                isLoading = false
                uploadProgress = ""
                print("🏁 Dog profile completion finished successfully")

                // Add a slight delay for state propagation
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    print("📊 Final state check:")
                    print("  - Dogs count: \(dogProfileManager.userDogs.count)")
                    print("  - Should navigate: \(!dogProfileManager.userDogs.isEmpty)")
                }

            } catch {
                print("❌ Dog profile completion error: \(error)")
                print("❌ Error details: \(error.localizedDescription)")

                isLoading = false
                uploadProgress = ""
                alertMessage = "Köpek profili oluşturma hatası: \(error.localizedDescription)"
                showAlert = true
            }
        }
    }
}

#Preview {
    DogProfileSetupView()
}
