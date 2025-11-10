//
//  AutoJoinCountdownView.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import SwiftUI

class CountdownViewModel: ObservableObject {
    @Published var countdown: Int = 10
}

struct AutoJoinCountdownView: View {
    let event: Event
    @ObservedObject var viewModel: CountdownViewModel
    let onJoin: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.blue, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                        .shadow(color: .blue.opacity(0.3), radius: 12)
                    
                    Text("\(viewModel.countdown)")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)
                }
                
                Text("Auto-Joining Meeting")
                    .font(.system(size: 20, weight: .bold))
                
                Text(event.title)
                    .font(.system(size: 18, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                
                Text("Joining automatically in \(viewModel.countdown) second\(viewModel.countdown == 1 ? "" : "s")...")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                
                HStack(spacing: 12) {
                    Button(action: onJoin) {
                        Text("Join Now")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button(action: onCancel) {
                        Text("Cancel")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(32)
            .frame(width: 400)
            .background(
                Color(NSColor.windowBackgroundColor).opacity(0.98)
            )
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.3), radius: 30)
        }
    }
}

#Preview {
    let viewModel = CountdownViewModel()
    let sampleEvent = Event(
        id: "1",
        title: "Team Standup Meeting",
        startDate: Date().addingTimeInterval(60),
        endDate: Date().addingTimeInterval(600),
        location: "Conference Room A",
        url: URL(string: "https://zoom.us/j/123456"),
        attendees: 8,
        isPinned: false,
        isAutoJoined: false,
        description: nil
    )
    
    return AutoJoinCountdownView(
        event: sampleEvent,
        viewModel: viewModel,
        onJoin: { print("Join now") },
        onCancel: { print("Cancel") }
    )
}

