//
//  MessageManager.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import Combine
import UIKit

@MainActor
class MessageManager: ObservableObject {
    private let firebaseManager = FirebaseManager.shared
    private var listeners: [ListenerRegistration] = []
    private var cancellables = Set<AnyCancellable>()

    @Published var conversations: [Conversation] = []
    @Published var activeConversation: Conversation?
    @Published var messages: [ChatMessage] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Typing indicator
    @Published var typingUsers: Set<String> = []
    private var typingTimer: Timer?

    init() {
        setupMessageListening()
    }

    deinit {
        cleanup()
    }

    // MARK: - Conversation Management

    func fetchConversations() async {
        guard let currentUser = firebaseManager.auth.currentUser else {
            errorMessage = "Kullanıcı oturumu bulunamadı"
            return
        }

        isLoading = true

        do {
            let snapshot = try await firebaseManager.firestore
                .collection("conversations")
                .whereField("participants", arrayContains: currentUser.uid)
                .whereField("isActive", isEqualTo: true)
                .order(by: "lastActivity", descending: true)
                .getDocuments()

            let fetchedConversations = try snapshot.documents.compactMap { document -> Conversation? in
                var conversation = try document.data(as: Conversation.self)

                // Fetch participant details if missing
                if conversation.participantDetails.isEmpty {
                    // This would be filled in a real implementation
                    print("⚠️ Participant details missing for conversation \(conversation.id)")
                }

                return conversation
            }

            conversations = fetchedConversations
            print("✅ Fetched \(conversations.count) conversations")

        } catch {
            errorMessage = "Sohbetler yüklenirken hata: \(error.localizedDescription)"
            print("❌ Error fetching conversations: \(error)")
        }

        isLoading = false
    }

    func createConversation(with otherUserID: String, otherUserName: String, otherUserAvatarURL: String?) async -> String? {
        guard let currentUser = firebaseManager.auth.currentUser else {
            errorMessage = "Kullanıcı oturumu bulunamadı"
            return nil
        }

        // First check if conversation already exists
        if let existingConversation = conversations.first(where: { conversation in
            conversation.participants.contains(otherUserID) && conversation.participants.contains(currentUser.uid)
        }) {
            return existingConversation.id
        }

        // Create new conversation
        let participant1 = ConversationParticipant(
            userID: currentUser.uid,
            displayName: currentUser.displayName ?? "Kullanıcı",
            avatarURL: currentUser.photoURL?.absoluteString,
            lastSeenAt: Timestamp(date: Date()),
            isTyping: false
        )

        let participant2 = ConversationParticipant(
            userID: otherUserID,
            displayName: otherUserName,
            avatarURL: otherUserAvatarURL,
            lastSeenAt: nil,
            isTyping: false
        )

        let newConversation = Conversation.createNewConversation(
            participant1: participant1,
            participant2: participant2
        )

        do {
            try await firebaseManager.firestore
                .collection("conversations")
                .document(newConversation.id)
                .setData(from: newConversation)

            // Add welcome message
            let welcomeMessage = ChatMessage.createSystemMessage(
                conversationID: newConversation.id,
                text: "Sohbet başladı! 🐕"
            )

            try await sendMessage(welcomeMessage)

            print("✅ Created new conversation: \(newConversation.id)")
            return newConversation.id

        } catch {
            errorMessage = "Sohbet oluşturulurken hata: \(error.localizedDescription)"
            print("❌ Error creating conversation: \(error)")
            return nil
        }
    }

    // MARK: - Message Management

    func sendTextMessage(_ text: String, to conversationID: String) async {
        guard let currentUser = firebaseManager.auth.currentUser else {
            errorMessage = "Kullanıcı oturumu bulunamadı"
            return
        }

        let message = ChatMessage.createTextMessage(
            conversationID: conversationID,
            senderID: currentUser.uid,
            senderName: currentUser.displayName ?? "Kullanıcı",
            senderAvatarURL: currentUser.photoURL?.absoluteString,
            text: text
        )

        await sendMessage(message)
    }

    func sendImageMessage(_ image: UIImage, to conversationID: String) async {
        guard let currentUser = firebaseManager.auth.currentUser else {
            errorMessage = "Kullanıcı oturumu bulunamadı"
            return
        }

        // First upload the image
        do {
            let imageURL = try await uploadImage(image)

            let message = ChatMessage.createImageMessage(
                conversationID: conversationID,
                senderID: currentUser.uid,
                senderName: currentUser.displayName ?? "Kullanıcı",
                senderAvatarURL: currentUser.photoURL?.absoluteString,
                imageURL: imageURL
            )

            await sendMessage(message)

        } catch {
            errorMessage = "Resim gönderilirken hata: \(error.localizedDescription)"
            print("❌ Error sending image: \(error)")
        }
    }

