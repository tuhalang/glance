//
//  NotificationOverlayView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct NotificationOverlayView: View {
    let event: Event
    let minutesUntil: Int
    let onJoin: () -> Void
    let onSnooze: () -> Void
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.orange, .red],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 64, height: 64)
                        .shadow(color: .red.opacity(0.3), radius: 12)
                    
                    Text("⚠️")
                        .font(.system(size: 32))
                }
                
                Text("Meeting Starting Soon")
                    .font(.system(size: 18, weight: .bold))
                
                Text(event.title)
                    .font(.system(size: 24, weight: .bold))
                    .multilineTextAlignment(.center)
                
                Text(timeString)
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
                
                Text("Starting in \(minutesUntil) minute\(minutesUntil == 1 ? "" : "s")")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.red)
                
                HStack(spacing: 12) {
                    Button(action: onJoin) {
                        Text("Join Now")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.blue)
                            .cornerRadius(10)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button(action: onSnooze) {
                        Text("Snooze 5m")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(10)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button(action: onDismiss) {
                        Text("Dismiss")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.clear)
                            .cornerRadius(10)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(32)
            .frame(width: 440)
            .background(
                Color(NSColor.windowBackgroundColor).opacity(0.98)
            )
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.3), radius: 30)
        }
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return "\(formatter.string(from: event.startDate)) - \(formatter.string(from: event.endDate))"
    }
}

#Preview {
    let sampleEvent = Event(
        id: "1",
        title: "Urgent Team Standup",
        startDate: Date().addingTimeInterval(60),
        endDate: Date().addingTimeInterval(600),
        location: "Conference Room A",
        url: URL(string: "https://zoom.us/j/123456"),
        attendees: 8,
        isPinned: false,
        isAutoJoined: false,
        description: nil
    )
    
    return NotificationOverlayView(
        event: sampleEvent,
        minutesUntil: 2,
        onJoin: { print("Join tapped") },
        onSnooze: { print("Snooze tapped") },
        onDismiss: { print("Dismiss tapped") }
    )
}
