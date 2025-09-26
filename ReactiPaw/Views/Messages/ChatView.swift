//
//  ChatView.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import SwiftUI
import FirebaseAuth

struct ChatView: View {
    let conversation: Conversation
    @ObservedObject var messageManager: MessageManager

    @Environment(\.dismiss) private var dismiss
    @State private var messageText = ""
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage?
    @State private var keyboardHeight: CGFloat = 0

    private var currentUserID: String {
        return Auth.auth().currentUser?.uid ?? ""
    }

    private var otherUser: ConversationParticipant? {
        return conversation.otherParticipant(currentUserID: currentUserID)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Navigation Header
            chatHeader

            // Messages List
            messagesScrollView

            // Typing Indicator
            if !messageManager.typingUsers.isEmpty {
                typingIndicatorView
            }

            // Message Input
            messageInputView
        }
        .navigationBarHidden(true)
        .onAppear {
            messageManager.listenToMessages(for: conversation.id)
            Task {
                await messageManager.markMessagesAsRead(in: conversation.id)
            }
        }
        .onDisappear {
            messageManager.stopTyping(in: conversation.id)
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePicker(selectedImage: $selectedImage)
        }
        .onChange(of: selectedImage) { image in
            if let image = image {
                Task {
                    await messageManager.sendImageMessage(image, to: conversation.id)
                }
                selectedImage = nil
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
            if let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {
                keyboardHeight = keyboardFrame.cgRectValue.height
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardHeight = 0
        }
    }

    // MARK: - View Components

    private var chatHeader: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: { dismiss() }) {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .fontWeight(.medium)

                        AsyncImage(url: URL(string: otherUser?.avatarURL ?? "")) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                )
                        }
                        .frame(width: 32, height: 32)
                        .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 2) {
                            Text(otherUser?.displayName ?? "Kullanıcı")
                                .font(.headline)
                                .foregroundColor(.primary)

                            if let lastSeen = otherUser?.lastSeenDate {
                                Text("Son görülme: \(lastSeen, style: .relative)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .foregroundColor(.primary)

                Spacer()

                Button(action: {
                    // More options
                }) {
                    Image(systemName: "ellipsis")
                        .font(.title2)
                        .foregroundColor(.primary)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            Divider()
        }
        .background(Color(.systemBackground))
    }

    private var messagesScrollView: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(messageManager.messages) { message in
                        MessageBubbleView(
                            message: message,
                            isFromCurrentUser: message.senderID == currentUserID,
                            showSenderName: shouldShowSenderName(for: message)
                        )
                        .id(message.id)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .onChange(of: messageManager.messages.count) { _ in
                if let lastMessage = messageManager.messages.last {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        scrollProxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
        }
        .onTapGesture {
            hideKeyboard()
        }
    }

    private var typingIndicatorView: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.gray)
                        .frame(width: 4, height: 4)
                        .scaleEffect(1.0)
                        .animation(
                            Animation.easeInOut(duration: 0.6)
                                .repeatForever(autoreverses: true)
                                .delay(Double(index) * 0.2),
                            value: 1.0
                        )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.gray.opacity(0.2))
            .cornerRadius(16)

            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }

    private var messageInputView: some View {
        VStack(spacing: 0) {
            Divider()

            HStack(spacing: 12) {
                // Camera button
                Button(action: {
                    showImagePicker = true
                }) {
                    Image(systemName: "camera")
                        .font(.title2)
                        .foregroundColor(.blue)
                }

                // Text input
                HStack {
                    TextField("Mesaj yaz...", text: $messageText, axis: .vertical)
                        .textFieldStyle(PlainTextFieldStyle())
                        .lineLimit(1...5)
                        .onReceive(messageText.publisher) { _ in
                            if !messageText.isEmpty {
                                messageManager.startTyping(in: conversation.id)
                            } else {
                                messageManager.stopTyping(in: conversation.id)
                            }
                        }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(20)

                // Send button
                Button(action: sendMessage) {
                    Image(systemName: messageText.isEmpty ? "mic" : "paperplane.fill")
                        .font(.title2)
                        .foregroundColor(messageText.isEmpty ? .gray : .blue)
                }
                .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(Color(.systemBackground))
        .padding(.bottom, keyboardHeight > 0 ? 0 : 34) // Account for safe area
    }

    // MARK: - Helper Methods

    private func shouldShowSenderName(for message: ChatMessage) -> Bool {
        // In a group chat, we'd show sender names for messages from others
        // For 1-on-1 chat, we don't need sender names
        return false
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        messageText = ""
        messageManager.stopTyping(in: conversation.id)

        Task {
            await messageManager.sendTextMessage(text, to: conversation.id)
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Message Bubble View

struct MessageBubbleView: View {
    let message: ChatMessage
    let isFromCurrentUser: Bool
    let showSenderName: Bool

    var body: some View {
        HStack {
            if isFromCurrentUser {
                Spacer(minLength: 60)
            }

            VStack(alignment: isFromCurrentUser ? .trailing : .leading, spacing: 4) {
                if showSenderName && !isFromCurrentUser {
                    Text(message.senderName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)
                }

                messageBubbleContent

                HStack {
                    if isFromCurrentUser {
                        Spacer()
                    }

                    Text(message.sentDate, style: .time)
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    if isFromCurrentUser {
                        messageStatusIcon
                    }

                    if !isFromCurrentUser {
                        Spacer()
                    }
                }
                .padding(.horizontal, 4)
            }

            if !isFromCurrentUser {
                Spacer(minLength: 60)
            }
        }
    }

    private var messageBubbleContent: some View {
        Group {
            switch message.content.type {
            case .text:
                textBubble
            case .image:
                imageBubble
            case .system:
                systemBubble
            default:
                textBubble // Fallback for other types
            }
        }
    }

    private var textBubble: some View {
        Text(message.content.text ?? "")
            .font(.body)
            .foregroundColor(isFromCurrentUser ? .white : .primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isFromCurrentUser ? Color.blue : Color.gray.opacity(0.2))
            )
    }

    private var imageBubble: some View {
        AsyncImage(url: URL(string: message.content.mediaURL ?? "")) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fit)
        } placeholder: {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 200, height: 150)
                .overlay(
                    ProgressView()
                )
        }
        .frame(maxWidth: 200, maxHeight: 200)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }

    private var systemBubble: some View {
        Text(message.content.text ?? "")
            .font(.caption)
            .foregroundColor(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.1))
            )
    }

    private var messageStatusIcon: some View {
        Group {
            switch message.status {
            case .sending:
                Image(systemName: "clock")
                    .foregroundColor(.gray)
            case .sent:
                Image(systemName: "checkmark")
                    .foregroundColor(.gray)
            case .delivered:
                Image(systemName: "checkmark.circle")
                    .foregroundColor(.gray)
            case .read:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.blue)
            case .failed:
                Image(systemName: "exclamationmark.circle")
                    .foregroundColor(.red)
            }
        }
        .font(.caption2)
    }
}

// MARK: - Image Picker

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.editedImage] as? UIImage {
                parent.selectedImage = image
            } else if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }

            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview {
    ChatView(
        conversation: Conversation.createNewConversation(
            participant1: ConversationParticipant(
                userID: "user1",
                displayName: "Ayşe",
                avatarURL: nil,
                lastSeenAt: Timestamp(date: Date()),
                isTyping: false
            ),
            participant2: ConversationParticipant(
                userID: "user2",
                displayName: "Mehmet",
                avatarURL: nil,
                lastSeenAt: Timestamp(date: Date()),
                isTyping: false
            )
        ),
        messageManager: MessageManager()
    )
}