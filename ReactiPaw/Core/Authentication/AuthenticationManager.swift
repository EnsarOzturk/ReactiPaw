//
//  AuthenticationManager_Firebase.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import Foundation
import FirebaseAuth
import Combine

class AuthenticationManager: ObservableObject {
    @Published var user: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var cancellables = Set<AnyCancellable>()
    private let firebaseManager = FirebaseManager.shared

    init() {
        print("🔄 AuthenticationManager initializing...")

        // Ensure Firebase is configured before setting up listeners
        DispatchQueue.main.async { [weak self] in
            self?.setupAuthStateListener()
            self?.setupProfileUpdateListener()
            print("✅ AuthenticationManager initialized")
        }
    }
    
    private func setupAuthStateListener() {
        firebaseManager.auth.addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.isAuthenticated = user != nil

                if user == nil {
                    self?.user = nil
                    print("🔄 User signed out")
                } else {
                    print("🔄 User signed in: \(user?.uid ?? "unknown")")
                    // Automatically fetch user data when authenticated
                    Task {
                        await self?.fetchCurrentUser()
                    }
                }
            }
        }
    }
    
    // MARK: - Email/Password Authentication
    
    @MainActor
    func signUp(email: String, password: String, displayName: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await firebaseManager.auth.createUser(withEmail: email, password: password)
            
            // Update display name
            let changeRequest = result.user.createProfileChangeRequest()
            changeRequest.displayName = displayName
            try await changeRequest.commitChanges()
            
            // Create user document in Firestore
            let newUser = User(
                id: result.user.uid,
                email: email,
                displayName: displayName,
                bio: nil,
                profileImageURL: nil,
                location: nil,
                city: nil,
                dateOfBirth: nil,
                isProfileCompleted: false,
                createdAt: Date(),
                updatedAt: Date()
            )
            
            try await createUserDocument(user: newUser)
            
            self.isLoading = false
            return true
            
        } catch {
            self.isLoading = false
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    @MainActor
    func signIn(email: String, password: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        do {
            try await firebaseManager.auth.signIn(withEmail: email, password: password)
            self.isLoading = false
            return true
        } catch {
            self.isLoading = false
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    func signOut() {
        do {
            try firebaseManager.auth.signOut()
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = error.localizedDescription
            }
        }
    }
    
    @MainActor
    func resetPassword(email: String) async -> Bool {
        do {
            try await firebaseManager.auth.sendPasswordReset(withEmail: email)
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    // MARK: - Firestore Operations
    
    private func createUserDocument(user: User) async throws {
        guard let userId = user.id else { return }
        
        try firebaseManager.firestore
            .collection("users")
            .document(userId)
            .setData(from: user)
    }
    
    @MainActor
    func fetchCurrentUser() async {
        guard let currentUser = firebaseManager.auth.currentUser else {
            print("❌ No current user found")
            self.user = nil
            return
        }

        print("🔄 Fetching user data for UID: \(currentUser.uid)")

        do {
            let document = try await firebaseManager.firestore
                .collection("users")
                .document(currentUser.uid)
                .getDocument()

            print("📄 Document exists: \(document.exists)")

            if document.exists {
                print("📋 Document data: \(document.data() ?? [:])")

                let user = try document.data(as: User.self)
                self.user = user
                print("✅ User data fetched successfully:")
                print("  - ID: \(user.id ?? "nil")")
                print("  - Email: \(user.email)")
                print("  - Display Name: \(user.displayName)")
                print("  - Profile Completed: \(user.isProfileCompleted)")
                print("  - Bio: \(user.bio ?? "nil")")
                print("  - City: \(user.city ?? "nil")")

                self.errorMessage = nil
            } else {
                print("❌ User document does not exist in Firestore")

                // Create a basic user document if it doesn't exist
                print("🔄 Creating basic user document...")
                let newUser = User(
                    id: currentUser.uid,
                    email: currentUser.email ?? "",
                    displayName: currentUser.displayName ?? "",
                    isProfileCompleted: false,
                    createdAt: Date(),
                    updatedAt: Date()
                )

                try await createUserDocument(user: newUser)
                self.user = newUser
                print("✅ Basic user document created")
            }
        } catch {
            print("❌ Failed to fetch user: \(error)")
            print("Error details: \(error.localizedDescription)")
            self.errorMessage = error.localizedDescription
        }
    }
    
    private func setupProfileUpdateListener() {
        NotificationCenter.default.publisher(for: .userProfileUpdated)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.fetchCurrentUser()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Offline Profile Support

    func markProfileAsCompleted() async {
        print("🚀 Marking profile as completed (offline-first)")

        await MainActor.run {
            if var currentUser = self.user {
                currentUser.isProfileCompleted = true
                self.user = currentUser
                print("✅ Profile marked as completed in memory")
            } else {
                print("⚠️ No current user found, creating temporary user for offline mode")

                // Create temporary user for offline mode
                if let firebaseUser = firebaseManager.auth.currentUser {
                    let tempUser = User(
                        id: firebaseUser.uid,
                        email: firebaseUser.email ?? "",
                        displayName: firebaseUser.displayName ?? "User",
                        isProfileCompleted: true
                    )
                    self.user = tempUser
                    print("✅ Temporary user created with completed profile")
                }
            }
        }
    }
}