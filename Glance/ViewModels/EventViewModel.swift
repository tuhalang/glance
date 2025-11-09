//
//  EventViewModel.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import Foundation
import EventKit
import SwiftUI

class EventViewModel: ObservableObject {
    @Published var events: [Event] = []
    @Published var pinnedLinks: [PinnedLink] = []
    @Published var isLoading: Bool = false
    @Published var error: String?
    @Published var nextUpcomingEvent: Event?
    
    private let eventStore = EKEventStore()
    private var timer: Timer?
    private let pinnedLinksKey = "glance_pinnedLinks"
    
    init() {
        loadPinnedLinks()
    }
    
    // MARK: - Calendar Access
    func requestCalendarAccess() {
        let status = EKEventStore.authorizationStatus(for: .event)
        print("📅 Calendar authorization status: \(status.rawValue)")
        
        switch status {
        case .notDetermined:
            print("📅 Requesting calendar access...")
            // Request access
            eventStore.requestFullAccessToEvents { [weak self] granted, error in
                print("📅 Calendar access granted: \(granted), error: \(error?.localizedDescription ?? "none")")
                DispatchQueue.main.async {
                    if granted {
                        self?.error = nil
                        self?.loadEvents()
                    } else {
                        // User denied access - provide helpful message
                        let errorMsg: String
                        if let error = error {
                            errorMsg = error.localizedDescription
                        } else {
                            errorMsg = "Calendar access was denied. Please grant access in System Settings > Privacy & Security > Calendars, or click the button below to open Settings."
                        }
                        print("📅 Error: \(errorMsg)")
                        self?.error = errorMsg
                    }
                }
            }
        case .fullAccess:
            print("📅 Calendar access already granted, loading events...")
            // Already granted, load events
            loadEvents()
        case .restricted, .denied:
            print("📅 Calendar access denied or restricted")
            // Access denied
            DispatchQueue.main.async {
                self.error = "Calendar access denied. Please grant access in System Settings > Privacy & Security > Calendars."
            }
        @unknown default:
            print("📅 Unknown calendar authorization status: \(status.rawValue)")
            DispatchQueue.main.async {
                self.error = "Unknown calendar authorization status: \(status.rawValue)"
            }
        }
    }
    
    func loadEvents() {
        // Check authorization status before loading
        let status = EKEventStore.authorizationStatus(for: .event)
        guard status == .fullAccess else {
            DispatchQueue.main.async {
                self.error = "Calendar access not granted. Current status: \(status.rawValue)"
                self.isLoading = false
            }
            return
        }
        
        isLoading = true
        error = nil
        
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -1, to: Date())!
        let endDate = calendar.date(byAdding: .day, value: 7, to: Date())!
        
        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: nil
        )
        
        let ekEvents = eventStore.events(matching: predicate)
        
        DispatchQueue.main.async {
            self.events = ekEvents.map { ekEvent in
                Event(
                    id: ekEvent.eventIdentifier,
                    title: ekEvent.title ?? "Untitled Event",
                    startDate: ekEvent.startDate ?? Date(),
                    endDate: ekEvent.endDate ?? Date(),
                    location: ekEvent.location,
                    url: ekEvent.url,
                    attendees: ekEvent.attendees?.count ?? 0,
                    isPinned: false
                )
            }.sorted { $0.startDate < $1.startDate }
            
            self.updateNextUpcomingEvent()
            self.isLoading = false
            
            if self.events.isEmpty {
                self.error = "No events found in the selected date range."
            }
        }
    }
    
    func refreshEvents() {
        loadEvents()
    }
    
    func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.loadEvents()
        }
    }
    
    private func updateNextUpcomingEvent() {
        nextUpcomingEvent = events.first { event in
            event.status == .urgent || event.status == .soon
        }
    }
    
    func minutesUntilEvent(_ event: Event) -> Int? {
        let now = Date()
        guard now < event.startDate else { return nil }
        return Calendar.current.dateComponents([.minute], from: now, to: event.startDate).minute
    }
    
    // MARK: - Grouped Events
    var groupedEvents: [EventGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: events) { event -> String in
            if calendar.isDateInToday(event.startDate) {
                return "Today"
            } else if calendar.isDateInYesterday(event.startDate) {
                return "Yesterday"
            } else if calendar.isDateInTomorrow(event.startDate) {
                return "Tomorrow"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "EEEE, MMM d"
                return formatter.string(from: event.startDate)
            }
        }
        
        return grouped.map { key, value in
            EventGroup(id: key, title: key, events: value.sorted { $0.startDate < $1.startDate })
        }.sorted { group1, group2 in
            guard let first1 = group1.events.first,
                  let first2 = group2.events.first else { return false }
            return first1.startDate < first2.startDate
        }
    }
    
    // MARK: - Pinned Links Management
    func loadPinnedLinks() {
        if let data = UserDefaults.standard.data(forKey: pinnedLinksKey),
           let links = try? JSONDecoder().decode([PinnedLink].self, from: data) {
            pinnedLinks = links
        } else {
            // Default pinned links
            pinnedLinks = [
                PinnedLink(id: UUID(), name: "Daily Standup", url: "https://zoom.us/j/123456", icon: "🎯"),
                PinnedLink(id: UUID(), name: "War Room", url: "https://meet.google.com/war", icon: "💬"),
                PinnedLink(id: UUID(), name: "Office Hours", url: "https://teams.microsoft.com/office", icon: "☕")
            ]
            savePinnedLinks()
        }
    }
    
    func savePinnedLinks() {
        if let data = try? JSONEncoder().encode(pinnedLinks) {
            UserDefaults.standard.set(data, forKey: pinnedLinksKey)
        }
    }
    
    func addPinnedLink(_ link: PinnedLink) {
        pinnedLinks.append(link)
        savePinnedLinks()
    }
    
    func removePinnedLink(_ link: PinnedLink) {
        pinnedLinks.removeAll { $0.id == link.id }
        savePinnedLinks()
    }
    
    func openLink(_ urlString: String) {
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }
}
