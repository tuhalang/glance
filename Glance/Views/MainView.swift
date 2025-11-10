//
//  MainView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct MainView: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    @State private var scrollTarget: String?
    
    var body: some View {
        VStack(spacing: 0) {
            HeaderView()
            Divider()
            
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        PinnedLinksSection()
                        
                        if eventViewModel.isLoading {
                            ProgressView()
                                .padding()
                        } else if let error = eventViewModel.error {
                            VStack(spacing: 12) {
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.system(size: 32))
                                    .foregroundColor(.orange)
                                
                                Text("Calendar Access Issue")
                                    .font(.headline)
                                
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                
                                VStack(spacing: 8) {
                                    Text("Please connect your calendar account in Settings")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    
                                    Button("Refresh") {
                                        eventViewModel.loadEvents()
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                            .padding(40)
                            .frame(maxWidth: .infinity)
                        } else {
                            EventsTimelineView()
                        }
                    }
                    .padding()
                }
                .onAppear {
                    scrollToCurrentEvent(proxy: proxy)
                }
            }
        }
        .frame(width: 360, height: 600)
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    private func scrollToCurrentEvent(proxy: ScrollViewProxy) {
        if let currentEvent = eventViewModel.events.first(where: { $0.status == .urgent || $0.status == .soon }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation {
                    proxy.scrollTo(currentEvent.id, anchor: .center)
                }
            }
        }
    }
}

#Preview {
    let viewModel = EventViewModel()
    viewModel.events = [
        Event(id: "1", title: "Team Standup", startDate: Date().addingTimeInterval(300), endDate: Date().addingTimeInterval(900), location: "Conference Room A", url: URL(string: "https://zoom.us/j/123456"), attendees: 8, isPinned: false, isAutoJoined: false, description: nil),
        Event(id: "2", title: "Project Review", startDate: Date().addingTimeInterval(3600), endDate: Date().addingTimeInterval(7200), location: nil, url: nil, attendees: 5, isPinned: false, isAutoJoined: false, description: nil),
    ]
    viewModel.pinnedLinks = [
        PinnedLink(id: UUID(), name: "Daily Standup", url: "https://zoom.us/j/123456", icon: "🎯"),
    ]
    
    return MainView()
        .environmentObject(viewModel)
}
