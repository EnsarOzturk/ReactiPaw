//
//  LocationManager.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import Foundation
import CoreLocation
import Combine

@MainActor
class LocationManager: NSObject, ObservableObject {
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isLocationEnabled = false
    @Published var locationError: String?

    private let locationManager = CLLocationManager()
    private var cancellables = Set<AnyCancellable>()

    override init() {
        super.init()
        setupLocationManager()
    }

    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 50 // Update every 50 meters

        // Check initial authorization status
        authorizationStatus = locationManager.authorizationStatus
        updateLocationEnabledStatus()
    }

    func requestLocationPermission() {
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            locationError = "Konum erişimi reddedildi. Ayarlar'dan izni etkinleştirin."
        case .authorizedAlways, .authorizedWhenInUse:
            startLocationUpdates()
        @unknown default:
            locationError = "Bilinmeyen konum durumu."
        }
    }

    func startLocationUpdates() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            requestLocationPermission()
            return
        }

        guard CLLocationManager.locationServicesEnabled() else {
            locationError = "Konum servisleri devre dışı."
            return
        }

        locationManager.startUpdatingLocation()
    }

    func stopLocationUpdates() {
        locationManager.stopUpdatingLocation()
    }

    func getCurrentLocation() -> CLLocation? {
        return location ?? locationManager.location
    }

    private func updateLocationEnabledStatus() {
        isLocationEnabled = (authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways) && CLLocationManager.locationServicesEnabled()
    }

    // MARK: - Distance Calculations

    func distance(from location1: CLLocation, to location2: CLLocation) -> Double {
        return location1.distance(from: location2) / 1000.0 // Convert to kilometers
    }

    func isLocationWithinRadius(_ targetLocation: CLLocation, radius: Double) -> Bool {
        guard let currentLocation = getCurrentLocation() else { return false }
        let distanceInKm = distance(from: currentLocation, to: targetLocation)
        return distanceInKm <= radius
    }

    // MARK: - Geohash-like functionality for efficient location queries

    func generateLocationHash(for location: CLLocation, precision: Int = 8) -> String {
        // Simple geohash implementation for location indexing
        let lat = location.coordinate.latitude
        let lon = location.coordinate.longitude

        return "\(Int(lat * 1000000))_\(Int(lon * 1000000))"
    }

    func boundingBox(center: CLLocation, radiusInKm: Double) -> (minLat: Double, maxLat: Double, minLon: Double, maxLon: Double) {
        let earthRadiusKm = 6371.0
        let latDelta = radiusInKm / earthRadiusKm * (180.0 / .pi)
        let lonDelta = radiusInKm / (earthRadiusKm * cos(center.coordinate.latitude * .pi / 180.0)) * (180.0 / .pi)

        return (
            minLat: center.coordinate.latitude - latDelta,
            maxLat: center.coordinate.latitude + latDelta,
            minLon: center.coordinate.longitude - lonDelta,
            maxLon: center.coordinate.longitude + lonDelta
        )
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let newLocation = locations.last else { return }

        Task { @MainActor in
            self.location = newLocation
            self.locationError = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.locationError = "Konum alınamadı: \(error.localizedDescription)"
            print("Location error: \(error)")
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        Task { @MainActor in
            self.authorizationStatus = status
            self.updateLocationEnabledStatus()

            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                self.startLocationUpdates()
            case .denied, .restricted:
                self.locationError = "Konum erişimi reddedildi."
            case .notDetermined:
                break
            @unknown default:
                self.locationError = "Bilinmeyen konum durumu."
            }
        }
    }
}