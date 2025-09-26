//
//  MapDiscoveryView.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import SwiftUI
import MapKit
import CoreLocation

struct MapDiscoveryView: View {
    @StateObject private var locationManager = LocationManager()
    @StateObject private var dogProfileManager = DogProfileManager()
    @StateObject private var filterManager = FilterManager()

    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784), // Istanbul default
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )

    @State private var nearbyDogs: [DogProfile] = []
    @State private var selectedDog: DogProfile?
    @State private var showDogDetail = false
    @State private var showFilterView = false
    @State private var searchRadius: Double = 5.0 // km
    @State private var showRadiusSettings = false
    @State private var isLoadingDogs = false

    var body: some View {
        NavigationView {
            ZStack {
                // Map View
                Map(coordinateRegion: $region, showsUserLocation: true, annotationItems: nearbyDogs) { dog in
                    MapAnnotation(coordinate: dog.coordinate) {
                        DogMapPin(dog: dog) {
                            selectedDog = dog
                            showDogDetail = true
                        }
                    }
                }
                .onAppear {
                    setupLocation()
                }
                .onChange(of: locationManager.location) { location in
                    if let location = location {
                        updateRegion(for: location)
                        loadNearbyDogs()
                    }
                }

                // Search radius overlay
                if locationManager.location != nil {
                    RadiusOverlay(center: region.center, radiusInKm: searchRadius)
                        .allowsHitTesting(false)
                }

                // Controls overlay
                VStack {
                    // Header controls
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Yakındaki Köpekler")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)
                                .shadow(color: .white, radius: 2)

                            HStack {
                                Text("\(nearbyDogs.count) köpek bulundu")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .shadow(color: .white, radius: 2)

                                if filterManager.currentFilters.hasActiveFilters {
                                    Text("• \(filterManager.currentFilters.activeFilterCount) filtre")
                                        .font(.caption)
                                        .foregroundColor(.blue)
                                        .shadow(color: .white, radius: 2)
                                }
                            }
                        }

                        Spacer()

                        // Filter button
                        Button(action: {
                            showFilterView = true
                        }) {
                            ZStack {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.title3)

                                if filterManager.currentFilters.hasActiveFilters {
                                    Circle()
                                        .fill(Color.red)
                                        .frame(width: 8, height: 8)
                                        .offset(x: 6, y: -6)
                                }
                            }
                            .foregroundColor(.blue)
                            .padding(8)
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(8)
                            .shadow(radius: 2)
                        }

                        // Radius control button
                        Button(action: {
                            showRadiusSettings.toggle()
                        }) {
                            VStack(spacing: 2) {
                                Image(systemName: "circle.dashed")
                                    .font(.title3)
                                Text("\(String(format: "%.0f", searchRadius))km")
                                    .font(.caption2)
                            }
                            .foregroundColor(.blue)
                            .padding(8)
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(8)
                            .shadow(radius: 2)
                        }

                        // Location button
                        Button(action: {
                            centerOnUserLocation()
                        }) {
                            Image(systemName: "location.fill")
                                .font(.title3)
                                .foregroundColor(.blue)
                                .padding(8)
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(8)
                                .shadow(radius: 2)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)

                    Spacer()

                    // Bottom loading indicator
                    if isLoadingDogs {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Köpekler yükleniyor...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.white.opacity(0.9))
                        .cornerRadius(12)
                        .shadow(radius: 2)
                        .padding(.bottom, 100)
                    }
                }

                // Location permission prompt
                if !locationManager.isLocationEnabled {
                    LocationPermissionView(locationManager: locationManager)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showDogDetail) {
                if let dog = selectedDog {
                    DogDetailView(dogProfile: dog)
                }
            }
            .sheet(isPresented: $showRadiusSettings) {
                RadiusSettingsView(searchRadius: $searchRadius, onRadiusChanged: {
                    loadNearbyDogs()
                })
            }
            .sheet(isPresented: $showFilterView) {
                FilterView(currentFilters: filterManager.currentFilters) { newFilters in
                    filterManager.updateFilters(newFilters)
                    loadNearbyDogs()
                }
            }
        }
    }

    // MARK: - Helper Methods

    private func setupLocation() {
        locationManager.requestLocationPermission()
    }

    private func updateRegion(for location: CLLocation) {
        withAnimation(.easeInOut(duration: 1.0)) {
            region = MKCoordinateRegion(
                center: location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
        }
    }

    private func centerOnUserLocation() {
        if let location = locationManager.getCurrentLocation() {
            updateRegion(for: location)
        } else {
            locationManager.requestLocationPermission()
        }
    }

    private func loadNearbyDogs() {
        guard let userLocation = locationManager.getCurrentLocation() else { return }

        isLoadingDogs = true

        Task {
            do {
                let geoPoint = GeoPoint(latitude: userLocation.coordinate.latitude,
                                      longitude: userLocation.coordinate.longitude)
                let allDogs = try await dogProfileManager.fetchNearbyDogs(userLocation: geoPoint, radiusKm: searchRadius)

                // Get user's dog for compatibility filtering
                await dogProfileManager.fetchUserDogs()
                let myDog = dogProfileManager.userDogs.first

                await MainActor.run {
                    // Apply filters
                    let filteredDogs = filterManager.applyFilters(
                        to: allDogs,
                        userLocation: userLocation,
                        myDog: myDog
                    )

                    self.nearbyDogs = filteredDogs
                    self.isLoadingDogs = false
                    print("🗺️ Map: Loaded \(filteredDogs.count) dogs after filtering (from \(allDogs.count) total)")
                }
            } catch {
                print("Failed to load nearby dogs: \(error)")
                await MainActor.run {
                    self.isLoadingDogs = false
                }
            }
        }
    }
}

