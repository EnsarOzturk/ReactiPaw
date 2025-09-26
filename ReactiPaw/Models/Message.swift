//
//  Message.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import Foundation
import FirebaseFirestore

// MARK: - Message Models

struct ChatMessage: Codable, Identifiable {
    let id: String
    let conversationID: String
    let senderID: String
    let senderName: String
    let senderAvatarURL: String?
    let content: MessageContent
    let timestamp: Timestamp
    let status: MessageStatus
    let replyTo: String? // ID of message being replied to

    enum MessageStatus: String, CaseIterable, Codable {
        case sending = "sending"
        case sent = "sent"
        case delivered = "delivered"
        case read = "read"
        case failed = "failed"
    }

    // Computed properties
    var sentDate: Date {
        return timestamp.dateValue()
    }

    var isFromCurrentUser: Bool {
        // This would be determined by comparing with current user ID
        // For now, we'll use a placeholder logic
        return false // Will be set properly during message creation
    }
}

struct MessageContent: Codable {
    let type: MessageType
    let text: String?
    let mediaURL: String?
    let mediaThumbnailURL: String?
    let mediaFileName: String?
    let mediaFileSize: Int64?
    let location: MessageLocation?

    enum MessageType: String, CaseIterable, Codable {
        case text = "text"
        case image = "image"
        case video = "video"
        case audio = "audio"
        case location = "location"
        case system = "system" // System messages like "User joined", etc.
    }
}

struct MessageLocation: Codable {
    let latitude: Double
    let longitude: Double
    let address: String?
}

// MARK: - Conversation Models

struct Conversation: Codable, Identifiable {
    let id: String
    let participants: [String] // User IDs
    let participantDetails: [ConversationParticipant]
    let lastMessage: ChatMessage?
    let lastActivity: Timestamp
    let createdAt: Timestamp
    let isActive: Bool
    let unreadCounts: [String: Int] // UserID -> Unread count

    // Computed properties
    var lastActivityDate: Date {
        return lastActivity.dateValue()
    }

    func unreadCount(for userID: String) -> Int {
        return unreadCounts[userID] ?? 0
    }

    func otherParticipant(currentUserID: String) -> ConversationParticipant? {
        return participantDetails.first { $0.userID != currentUserID }
    }
}

struct ConversationParticipant: Codable {
    let userID: String
    let displayName: String
    let avatarURL: String?
    let lastSeenAt: Timestamp?
    let isTyping: Bool

    // Computed properties
    var lastSeenDate: Date? {
        return lastSeenAt?.dateValue()
    }
}

// MARK: - MessageKit Compatibility

// For MessageKit integration, we'll need to conform to MessageKit protocols
// This will be handled in the MessageKit-specific files

// MARK: - Message Extensions

extension ChatMessage {
    static func createTextMessage(
        conversationID: String,
        senderID: String,
        senderName: String,
        senderAvatarURL: String?,
        text: String
    ) -> ChatMessage {
        return ChatMessage(
            id: UUID().uuidString,
            conversationID: conversationID,
            senderID: senderID,
            senderName: senderName,
            senderAvatarURL: senderAvatarURL,
            content: MessageContent(
                type: .text,
                text: text,
                mediaURL: nil,
                mediaThumbnailURL: nil,
                mediaFileName: nil,
                mediaFileSize: nil,
                location: nil
            ),
            timestamp: Timestamp(date: Date()),
            status: .sending,
            replyTo: nil
        )
    }

    static func createImageMessage(
        conversationID: String,
        senderID: String,
        senderName: String,
        senderAvatarURL: String?,
        imageURL: String,
        thumbnailURL: String? = nil
    ) -> ChatMessage {
        return ChatMessage(
            id: UUID().uuidString,
            conversationID: conversationID,
            senderID: senderID,
            senderName: senderName,
            senderAvatarURL: senderAvatarURL,
            content: MessageContent(
                type: .image,
                text: nil,
                mediaURL: imageURL,
                mediaThumbnailURL: thumbnailURL,
                mediaFileName: nil,
                mediaFileSize: nil,
                location: nil
            ),
            timestamp: Timestamp(date: Date()),
            status: .sending,
            replyTo: nil
        )
    }

    static func createSystemMessage(
        conversationID: String,
        text: String
    ) -> ChatMessage {
        return ChatMessage(
            id: UUID().uuidString,
            conversationID: conversationID,
            senderID: "system",
            senderName: "System",
            senderAvatarURL: nil,
            content: MessageContent(
                type: .system,
                text: text,
                mediaURL: nil,
                mediaThumbnailURL: nil,
                mediaFileName: nil,
                mediaFileSize: nil,
                location: nil
            ),
            timestamp: Timestamp(date: Date()),
            status: .delivered,
            replyTo: nil
        )
    }
}

extension Conversation {
    static func createNewConversation(
        participant1: ConversationParticipant,
        participant2: ConversationParticipant
    ) -> Conversation {
        let id = UUID().uuidString
        let now = Timestamp(date: Date())

        return Conversation(
            id: id,
            participants: [participant1.userID, participant2.userID],
            participantDetails: [participant1, participant2],
            lastMessage: nil,
            lastActivity: now,
            createdAt: now,
            isActive: true,
            unreadCounts: [:]
        )
    }

    func conversationTitle(for currentUserID: String) -> String {
        if let otherParticipant = otherParticipant(currentUserID: currentUserID) {
            return otherParticipant.displayName
        }
        return "Sohbet"
    }

    func conversationAvatarURL(for currentUserID: String) -> String? {
        return otherParticipant(currentUserID: currentUserID)?.avatarURL
    }
}