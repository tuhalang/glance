//
//  EventViewModel.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import Foundation
// TEMPORARILY: Removed EventKit import - using Google/Outlook APIs only
import SwiftUI
import Combine
import AppKit
import UserNotifications

class EventViewModel: ObservableObject {
    @Published var events: [Event] = []
    @Published var pinnedLinks: [PinnedLink] = []
    @Published var isLoading: Bool = false
    @Published var error: String?
    @Published var nextUpcomingEvent: Event?
    @Published var calendarProviders: [any CalendarProvider] = []
    @Published var enabledProviders: [String] = []
    
    private var timer: Timer?
    private let pinnedLinksKey = "glance_pinnedLinks"
    private let enabledProvidersKey = "glance_enabledProviders"
    private let cachedEventsKey = "glance_cachedEvents"
    private let lastFetchDateKey = "glance_lastFetchDate"
    
    // Calendar providers
    private let appleProvider = AppleCalendarProvider()
    private let googleProvider = GoogleCalendarProvider()
    private let outlookProvider = OutlookCalendarProvider()
    
    // Auto-join manager
    private let autoJoinManager = AutoJoinManager.shared
    
    init() {
        loadPinnedLinks()
        loadEnabledProviders()
        setupProviders()
        loadCachedEvents() // Load cached events immediately for fast startup
        
        // Listen for auto-join notifications
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEventAutoJoined(_:)),
            name: NSNotification.Name("EventAutoJoined"),
            object: nil
        )
    }
    
    @objc private func handleEventAutoJoined(_ notification: Notification) {
        guard let eventId = notification.userInfo?["eventId"] as? String else {
            return
        }
        markEventAsAutoJoined(eventId)
    }
    
    // MARK: - Provider Setup
    
    private func setupProviders() {
        // All calendar providers
        calendarProviders = [appleProvider, googleProvider, outlookProvider]
        
        // User must manually enable providers
        if enabledProviders.isEmpty {
            enabledProviders = []
            saveEnabledProviders()
        }
        
        // Update provider enabled states
        for provider in calendarProviders {
            provider.isEnabled = enabledProviders.contains(provider.id)
        }
        
        // Auto-enable providers that are already authenticated but not enabled
        // This handles the case where user connected before auto-enable was implemented
        var madeChanges = false
        for provider in calendarProviders {
            if provider.isAuthenticated && !provider.isEnabled {
                if !enabledProviders.contains(provider.id) {
                    enabledProviders.append(provider.id)
                    madeChanges = true
                }
                provider.isEnabled = true
            }
        }
        if madeChanges {
            saveEnabledProviders()
        }
    }
    
    private func loadEnabledProviders() {
        if let data = UserDefaults.standard.data(forKey: enabledProvidersKey),
           let providers = try? JSONDecoder().decode([String].self, from: data) {
            enabledProviders = providers
        }
    }
    
    private func saveEnabledProviders() {
        if let data = try? JSONEncoder().encode(enabledProviders) {
            UserDefaults.standard.set(data, forKey: enabledProvidersKey)
        }
    }
    
    func toggleProvider(_ providerId: String) {
        guard let provider = calendarProviders.first(where: { $0.id == providerId }) else { return }
        
        if enabledProviders.contains(providerId) {
            // Disabling provider
            enabledProviders.removeAll { $0 == providerId }
            provider.isEnabled = false
            saveEnabledProviders()
            // Reload events after disabling
            refreshEvents()
        } else {
            // Enabling provider - request access first if not authenticated
            enabledProviders.append(providerId)
            provider.isEnabled = true
            saveEnabledProviders()
            
            // Request access if not authenticated
            Task {
                if !provider.isAuthenticated {
                    do {
                        try await provider.requestAccess()
                        await MainActor.run {
                            // Reload events after authentication
                            refreshEvents()
                        }
                    } catch {
                        await MainActor.run {
                            // If access denied, disable the provider
                            enabledProviders.removeAll { $0 == providerId }
                            provider.isEnabled = false
                            saveEnabledProviders()
                            self.error = "Failed to grant access to \(provider.name): \(error.localizedDescription)"
                        }
                    }
                } else {
                    // Already authenticated, just reload events
                    await MainActor.run {
                        refreshEvents()
                    }
                }
            }
        }
    }
    
    // MARK: - OAuth Callback Handlers
    
    func handleGoogleOAuthCallback(tokens: OAuthTokens) async {
        await MainActor.run {
            googleProvider.accessToken = tokens.accessToken
            googleProvider.refreshToken = tokens.refreshToken
            googleProvider.isAuthenticated = true
            googleProvider.saveTokens()
            
            // Automatically enable provider after successful authentication
            if !enabledProviders.contains("google") {
                enabledProviders.append("google")
                googleProvider.isEnabled = true
                saveEnabledProviders()
            }
        }
        // Reload events after authentication
        await loadEventsFromProviders()
    }
    
    func handleOutlookOAuthCallback(tokens: OAuthTokens) async {
        await MainActor.run {
            outlookProvider.accessToken = tokens.accessToken
            outlookProvider.refreshToken = tokens.refreshToken
            outlookProvider.isAuthenticated = true
            outlookProvider.saveTokens()
            
            // Automatically enable provider after successful authentication
            if !enabledProviders.contains("outlook") {
                enabledProviders.append("outlook")
                outlookProvider.isEnabled = true
                saveEnabledProviders()
            }
        }
        // Reload events after authentication
        await loadEventsFromProviders()
    }
    
    // MARK: - Calendar Access
    
    func requestCalendarAccess() {
        Task {
            await requestAccessForAllProviders()
        }
    }
    
    private func requestAccessForAllProviders() async {
        // Only request access for enabled providers that aren't already authenticated
        for provider in calendarProviders where provider.isEnabled && !provider.isAuthenticated {
            do {
                try await provider.requestAccess()
            } catch {
                // Log error but don't block - continue with other providers
                print("⚠️ Failed to authenticate \(provider.name): \(error.localizedDescription)")
                // Don't set global error - let individual providers handle their own errors
            }
        }
        
        // Load events after authentication attempts
        await loadEventsFromProviders()
    }
    
    func loadEvents() {
        Task {
            await loadEventsFromProviders()
        }
    }
    
    private func loadEventsFromProviders() async {
        await MainActor.run {
            isLoading = true
            error = nil
        }
        
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -1, to: Date())!
        let endDate = calendar.date(byAdding: .day, value: 7, to: Date())!
        
        var allEvents: [Event] = []
        var providerErrors: [String] = []
        
        // Load events from all enabled and authenticated providers
        for provider in calendarProviders where provider.isEnabled && provider.isAuthenticated {
            do {
                let providerEvents = try await provider.loadEvents(from: startDate, to: endDate)
                allEvents.append(contentsOf: providerEvents)
                print("✅ Loaded \(providerEvents.count) events from \(provider.name)")
            } catch {
                // Log error but continue with other providers
                let errorMsg = "Failed to load events from \(provider.name): \(error.localizedDescription)"
                print("⚠️ \(errorMsg)")
                providerErrors.append(errorMsg)
            }
        }
        
        // Sort and deduplicate events
        let sortedEvents = allEvents.sorted { $0.startDate < $1.startDate }
        let uniqueEvents = await MainActor.run {
            // Preserve isAutoJoined flag from existing events when merging
            let existingEventIds = Set(self.events.map { $0.id })
            let eventsWithPreservedFlags = sortedEvents.map { newEvent -> Event in
                if existingEventIds.contains(newEvent.id),
                   let existingEvent = self.events.first(where: { $0.id == newEvent.id }),
                   existingEvent.isAutoJoined {
                    // Preserve isAutoJoined flag from existing event
                    var updatedEvent = newEvent
                    updatedEvent.isAutoJoined = true
                    return updatedEvent
                }
                return newEvent
            }
            return removeDuplicateEvents(eventsWithPreservedFlags)
        }
        
        await MainActor.run {
            self.events = uniqueEvents
            self.updateNextUpcomingEvent()
            self.isLoading = false
            
            // Cache events locally
            self.saveCachedEvents(uniqueEvents)
            
            // Update auto-join monitoring
            self.autoJoinManager.updateMonitoredEvents(uniqueEvents)
            
            // Schedule notifications for upcoming events
            self.scheduleNotifications(for: uniqueEvents)
            
            // Only show error if no events were loaded
            if self.events.isEmpty {
                // Check if any providers are enabled and authenticated
                let hasEnabledAndAuthenticated = calendarProviders.contains { $0.isEnabled && $0.isAuthenticated }
                let hasAnyAuthenticated = calendarProviders.contains { $0.isAuthenticated }
                
                if hasEnabledAndAuthenticated {
                    // Provider is enabled and authenticated but no events
                    if !providerErrors.isEmpty {
                        // Show provider error if available
                        self.error = providerErrors.first
                    } else {
                        // No events found in date range
                        self.error = "No events found in the selected date range."
                    }
                } else if hasAnyAuthenticated {
                    // Provider is authenticated but not enabled - shouldn't happen after auto-enable, but handle it
                    self.error = "Calendar connected but not enabled. Please enable it in Settings."
                } else {
                    // No providers connected
                    self.error = "No calendar accounts connected. Please connect a calendar in Settings."
                }
            } else {
                // We have events - clear error
                self.error = nil
            }
        }
    }
    
    private func removeDuplicateEvents(_ events: [Event]) -> [Event] {
        var seen = Set<String>()
        return events.filter { event in
            if seen.contains(event.id) {
                return false
            } else {
                seen.insert(event.id)
                return true
            }
        }
    }
    
    func refreshEvents() {
        loadEvents()
    }
    
    /// Start periodic event monitoring - refetches events every 5 minutes
    /// On each refetch, events are:
    /// 1. Loaded from calendar providers
    /// 2. Saved to local cache (UserDefaults)
    /// 3. Notifications are scheduled for upcoming events
    /// 4. Auto-join monitoring is updated for live/urgent events
    func startMonitoring() {
        // Stop existing timer if any
        timer?.invalidate()
        
        // Refetch events every 5 minutes (300 seconds)
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            print("🔄 Timer triggered - refetching events from providers...")
            Task {
                await self?.loadEventsFromProviders()
            }
        }
        
        // Add timer to main run loop to ensure it fires even when app is in background
        if let timer = timer {
            RunLoop.main.add(timer, forMode: .common)
        }
        
        print("✅ Started event monitoring - will refetch every 5 minutes")
    }
    
    /// Manually trigger event refetch (useful for refresh button)
    func manualRefresh() {
        print("🔄 Manual refresh triggered")
        Task {
            await loadEventsFromProviders()
        }
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
        print("⏹️ Stopped event monitoring")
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
    
    func movePinnedLink(from source: IndexSet, to destination: Int) {
        pinnedLinks.move(fromOffsets: source, toOffset: destination)
        savePinnedLinks()
    }
    
    func openLink(_ urlString: String) {
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }
    
    // MARK: - Event Caching
    
    private func loadCachedEvents() {
        if let data = UserDefaults.standard.data(forKey: cachedEventsKey) {
            // Try to decode with new format first (with isAutoJoined)
            var cachedEvents: [CachedEvent]?
            if let decoded = try? JSONDecoder().decode([CachedEvent].self, from: data) {
                cachedEvents = decoded
            } else {
                // Fallback: decode old format and add default isAutoJoined
                struct OldCachedEvent: Codable {
                    let id: String
                    let title: String
                    let startDate: Date?
                    let endDate: Date?
                    let location: String?
                    let url: String?
                    let attendees: Int
                    let isPinned: Bool
                    let description: String?
                }
                
                if let oldEvents = try? JSONDecoder().decode([OldCachedEvent].self, from: data) {
                    cachedEvents = oldEvents.map { old in
                        CachedEvent(
                            id: old.id,
                            title: old.title,
                            startDate: old.startDate,
                            endDate: old.endDate,
                            location: old.location,
                            url: old.url,
                            attendees: old.attendees,
                            isPinned: old.isPinned,
                            isAutoJoined: false, // Default to false for old cached events
                            description: old.description
                        )
                    }
                }
            }
            
            guard let cachedEvents = cachedEvents else { return }
            
            // Get joined events from AutoJoinManager to sync isAutoJoined flag
            let joinedEventIds = Set(AutoJoinManager.shared.getJoinedEventIds())
            
            // Convert cached events back to Event objects
            let events = cachedEvents.compactMap { cached -> Event? in
                guard let startDate = cached.startDate,
                      let endDate = cached.endDate else { return nil }
                
                // Check if event was auto-joined (from cache or AutoJoinManager)
                let wasAutoJoined = cached.isAutoJoined || joinedEventIds.contains(cached.id)
                
                return Event(
                    id: cached.id,
                    title: cached.title,
                    startDate: startDate,
                    endDate: endDate,
                    location: cached.location,
                    url: cached.url != nil ? URL(string: cached.url!) : nil,
                    attendees: cached.attendees,
                    isPinned: cached.isPinned,
                    isAutoJoined: wasAutoJoined,
                    description: cached.description
                )
            }
            self.events = events
            self.updateNextUpcomingEvent()
            print("📦 Loaded \(events.count) cached events")
        }
    }
    
    private func saveCachedEvents(_ events: [Event]) {
        let cachedEvents = events.map { event in
            CachedEvent(
                id: event.id,
                title: event.title,
                startDate: event.startDate,
                endDate: event.endDate,
                location: event.location,
                url: event.url?.absoluteString,
                attendees: event.attendees,
                isPinned: event.isPinned,
                isAutoJoined: event.isAutoJoined,
                description: event.description
            )
        }
        
        if let data = try? JSONEncoder().encode(cachedEvents) {
            UserDefaults.standard.set(data, forKey: cachedEventsKey)
            UserDefaults.standard.set(Date(), forKey: lastFetchDateKey)
            print("💾 Cached \(events.count) events")
        }
    }
    
    /// Mark an event as auto-joined and update cache
    func markEventAsAutoJoined(_ eventId: String) {
        guard let index = events.firstIndex(where: { $0.id == eventId }) else {
            return
        }
        
        events[index].isAutoJoined = true
        saveCachedEvents(events)
        print("✅ Marked event \(eventId) as auto-joined")
    }
    
    // MARK: - Notification Scheduling
    
    private func scheduleNotifications(for events: [Event]) {
        // Cancel all existing notifications first
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        
        // Get notification settings
        let settings = SettingsViewModel()
        let notificationTimings: [Int] = [
            settings.notification15min ? 15 : nil,
            settings.notification10min ? 10 : nil,
            settings.notification5min ? 5 : nil,
            settings.notification2min ? 2 : nil
        ].compactMap { $0 }
        
        guard !notificationTimings.isEmpty else {
            print("ℹ️ No notification timings enabled")
            return
        }
        
        let now = Date()
        var scheduledCount = 0
        
        for event in events {
            // Only schedule for future events
            guard event.startDate > now else { continue }
            
            for minutesBefore in notificationTimings {
                let notificationDate = event.startDate.addingTimeInterval(-Double(minutesBefore * 60))
                
                // Only schedule if notification time is in the future
                guard notificationDate > now else { continue }
                
                let content = UNMutableNotificationContent()
                content.title = "Meeting Starting Soon"
                content.subtitle = event.title
                content.body = "Starting in \(minutesBefore) minute\(minutesBefore == 1 ? "" : "s")"
                content.sound = settings.notificationSound ? .default : nil
                content.userInfo = ["eventId": event.id, "eventTitle": event.title]
                
                // Calculate time interval until notification
                let timeInterval = notificationDate.timeIntervalSinceNow
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: false)
                
                let request = UNNotificationRequest(
                    identifier: "\(event.id)_\(minutesBefore)min",
                    content: content,
                    trigger: trigger
                )
                
                UNUserNotificationCenter.current().add(request) { error in
                    if let error = error {
                        print("❌ Failed to schedule notification for \(event.title): \(error)")
                    } else {
                        scheduledCount += 1
                        print("✅ Scheduled notification for '\(event.title)' at \(minutesBefore) min before (in \(Int(timeInterval/60)) min)")
                    }
                }
            }
        }
        
        print("📅 Scheduled \(scheduledCount) notifications for \(events.filter { $0.startDate > now }.count) upcoming events")
    }
    
    // Reference to NotificationViewModel for scheduling (optional - notifications work independently)
    private weak var notificationViewModel: NotificationViewModel?
    
    func setNotificationViewModel(_ viewModel: NotificationViewModel) {
        self.notificationViewModel = viewModel
    }
}

// MARK: - Cached Event Model

struct CachedEvent: Codable {
    let id: String
    let title: String
    let startDate: Date?
    let endDate: Date?
    let location: String?
    let url: String?
    let attendees: Int
    let isPinned: Bool
    let isAutoJoined: Bool
    let description: String?
}
