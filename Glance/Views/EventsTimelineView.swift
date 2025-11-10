//
//  EventsTimelineView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct EventsTimelineView: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    
    var body: some View {
        VStack(spacing: 16) {
            ForEach(eventViewModel.groupedEvents) { group in
                VStack(spacing: 12) {
                    DateDivider(text: group.title)
                    
                    ForEach(group.events) { event in
                        EventCard(event: event)
                            .id(event.id)
                    }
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
    
    return EventsTimelineView()
        .environmentObject(viewModel)
        .padding()
}
