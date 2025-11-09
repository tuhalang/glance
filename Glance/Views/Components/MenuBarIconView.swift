//
//  MenuBarIconView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct MenuBarIconView: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    
    var body: some View {
        Image(systemName: iconName)
            .foregroundColor(iconColor)
    }
    
    private var iconName: String {
        "calendar"
    }
    
    private var iconColor: Color {
        if let nextEvent = eventViewModel.nextUpcomingEvent,
           let minutesUntil = eventViewModel.minutesUntilEvent(nextEvent) {
            if minutesUntil <= 5 {
                return .red
            } else if minutesUntil <= 15 {
                return .orange
            }
        }
        return .primary
    }
}

#Preview {
    MenuBarIconView()
        .environmentObject(EventViewModel())
}

