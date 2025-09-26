//
//  AuthenticationView.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI

struct AuthenticationView: View {
    @State private var showSignUp = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Spacer()
                
                // Logo and App Name
                VStack(spacing: 16) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.pink)
                    
                    Text("ReactiPaw")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text("Köpek dostları için sosyal ağ")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                
                Spacer()
                
                // Authentication Buttons
                VStack(spacing: 16) {
                    Button(action: {
                        showSignUp = true
                    }) {
                        Text("Hesap Oluştur")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Color.pink)
                            .cornerRadius(25)
                    }
                    
                    NavigationLink(destination: SignInView()) {
                        Text("Giriş Yap")
                            .font(.headline)
                            .foregroundColor(.pink)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Color.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 25)
                                    .stroke(Color.pink, lineWidth: 2)
                            )
                    }
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Terms and Privacy
                VStack(spacing: 8) {
                    Text("Devam ederek şunları kabul etmiş olursunuz:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    HStack(spacing: 4) {
                        Button("Kullanım Şartları") {
                            // Handle terms tap
                        }
                        .font(.caption)
                        .foregroundColor(.pink)
                        
                        Text("ve")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Button("Gizlilik Politikası") {
                            // Handle privacy tap
                        }
                        .font(.caption)
                        .foregroundColor(.pink)
                    }
                }
                .padding(.bottom, 30)
            }
            .padding()
        }
        .sheet(isPresented: $showSignUp) {
            SignUpView()
        }
    }
}

#Preview {
    AuthenticationView()
}