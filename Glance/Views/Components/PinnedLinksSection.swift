//
//  PinnedLinksSection.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct PinnedLinksSection: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    @State private var isExpanded: Bool = true
    
    var body: some View {
        VStack(spacing: 0) {
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Text("📌 QUICK LINKS")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.blue)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.blue)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                }
                .padding()
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            
            if isExpanded {
                VStack(spacing: 8) {
                    ForEach(eventViewModel.pinnedLinks) { link in
                        PinnedLinkRow(link: link)
                    }
                    .onMove { source, destination in
                        eventViewModel.movePinnedLink(from: source, to: destination)
                    }
                }
                .padding([.horizontal, .bottom])
            }
        }
        .background(
            LinearGradient(
                colors: [Color.blue.opacity(0.1), Color.blue.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.blue, lineWidth: 2)
        )
        .padding(.bottom)
    }
}

#Preview {
    let viewModel = EventViewModel()
    viewModel.pinnedLinks = [
        PinnedLink(id: UUID(), name: "Daily Standup", url: "https://zoom.us/j/123456", icon: "🎯"),
        PinnedLink(id: UUID(), name: "War Room", url: "https://meet.google.com/war", icon: "💬"),
    ]
    
    return PinnedLinksSection()
        .environmentObject(viewModel)
        .padding()
}
