//
//  EventContextMenu.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import SwiftUI

struct EventContextMenu: View {
    let event: Event
    @EnvironmentObject var eventViewModel: EventViewModel
    
    var body: some View {
        Group {
            // Join Meeting
            if let url = event.url, MeetingPlatformDetector.shared.isMeetingLink(url) {
                Button {
                    joinMeeting()
                } label: {
                    Label("Join Meeting", systemImage: "video.fill")
                }
                
                Divider()
            }
            
            // Copy Link
            if let url = event.url {
                Button {
                    copyLink(url)
                } label: {
                    Label("Copy Link", systemImage: "link")
                }
            }
            
            // Copy Event Details
            Button {
                copyEventDetails()
            } label: {
                Label("Copy Event Details", systemImage: "doc.on.doc")
            }
            
            Divider()
            
            // Add to Calendar (if not already in calendar)
            Button {
                addToCalendar()
            } label: {
                Label("Add to Calendar", systemImage: "calendar.badge.plus")
            }
            
            // Open in Calendar App
            Button {
                openInCalendar()
            } label: {
                Label("Open in Calendar", systemImage: "calendar")
            }
        }
    }
    
    private func joinMeeting() {
        guard let url = event.url else { return }
        AutoJoinManager.shared.joinMeeting(url: url)
    }
    
    private func copyLink(_ url: URL) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(url.absoluteString, forType: .string)
    }
    
    private func copyEventDetails() {
        let details = """
        \(event.title)
        \(formatDateRange(event.startDate, event.endDate))
        \(event.location != nil ? "Location: \(event.location!)" : "")
        \(event.attendees > 0 ? "Attendees: \(event.attendees)" : "")
        """
        
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(details, forType: .string)
    }
    
    private func addToCalendar() {
        // TODO: Implement add to calendar functionality
        // This would create a new calendar event
    }
    
    private func openInCalendar() {
        // Open the event in the default calendar app
        // For Apple Calendar, we can use event identifier
        // For other providers, we might need different approaches
    }
    
    private func formatDateRange(_ start: Date, _ end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        
        return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
    }
}

import AppKit

