//
//  ConversationListView.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import SwiftUI
import FirebaseAuth

struct ConversationListView: View {
    @StateObject private var messageManager = MessageManager()
    @State private var showNewChatView = false
    @State private var selectedConversation: Conversation?
    @State private var showChatView = false

    private var currentUserID: String {
        return Auth.auth().currentUser?.uid ?? ""
    }

    var body: some View {
        NavigationView {
            ZStack {
                if messageManager.conversations.isEmpty && !messageManager.isLoading {
                    emptyStateView
                } else {
                    conversationsList
                }

                if messageManager.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                }
            }
            .navigationTitle("Mesajlar")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showNewChatView = true
                    }) {
                        Image(systemName: "square.and.pencil")
                            .font(.title3)
                    }
                }
            }
            .task {
                await messageManager.fetchConversations()
            }
            .refreshable {
                await messageManager.fetchConversations()
            }
            .sheet(isPresented: $showNewChatView) {
                NewChatView { userID, userName, avatarURL in
                    await startNewConversation(
                        userID: userID,
                        userName: userName,
                        avatarURL: avatarURL
                    )
                }
            }
            .fullScreenCover(isPresented: $showChatView) {
                if let conversation = selectedConversation {
                    ChatView(conversation: conversation, messageManager: messageManager)
                }
            }
            .alert("Hata", isPresented: .constant(messageManager.errorMessage != nil)) {
                Button("Tamam") {
                    messageManager.errorMessage = nil
                }
            } message: {
                Text(messageManager.errorMessage ?? "")
            }
        }
    }

    // MARK: - View Components

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "message.circle")
                .font(.system(size: 80))
                .foregroundColor(.gray.opacity(0.5))

            Text("Henüz mesajın yok")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Keşfet sekmesinden köpekleri beğenip eşleştikten sonra mesajlaşmaya başlayabilirsin!")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button("Köpekleri Keşfet") {
                // Navigate to Discover tab
                // This would be handled by parent view or app state
            }
            .font(.headline)
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.pink)
            .cornerRadius(20)
        }
        .padding()
    }

    private var conversationsList: some View {
        List {
            ForEach(messageManager.conversations) { conversation in
                ConversationRowView(
                    conversation: conversation,
                    currentUserID: currentUserID
                ) {
                    selectedConversation = conversation
                    showChatView = true
                }
            }
            .onDelete { indexSet in
                // Handle conversation deletion
                for index in indexSet {
                    let conversation = messageManager.conversations[index]
                    // In a real app, we'd call messageManager.deleteConversation(conversation.id)
                    print("Delete conversation: \(conversation.id)")
                }
            }
        }
        .listStyle(PlainListStyle())
    }

    // MARK: - Actions

    private func startNewConversation(userID: String, userName: String, avatarURL: String?) async {
        if let conversationID = await messageManager.createConversation(
            with: userID,
            otherUserName: userName,
            otherUserAvatarURL: avatarURL
        ) {
            // Find the conversation and show chat
            await messageManager.fetchConversations()
            if let conversation = messageManager.conversations.first(where: { $0.id == conversationID }) {
                selectedConversation = conversation
                showChatView = true
            }
        }
    }
}

// MARK: - Conversation Row View

