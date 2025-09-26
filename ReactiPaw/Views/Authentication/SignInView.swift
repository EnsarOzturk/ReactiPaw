//
//  SignInView.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI

struct SignInView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authManager: AuthenticationManager
    
    @State private var email = ""
    @State private var password = ""
    @State private var isPasswordVisible = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var showForgotPassword = false
    
    var isFormValid: Bool {
        !email.isEmpty && !password.isEmpty && email.contains("@")
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Text("Giriş Yap")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Hesabınıza giriş yapın")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 20)
                
                // Form Fields
                VStack(spacing: 16) {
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
                        placeholder: "Şifrenizi girin",
                        isVisible: $isPasswordVisible
                    )
                    
                    // Forgot Password
                    HStack {
                        Spacer()
                        Button("Şifremi Unuttum") {
                            showForgotPassword = true
                        }
                        .font(.subheadline)
                        .foregroundColor(.pink)
                    }
                }
                
                // Sign In Button
                Button(action: {
                    Task {
                        let success = await authManager.signIn(email: email, password: password)
                        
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
                        Text("Giriş Yap")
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
        .alert("Hata", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView()
        }
    }
}

struct ForgotPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authManager: AuthenticationManager
    
    @State private var email = ""
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Şifre Sıfırlama")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("E-posta adresinizi girin, şifre sıfırlama bağlantısı göndereceğiz")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)
                
                CustomTextField(
                    title: "E-posta",
                    text: $email,
                    placeholder: "ornek@email.com"
                )
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
                
                Button(action: {
                    Task {
                        let success = await authManager.resetPassword(email: email)
                        
                        if success {
                            alertTitle = "Başarılı"
                            alertMessage = "Şifre sıfırlama e-postası gönderildi. E-posta kutunuzu kontrol edin."
                        } else {
                            alertTitle = "Hata"
                            alertMessage = authManager.errorMessage ?? "Bilinmeyen bir hata oluştu"
                        }
                        showAlert = true
                    }
                }) {
                    Text("Sıfırlama E-postası Gönder")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(email.contains("@") ? Color.pink : Color.gray)
                        .cornerRadius(25)
                }
                .disabled(!email.contains("@"))
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("Tamam", role: .cancel) {
                if alertTitle == "Başarılı" {
                    dismiss()
                }
            }
        } message: {
            Text(alertMessage)
        }
    }
}

#Preview {
    SignInView()
}