// MARK: - Supporting Views

struct DogMapPin: View {
    let dog: DogProfile
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                // Pin background
                Circle()
                    .fill(Color.white)
                    .frame(width: 50, height: 50)
                    .shadow(radius: 4)

                // Dog photo
                AsyncImage(url: URL(string: dog.photos.first ?? "")) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Image(systemName: "pawprint.fill")
                        .font(.title3)
                        .foregroundColor(.pink)
                }
                .frame(width: 40, height: 40)
                .clipShape(Circle())

                // Active indicator
                if dog.isActive {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 12, height: 12)
                        .offset(x: 15, y: -15)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                                .frame(width: 12, height: 12)
                        )
                        .offset(x: 15, y: -15)
                }
            }
        }
        .scaleEffect(0.8)
    }
}

struct RadiusOverlay: View {
    let center: CLLocationCoordinate2D
    let radiusInKm: Double

    var body: some View {
        Circle()
            .stroke(Color.blue.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
            .fill(Color.blue.opacity(0.1))
            .frame(width: radiusToPixels, height: radiusToPixels)
            .position(centerToPosition)
    }

    private var radiusToPixels: CGFloat {
        // Approximate conversion: 1km ≈ 111 pixels at zoom level (this is a simplification)
        return CGFloat(radiusInKm * 20) // Adjust multiplier based on zoom
    }

    private var centerToPosition: CGPoint {
        // This is simplified - in a real app, you'd convert coordinates to screen position
        return CGPoint(x: UIScreen.main.bounds.width / 2, y: UIScreen.main.bounds.height / 2)
    }
}

struct LocationPermissionView: View {
    @ObservedObject var locationManager: LocationManager

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "location.slash")
                .font(.system(size: 60))
                .foregroundColor(.red.opacity(0.7))

            VStack(spacing: 8) {
                Text("Konum İzni Gerekli")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Yakındaki köpekleri görmek için konum iznine ihtiyacımız var")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button("Konum İznini Ver") {
                locationManager.requestLocationPermission()
            }
            .font(.headline)
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.blue)
            .cornerRadius(12)

            if let error = locationManager.locationError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
            }
        }
        .padding()
        .background(Color.white.opacity(0.95))
        .cornerRadius(20)
        .shadow(radius: 10)
        .padding()
    }
}

struct RadiusSettingsView: View {
    @Binding var searchRadius: Double
    let onRadiusChanged: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                VStack(spacing: 16) {
                    Text("Arama Mesafesi")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Kaç km uzaklıktaki köpekleri görmek istiyorsunuz?")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 20) {
                    Text("\(String(format: "%.0f", searchRadius)) km")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)

                    Slider(value: $searchRadius, in: 1...50, step: 1) {
                        Text("Mesafe")
                    } minimumValueLabel: {
                        Text("1km")
                            .font(.caption)
                    } maximumValueLabel: {
                        Text("50km")
                            .font(.caption)
                    }
                    .accentColor(.blue)
                }

                // Quick selection buttons
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                    ForEach([2, 5, 10, 15, 25, 50], id: \.self) { distance in
                        Button("\(distance)km") {
                            searchRadius = Double(distance)
                        }
                        .font(.subheadline)
                        .foregroundColor(searchRadius == Double(distance) ? .white : .blue)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(searchRadius == Double(distance) ? Color.blue : Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                }

                Button("Uygula") {
                    onRadiusChanged()
                    dismiss()
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Color.blue)
                .cornerRadius(12)

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Extensions

extension DogProfile {
    var coordinate: CLLocationCoordinate2D {
        if let location = location {
            return CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
        }
        // Default to Istanbul if no location
        return CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784)
    }
}

#Preview {
    MapDiscoveryView()
}