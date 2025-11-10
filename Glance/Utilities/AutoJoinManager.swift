//
//  AutoJoinManager.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation
import Combine
import AppKit
import SwiftUI

/// Manages automatic joining of meetings
class AutoJoinManager: ObservableObject {
    static let shared = AutoJoinManager()
    
    @Published var isAutoJoinEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isAutoJoinEnabled, forKey: "glance_autoJoinEnabled")
        }
    }
    
    @Published var autoJoinDelay: TimeInterval {
        didSet {
            UserDefaults.standard.set(autoJoinDelay, forKey: "glance_autoJoinDelay")
        }
    }
    
    @Published var showNotificationBeforeJoin: Bool {
        didSet {
            UserDefaults.standard.set(showNotificationBeforeJoin, forKey: "glance_showNotificationBeforeJoin")
        }
    }
    
    private var monitoredEvents: [String: Event] = [:]
    private var joinTimers: [String: Timer] = [:]
    private var countdownWindows: [String: NSWindow] = [:]
    private var countdownTimers: [String: Timer] = [:]
    private var joinedEvents: Set<String> = [] // Track events that have already been joined
    private let detector = MeetingPlatformDetector.shared
    private let joinedEventsKey = "glance_joinedEvents"
    
    private init() {
        // Load settings
        let savedDelay = UserDefaults.standard.double(forKey: "glance_autoJoinDelay")
        let savedNotification = UserDefaults.standard.bool(forKey: "glance_showNotificationBeforeJoin")
        let notificationSet = UserDefaults.standard.bool(forKey: "glance_showNotificationBeforeJoin_set")
        
        self.isAutoJoinEnabled = UserDefaults.standard.bool(forKey: "glance_autoJoinEnabled")
        self.autoJoinDelay = savedDelay == 0 ? 0 : savedDelay // Join immediately if not set
        self.showNotificationBeforeJoin = notificationSet ? savedNotification : true // Default to true
        
        if !notificationSet {
            UserDefaults.standard.set(true, forKey: "glance_showNotificationBeforeJoin_set")
        }
        
        // Load previously joined events (to prevent re-joining after app restart)
        loadJoinedEvents()
        
        // Clean up old joined events (older than 24 hours)
        cleanupOldJoinedEvents()
    }
    
    /// Start monitoring an event for auto-join
    func startMonitoring(_ event: Event) {
        guard isAutoJoinEnabled,
              let url = event.url,
              detector.isMeetingLink(url) else {
            return
        }
        
        // Don't monitor if already monitoring, already joined, or already auto-joined
        guard monitoredEvents[event.id] == nil,
              !joinedEvents.contains(event.id),
              !event.isAutoJoined else {
            print("⚠️ Event \(event.id) already monitored, joined, or auto-joined, skipping")
            return
        }
        
        monitoredEvents[event.id] = event
        
        // Schedule join at event start time
        let joinTime = event.startDate.addingTimeInterval(autoJoinDelay)
        let timeUntilJoin = joinTime.timeIntervalSinceNow
        
        guard timeUntilJoin > 0 else {
            // Event already started, join immediately
            joinMeeting(for: event)
            return
        }
        
        // Show notification before joining if enabled
        if showNotificationBeforeJoin {
            let notificationTime = event.startDate.addingTimeInterval(-30) // 30 seconds before
            if notificationTime.timeIntervalSinceNow > 0 {
                scheduleNotification(for: event, at: notificationTime)
            }
        }
        
        // Schedule join
        let timer = Timer(fireAt: joinTime, interval: 0, target: self, selector: #selector(joinScheduledMeeting(_:)), userInfo: event.id, repeats: false)
        RunLoop.main.add(timer, forMode: .common)
        joinTimers[event.id] = timer
    }
    
    /// Stop monitoring an event
    func stopMonitoring(_ eventId: String) {
        monitoredEvents.removeValue(forKey: eventId)
        joinTimers[eventId]?.invalidate()
        joinTimers.removeValue(forKey: eventId)
        countdownWindows[eventId]?.close()
        countdownWindows.removeValue(forKey: eventId)
        countdownTimers[eventId]?.invalidate()
        countdownTimers.removeValue(forKey: eventId)
    }
    
    /// Join meeting for an event
    func joinMeeting(for event: Event) {
        guard let url = event.url else { return }
        
        // Prevent duplicate joins - check both joinedEvents set and isAutoJoined flag
        guard !joinedEvents.contains(event.id),
              !event.isAutoJoined else {
            print("⚠️ Event \(event.id) already joined or auto-joined, skipping duplicate join")
            return
        }
        
        // Mark as joined
        joinedEvents.insert(event.id)
        saveJoinedEvents()
        
        // Notify EventViewModel to mark event as auto-joined
        NotificationCenter.default.post(
            name: NSNotification.Name("EventAutoJoined"),
            object: nil,
            userInfo: ["eventId": event.id]
        )
        
        // Open the meeting URL
        NSWorkspace.shared.open(url)
        
        print("✅ Auto-joined meeting: \(event.title)")
        
        // Stop monitoring after joining
        stopMonitoring(event.id)
    }
    
    /// Manually join a meeting URL
    func joinMeeting(url: URL) {
        guard detector.isMeetingLink(url) else { return }
        NSWorkspace.shared.open(url)
    }
    
    // MARK: - Private Methods
    
    @objc private func joinScheduledMeeting(_ timer: Timer) {
        guard let eventId = timer.userInfo as? String,
              let event = monitoredEvents[eventId] else {
            return
        }
        
        // Show countdown alert before joining
        showCountdownAlert(for: event)
    }
    
    private func showCountdownAlert(for event: Event) {
        // Don't show multiple countdowns for the same event
        if countdownWindows[event.id] != nil {
            print("⚠️ Countdown already showing for event \(event.id)")
            return
        }
        
        // Don't show countdown if already joined or auto-joined
        if joinedEvents.contains(event.id) || event.isAutoJoined {
            print("⚠️ Event \(event.id) already joined or auto-joined, skipping countdown")
            stopMonitoring(event.id)
            return
        }
        
        let countdownWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 350),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        countdownWindow.backgroundColor = .clear
        countdownWindow.isOpaque = false
        countdownWindow.level = .floating
        countdownWindow.center()
        
        let countdownViewModel = CountdownViewModel()
        countdownViewModel.countdown = 10
        
        let hostingView = NSHostingView(
            rootView: AutoJoinCountdownView(
                event: event,
                viewModel: countdownViewModel,
                onJoin: {
                    self.countdownWindows[event.id]?.close()
                    self.countdownWindows.removeValue(forKey: event.id)
                    self.countdownTimers[event.id]?.invalidate()
                    self.countdownTimers.removeValue(forKey: event.id)
                    self.joinMeeting(for: event)
                },
                onCancel: {
                    self.countdownWindows[event.id]?.close()
                    self.countdownWindows.removeValue(forKey: event.id)
                    self.countdownTimers[event.id]?.invalidate()
                    self.countdownTimers.removeValue(forKey: event.id)
                    self.stopMonitoring(event.id)
                }
            )
        )
        
        countdownWindow.contentView = hostingView
        countdownWindow.makeKeyAndOrderFront(nil)
        countdownWindows[event.id] = countdownWindow
        
        // Update countdown every second
        let countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            
            DispatchQueue.main.async {
                countdownViewModel.countdown -= 1
            }
            
            if countdownViewModel.countdown <= 0 {
                timer.invalidate()
                DispatchQueue.main.async {
                    self.countdownWindows[event.id]?.close()
                    self.countdownWindows.removeValue(forKey: event.id)
                    self.countdownTimers.removeValue(forKey: event.id)
                    self.joinMeeting(for: event)
                }
            }
        }
        
        RunLoop.main.add(countdownTimer, forMode: .common)
        countdownTimers[event.id] = countdownTimer
    }
    
    private func scheduleNotification(for event: Event, at time: Date) {
        // TODO: Implement notification before join
        // This will use NotificationViewModel or UserNotifications
    }
    
    /// Update monitoring when events change
    func updateMonitoredEvents(_ events: [Event]) {
        // Remove events that are no longer in the list
        let currentEventIds = Set(events.map { $0.id })
        let monitoredIds = Set(monitoredEvents.keys)
        
        for eventId in monitoredIds {
            if !currentEventIds.contains(eventId) {
                stopMonitoring(eventId)
            }
        }
        
        // Add new events that are live or starting soon
        for event in events {
            if event.status == .live || event.status == .urgent {
                // Only start monitoring if not already monitoring, not already joined, and not already auto-joined
                if monitoredEvents[event.id] == nil && !joinedEvents.contains(event.id) && !event.isAutoJoined {
                    startMonitoring(event)
                }
            }
        }
    }
    
    /// Get list of joined event IDs (for syncing with EventViewModel)
    func getJoinedEventIds() -> [String] {
        return Array(joinedEvents)
    }
    
    // MARK: - Joined Events Tracking
    
    private func loadJoinedEvents() {
        if let data = UserDefaults.standard.data(forKey: joinedEventsKey),
           let eventIds = try? JSONDecoder().decode([String].self, from: data) {
            joinedEvents = Set(eventIds)
            print("📦 Loaded \(eventIds.count) previously joined events")
        }
    }
    
    private func saveJoinedEvents() {
        let eventIds = Array(joinedEvents)
        if let data = try? JSONEncoder().encode(eventIds) {
            UserDefaults.standard.set(data, forKey: joinedEventsKey)
        }
    }
    
    private func cleanupOldJoinedEvents() {
        // Clean up joined events older than 24 hours
        // This is done by checking event dates from cached events
        if let cachedData = UserDefaults.standard.data(forKey: "glance_cachedEvents"),
           let cachedEvents = try? JSONDecoder().decode([CachedEvent].self, from: cachedData) {
            let now = Date()
            let oneDayAgo = now.addingTimeInterval(-24 * 60 * 60)
            
            let eventsToRemove = joinedEvents.filter { eventId in
                // Check if event is older than 24 hours
                if let cachedEvent = cachedEvents.first(where: { $0.id == eventId }),
                   let startDate = cachedEvent.startDate {
                    return startDate < oneDayAgo
                }
                return false
            }
            
            if !eventsToRemove.isEmpty {
                eventsToRemove.forEach { joinedEvents.remove($0) }
                saveJoinedEvents()
                print("🧹 Cleaned up \(eventsToRemove.count) old joined events")
            }
        }
    }
}

