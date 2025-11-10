//
//  EventCard.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct EventCard: View {
    let event: Event
    @EnvironmentObject var eventViewModel: EventViewModel
    @State private var isHovered = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Circle()
                    .fill(event.status.color)
                    .frame(width: 8, height: 8)
                    .shadow(color: event.status == .live ? event.status.color.opacity(0.6) : .clear, radius: 4)
                
                Text(timeString)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                
                if event.status == .live {
                    LiveBadge()
                } else if event.status == .urgent {
                    UrgentBadge()
                }
                
                Spacer()
            }
            
            Text(event.title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.primary)
                .lineLimit(2)
            
            // Description (if available)
            if let description = event.description, !description.isEmpty {
                Text(description)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .lineLimit(3)
                    .padding(.top, 2)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                if let url = event.url {
                    MetaRow(
                        icon: "video.fill",
                        text: url.absoluteString,
                        isLink: true,
                        url: url,
                        onPin: {
                            pinEventLink()
                        }
                    )
                }
                
                if let location = event.location {
                    MetaRow(icon: "mappin.circle.fill", text: location)
                }
                
                if event.attendees > 0 {
                    MetaRow(icon: "person.2.fill", text: "\(event.attendees) attendees")
                }
            }
        }
        .padding(14)
        .background(event.status == .past ? Color.secondary.opacity(0.05) : Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(borderColor, lineWidth: 2)
        )
        .opacity(event.status == .past ? 0.6 : 1.0)
        .scaleEffect(isFocused ? 1.02 : 1.0)
        .shadow(color: shadowColor, radius: isFocused ? 12 : 0)
        .animation(.spring(response: 0.3), value: isFocused)
        .onHover { hovering in
            isHovered = hovering
        }
        .contextMenu {
            EventContextMenu(event: event)
                .environmentObject(eventViewModel)
        }
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        formatter.timeZone = TimeZone.current // Ensure local timezone
        formatter.locale = Locale.current // Use current locale for 12/24 hour format
        return "\(formatter.string(from: event.startDate)) - \(formatter.string(from: event.endDate))"
    }
    
    private var isFocused: Bool {
        event.status == .urgent || event.status == .soon
    }
    
    private var borderColor: Color {
        switch event.status {
        case .urgent: return .red
        case .soon: return .orange
        case .live: return .green
        default: return .clear
        }
    }
    
    private var shadowColor: Color {
        switch event.status {
        case .urgent: return .red.opacity(0.3)
        case .soon: return .orange.opacity(0.3)
        default: return .clear
        }
    }
    
    private func pinEventLink() {
        guard let url = event.url else { return }
        
        // Check if this URL is already pinned
        let urlString = url.absoluteString
        if eventViewModel.pinnedLinks.contains(where: { $0.url == urlString }) {
            // Already pinned - could show feedback here if needed
            return
        }
        
        // Create a pinned link from the event
        let pinnedLink = PinnedLink(
            id: UUID(),
            name: event.title,
            url: urlString,
            icon: "📌"
        )
        
        // Add to pinned links
        eventViewModel.addPinnedLink(pinnedLink)
    }
}

#Preview {
    let sampleEvent = Event(
        id: "1",
        title: "Team Standup",
        startDate: Date().addingTimeInterval(300),
        endDate: Date().addingTimeInterval(900),
        location: "Conference Room A",
        url: URL(string: "https://zoom.us/j/123456"),
        attendees: 8,
        isPinned: false,
        isAutoJoined: false,
        description: "Daily sync meeting to discuss progress and blockers"
    )
    
    return EventCard(event: sampleEvent)
        .padding()
}
