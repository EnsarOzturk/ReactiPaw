//
//  SignUpView.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI

struct SignUpView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authManager: AuthenticationManager
    
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var displayName = ""
    @State private var isPasswordVisible = false
    @State private var isConfirmPasswordVisible = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    var isFormValid: Bool {
        !email.isEmpty && 
        !password.isEmpty && 
        !displayName.isEmpty &&
        password.count >= 6 &&
        password == confirmPassword &&
        email.contains("@")
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Text("Hesap Oluştur")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("ReactiPaw ailesine hoş geldin!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // Form Fields
                    VStack(spacing: 16) {
                        CustomTextField(
                            title: "Ad Soyad",
                            text: $displayName,
                            placeholder: "Adınız ve soyadınız"
                        )
                        
                        CustomTextField(
                            title: "E-posta",
                            text: $email,
                            placeholder: "ornek@email.com"
                        )
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        
                        CustomSecureField(
                            title: "Şifre",
                            text: $password,
                            placeholder: "En az 6 karakter",
                            isVisible: $isPasswordVisible
                        )
                        
                        CustomSecureField(
                            title: "Şifre Tekrar",
                            text: $confirmPassword,
                            placeholder: "Şifrenizi tekrar girin",
                            isVisible: $isConfirmPasswordVisible
                        )
                        
                        if password != confirmPassword && !confirmPassword.isEmpty {
                            HStack {
                                Text("Şifreler eşleşmiyor")
                                    .font(.caption)
                                    .foregroundColor(.red)
                                Spacer()
                            }
                        }
                    }
                    
                    // Sign Up Button
                    Button(action: {
                        Task {
                            let success = await authManager.signUp(
                                email: email,
                                password: password,
                                displayName: displayName
                            )
                            
                            if !success, let error = authManager.errorMessage {
                                alertMessage = error
                                showAlert = true
                            } else if success {
                                dismiss()
                            }
                        }
                    }) {
                        HStack {
                            if authManager.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .foregroundColor(.white)
                            }
                            Text("Hesap Oluştur")
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(isFormValid ? Color.pink : Color.gray)
                        .cornerRadius(25)
                    }
                    .disabled(!isFormValid || authManager.isLoading)
                    
                    Spacer()
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .alert("Hata", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
}

struct CustomTextField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            TextField(placeholder, text: $text)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(height: 44)
        }
    }
}

struct CustomSecureField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    @Binding var isVisible: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            HStack {
                if isVisible {
                    TextField(placeholder, text: $text)
                } else {
                    SecureField(placeholder, text: $text)
                }
                
                Button(action: {
                    isVisible.toggle()
                }) {
                    Image(systemName: isVisible ? "eye.slash" : "eye")
                        .foregroundColor(.gray)
                }
            }
            .textFieldStyle(RoundedBorderTextFieldStyle())
            .frame(height: 44)
        }
    }
}

#Preview {
    SignUpView()
}