    private func sendMessage(_ message: ChatMessage) async {
        do {
            // Add message to Firestore
            try await firebaseManager.firestore
                .collection("conversations")
                .document(message.conversationID)
                .collection("messages")
                .document(message.id)
                .setData(from: message)

            // Update conversation's last message and activity
            try await firebaseManager.firestore
                .collection("conversations")
                .document(message.conversationID)
                .updateData([
                    "lastMessage": try Firestore.Encoder().encode(message),
                    "lastActivity": message.timestamp
                ])

            print("✅ Message sent: \(message.id)")

        } catch {
            errorMessage = "Mesaj gönderilirken hata: \(error.localizedDescription)"
            print("❌ Error sending message: \(error)")
        }
    }

    // MARK: - Real-time Message Listening

    func listenToMessages(for conversationID: String) {
        cleanup() // Remove existing listeners

        let listener = firebaseManager.firestore
            .collection("conversations")
            .document(conversationID)
            .collection("messages")
            .order(by: "timestamp", descending: false)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }

                if let error = error {
                    print("❌ Error listening to messages: \(error)")
                    self.errorMessage = "Mesajlar dinlenirken hata: \(error.localizedDescription)"
                    return
                }

                guard let documents = snapshot?.documents else { return }

                Task { @MainActor in
                    do {
                        let fetchedMessages = try documents.compactMap { document -> ChatMessage? in
                            var message = try document.data(as: ChatMessage.self)
                            // Set isFromCurrentUser property
                            if let currentUser = self.firebaseManager.auth.currentUser {
                                message = ChatMessage(
                                    id: message.id,
                                    conversationID: message.conversationID,
                                    senderID: message.senderID,
                                    senderName: message.senderName,
                                    senderAvatarURL: message.senderAvatarURL,
                                    content: message.content,
                                    timestamp: message.timestamp,
                                    status: message.status,
                                    replyTo: message.replyTo
                                )
                            }
                            return message
                        }

                        self.messages = fetchedMessages
                        print("🔄 Updated messages: \(self.messages.count)")

                    } catch {
                        print("❌ Error parsing messages: \(error)")
                        self.errorMessage = "Mesajlar işlenirken hata: \(error.localizedDescription)"
                    }
                }
            }

        listeners.append(listener)
    }

    // MARK: - Typing Indicators

    func startTyping(in conversationID: String) {
        guard let currentUser = firebaseManager.auth.currentUser else { return }

        // Update typing status in Firestore
        Task {
            do {
                try await firebaseManager.firestore
                    .collection("conversations")
                    .document(conversationID)
                    .collection("typing")
                    .document(currentUser.uid)
                    .setData([
                        "isTyping": true,
                        "timestamp": Timestamp(date: Date())
                    ])
            } catch {
                print("❌ Error updating typing status: \(error)")
            }
        }

        // Reset timer
        typingTimer?.invalidate()
        typingTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
            self?.stopTyping(in: conversationID)
        }
    }

    func stopTyping(in conversationID: String) {
        guard let currentUser = firebaseManager.auth.currentUser else { return }

        typingTimer?.invalidate()
        typingTimer = nil

        Task {
            do {
                try await firebaseManager.firestore
                    .collection("conversations")
                    .document(conversationID)
                    .collection("typing")
                    .document(currentUser.uid)
                    .delete()
            } catch {
                print("❌ Error removing typing status: \(error)")
            }
        }
    }

    // MARK: - Message Status Updates

    func markMessagesAsRead(in conversationID: String) async {
        guard let currentUser = firebaseManager.auth.currentUser else { return }

        do {
            // Update unread count in conversation
            try await firebaseManager.firestore
                .collection("conversations")
                .document(conversationID)
                .updateData([
                    "unreadCounts.\(currentUser.uid)": 0
                ])

            // Update individual message read status would be done here in a real implementation
            print("✅ Marked messages as read for conversation: \(conversationID)")

        } catch {
            print("❌ Error marking messages as read: \(error)")
        }
    }

    // MARK: - Media Upload

    private func uploadImage(_ image: UIImage) async throws -> String {
        guard let imageData = image.jpegData(compressionQuality: 0.7) else {
            throw MessageError.imageCompressionFailed
        }

        guard let currentUser = firebaseManager.auth.currentUser else {
            throw MessageError.userNotAuthenticated
        }

        let fileName = UUID().uuidString + ".jpg"
        let storageRef = firebaseManager.storage.reference()
            .child("message_images")
            .child(currentUser.uid)
            .child(fileName)

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        let _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()

        return downloadURL.absoluteString
    }

    // MARK: - Cleanup

    private func setupMessageListening() {
        // Listen for conversation updates
        // This would be implemented to listen for real-time conversation changes
    }

    private func cleanup() {
        listeners.forEach { $0.remove() }
        listeners.removeAll()
        typingTimer?.invalidate()
        typingTimer = nil
    }
}

// MARK: - Message Errors

enum MessageError: LocalizedError {
    case userNotAuthenticated
    case imageCompressionFailed
    case uploadFailed
    case conversationNotFound

    var errorDescription: String? {
        switch self {
        case .userNotAuthenticated:
            return "Kullanıcı oturumu bulunamadı"
        case .imageCompressionFailed:
            return "Resim sıkıştırma hatası"
        case .uploadFailed:
            return "Yükleme hatası"
        case .conversationNotFound:
            return "Sohbet bulunamadı"
        }
    }
}