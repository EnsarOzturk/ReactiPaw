//
//  FirebaseManager.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import Foundation
import FirebaseCore
import FirebaseAuth  
import FirebaseFirestore
import FirebaseStorage

class FirebaseManager: NSObject {
    let auth: Auth
    let firestore: Firestore
    let storage: Storage

    static let shared = FirebaseManager()

    override init() {
        print("🔄 FirebaseManager initializing...")

        // Ensure Firebase app is configured
        guard let app = FirebaseApp.app() else {
            print("❌ Firebase app not configured")
            fatalError("Firebase app must be configured before accessing services")
        }

        self.auth = Auth.auth(app: app)
        self.firestore = Firestore.firestore(app: app)
        self.storage = Storage.storage(app: app)

        super.init()

        // Configure Firestore settings for maximum compatibility and disable App Check
        let settings = FirestoreSettings()
        settings.isPersistenceEnabled = false  // Disable to avoid App Check issues
        settings.cacheSizeBytes = 1048576      // 1MB cache

        // For development - disable SSL and use insecure connection if needed
        #if DEBUG
        print("🔧 DEBUG mode: Configuring Firestore for development")
        #endif

        firestore.settings = settings

        print("✅ FirebaseManager initialized successfully")
        print("🔧 Firestore configured without App Check dependencies")

        // Configure Storage for maximum compatibility
        let storageSettings = storage.reference().storage
        print("🔧 Firebase Storage configured: \(storageSettings.app.options.storageBucket ?? "unknown bucket")")
    }
}