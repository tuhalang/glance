//
//  ButtonStyles.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.blue)
            .cornerRadius(6)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}

struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.primary)
            .frame(width: 28, height: 28)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(14)
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
    }
}

