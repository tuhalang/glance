//
//  MetaRow.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct MetaRow: View {
    let icon: String
    let text: String
    var isLink: Bool = false
    var url: URL?
    var onPin: (() -> Void)? = nil
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            
            if isLink, let url = url {
                Button(action: { NSWorkspace.shared.open(url) }) {
                    Text(text)
                        .font(.system(size: 12))
                        .foregroundColor(.blue)
                        .lineLimit(1)
                }
                .buttonStyle(PlainButtonStyle())
                
                if let onPin = onPin {
                    Button(action: onPin) {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.blue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(4)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .help("Pin this link")
                }
            } else {
                Text(text)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        MetaRow(icon: "mappin.circle.fill", text: "Conference Room A")
        MetaRow(icon: "person.2.fill", text: "8 attendees")
        MetaRow(
            icon: "video.fill",
            text: "https://zoom.us/j/123456",
            isLink: true,
            url: URL(string: "https://zoom.us/j/123456"),
            onPin: { print("Pin clicked") }
        )
    }
    .padding()
}
