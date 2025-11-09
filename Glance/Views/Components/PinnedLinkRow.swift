//
//  PinnedLinkRow.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct PinnedLinkRow: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    let link: PinnedLink
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 12) {
            Text(link.icon)
                .font(.system(size: 20))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(link.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(link.url)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Button(action: { eventViewModel.openLink(link.url) }) {
                Text("Join")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Color.blue)
                    .cornerRadius(6)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(12)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .offset(x: isHovered ? 4 : 0)
        .shadow(color: isHovered ? Color.blue.opacity(0.3) : Color.clear, radius: 8)
        .animation(.spring(response: 0.3), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

#Preview {
    let sampleLink = PinnedLink(id: UUID(), name: "Daily Standup", url: "https://zoom.us/j/123456", icon: "🎯")
    let viewModel = EventViewModel()
    
    return PinnedLinkRow(link: sampleLink)
        .environmentObject(viewModel)
        .padding()
}
