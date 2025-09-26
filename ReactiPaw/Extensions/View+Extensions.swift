//
//  View+Extensions.swift
//  ReactiPaw
//
//  Created by Ensar on 10.09.2025.
//

import SwiftUI

extension View {
    // MARK: - Card Style
    func cardStyle() -> some View {
        self
            .background(Color(.systemBackground))
            .cornerRadius(Constants.UI.cornerRadius)
            .shadow(color: .black.opacity(0.1), radius: Constants.UI.shadowRadius, x: 0, y: 2)
    }
    
    // MARK: - Primary Button Style
    func primaryButtonStyle(isEnabled: Bool = true) -> some View {
        self
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(isEnabled ? Color.pink : Color.gray)
            .cornerRadius(25)
    }
    
    // MARK: - Secondary Button Style
    func secondaryButtonStyle() -> some View {
        self
            .foregroundColor(.pink)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 25)
                    .stroke(Color.pink, lineWidth: 2)
            )
    }
    
    // MARK: - Keyboard Dismiss
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    // MARK: - Conditional Modifier
    @ViewBuilder func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}