struct ConversationRowView: View {
    let conversation: Conversation
    let currentUserID: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Avatar
                AsyncImage(url: URL(string: conversation.conversationAvatarURL(for: currentUserID) ?? "")) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.title2)
                                .foregroundColor(.gray)
                        )
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())

                // Content
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(conversation.conversationTitle(for: currentUserID))
                            .font(.headline)
                            .foregroundColor(.primary)
                            .lineLimit(1)

                        Spacer()

                        Text(conversation.lastActivityDate, style: .relative)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        if let lastMessage = conversation.lastMessage {
                            Text(lastMessageText(lastMessage))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        } else {
                            Text("Sohbet başladı")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .italic()
                        }

                        Spacer()

                        // Unread count
                        let unreadCount = conversation.unreadCount(for: currentUserID)
                        if unreadCount > 0 {
                            Text("\(unreadCount)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .frame(minWidth: 20, minHeight: 20)
                                .background(Color.blue)
                                .clipShape(Circle())
                        }
                    }
                }

                Spacer()
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func lastMessageText(_ message: ChatMessage) -> String {
        switch message.content.type {
        case .text:
            return message.content.text ?? ""
        case .image:
            return "📷 Fotoğraf"
        case .video:
            return "🎥 Video"
        case .audio:
            return "🎵 Sesli mesaj"
        case .location:
            return "📍 Konum"
        case .system:
            return message.content.text ?? "Sistem mesajı"
        }
    }
}

// MARK: - New Chat View

struct NewChatView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var dogProfileManager = DogProfileManager()
    @State private var searchText = ""
    @State private var matchedUsers: [User] = [] // This would come from your matching system

    let onUserSelected: (String, String, String?) async -> Void

    var body: some View {
        NavigationView {
            VStack {
                // Search bar
                SearchBar(text: $searchText, onSearchButtonClicked: {
                    // Implement user search
                })
                .padding(.horizontal)

                if matchedUsers.isEmpty {
                    // Empty state
                    VStack(spacing: 20) {
                        Image(systemName: "person.2")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.5))

                        Text("Eşleştiğin kullanıcılar")
                            .font(.title2)
                            .fontWeight(.semibold)

                        Text("Henüz kimseyle eşleşmedin. Keşfet sekmesinden köpekleri beğenip eşleşmeye başla!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding()

                    Spacer()
                } else {
                    // User list
                    List(filteredUsers) { user in
                        UserRowView(user: user) {
                            Task {
                                await onUserSelected(user.id, user.displayName, user.profileImageURL)
                                dismiss()
                            }
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Yeni Sohbet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .task {
            loadMatchedUsers()
        }
    }

    private var filteredUsers: [User] {
        if searchText.isEmpty {
            return matchedUsers
        } else {
            return matchedUsers.filter { user in
                user.displayName.localizedCaseInsensitiveContains(searchText)
            }
        }
    }

    private func loadMatchedUsers() {
        // In a real app, this would load users you've matched with
        // For now, we'll create sample data
        matchedUsers = createSampleUsers()
    }

    private func createSampleUsers() -> [User] {
        return [
            User(
                id: "user1",
                email: "user1@example.com",
                displayName: "Ayşe Yılmaz",
                bio: "Köpek sever",
                profileImageURL: nil,
                location: nil,
                isProfileCompleted: true,
                createdAt: Date(),
                updatedAt: Date()
            ),
            User(
                id: "user2",
                email: "user2@example.com",
                displayName: "Mehmet Demir",
                bio: "Golden Retriever sahibi",
                profileImageURL: nil,
                location: nil,
                isProfileCompleted: true,
                createdAt: Date(),
                updatedAt: Date()
            )
        ]
    }
}

// MARK: - User Row View

struct UserRowView: View {
    let user: User
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                AsyncImage(url: URL(string: user.profileImageURL ?? "")) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.title2)
                                .foregroundColor(.gray)
                        )
                }
                .frame(width: 40, height: 40)
                .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(user.displayName)
                        .font(.headline)
                        .foregroundColor(.primary)

                    if let bio = user.bio, !bio.isEmpty {
                        Text(bio)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Search Bar

struct SearchBar: View {
    @Binding var text: String
    let onSearchButtonClicked: () -> Void

    var body: some View {
        HStack {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Kullanıcı ara...", text: $text, onCommit: {
                    onSearchButtonClicked()
                })
                .textFieldStyle(PlainTextFieldStyle())

                if !text.isEmpty {
                    Button(action: {
                        text = ""
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(8)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
        }
    }
}

#Preview {
    ConversationListView()
}