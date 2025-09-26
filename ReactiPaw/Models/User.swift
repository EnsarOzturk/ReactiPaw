//
//  User.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import Foundation
import FirebaseFirestore

struct User: Identifiable, Codable {
    @DocumentID var id: String?
    let email: String
    let displayName: String
    let bio: String?
    let profileImageURL: String?
    let location: GeoPoint?
    let city: String?
    @ServerTimestamp var dateOfBirth: Timestamp?
    var isProfileCompleted: Bool
    @ServerTimestamp var createdAt: Timestamp?
    @ServerTimestamp var updatedAt: Timestamp?

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case displayName
        case bio
        case profileImageURL
        case location
        case city
        case dateOfBirth
        case isProfileCompleted
        case createdAt
        case updatedAt
    }

    // Custom initializer for creating new users
    init(id: String? = nil,
         email: String,
         displayName: String,
         bio: String? = nil,
         profileImageURL: String? = nil,
         location: GeoPoint? = nil,
         city: String? = nil,
         dateOfBirth: Date? = nil,
         isProfileCompleted: Bool = false,
         createdAt: Date? = nil,
         updatedAt: Date? = nil) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.bio = bio
        self.profileImageURL = profileImageURL
        self.location = location
        self.city = city
        self.dateOfBirth = dateOfBirth != nil ? Timestamp(date: dateOfBirth!) : nil
        self.isProfileCompleted = isProfileCompleted
        self.createdAt = createdAt != nil ? Timestamp(date: createdAt!) : nil
        self.updatedAt = updatedAt != nil ? Timestamp(date: updatedAt!) : nil
    }
}