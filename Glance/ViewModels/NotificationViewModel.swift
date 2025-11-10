//
//  NotificationViewModel.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//
import Foundation
import SwiftUI
import UserNotifications
import AppKit

class NotificationViewModel: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var isNotificationEnabled: Bool = false
    
    private var eventViewModel: EventViewModel?
    private var notifiedEvents: Set<String> = []
    private var timer: Timer?
    private var notificationSoundEnabled: Bool {
        // Default to true if not set (matches SettingsViewModel default)
        if UserDefaults.standard.object(forKey: "glance_notificationSound") == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: "glance_notificationSound")
    }
    
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                self?.isNotificationEnabled = granted
                if granted {
                    UNUserNotificationCenter.current().delegate = self
                }
            }
        }
    }
    
    func setEventViewModel(_ viewModel: EventViewModel) {
        self.eventViewModel = viewModel
        // Note: Notifications are now scheduled properly in EventViewModel.scheduleNotifications()
        // This polling is kept as a fallback for immediate notifications if scheduling fails
        startMonitoring()
    }
    
    private func startMonitoring() {
        // Poll every 30 seconds as a fallback (notifications are primarily scheduled in EventViewModel)
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.checkUpcomingEvents()
        }
    }
    
    private func checkUpcomingEvents() {
        // Fallback: Check for events that need immediate notification
        // Primary notifications are scheduled via UNUserNotificationCenter in EventViewModel
        guard let events = eventViewModel?.events else { return }
        
        for event in events {
            guard !notifiedEvents.contains(event.id) else { continue }
            
            // Only show immediate notifications for events starting very soon (within 1 minute)
            if let minutes = eventViewModel?.minutesUntilEvent(event),
               minutes <= 1 && minutes >= 0 {
                showNotification(for: event, minutesUntil: minutes)
                notifiedEvents.insert(event.id)
            }
        }
    }
    
    private func showNotification(for event: Event, minutesUntil: Int) {
        // Native notification
        let content = UNMutableNotificationContent()
        content.title = "Meeting Starting Soon"
        content.subtitle = event.title
        content.body = "Starting in \(minutesUntil) minute\(minutesUntil == 1 ? "" : "s")"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: event.id,
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
        
        // Custom overlay notification
        showCustomNotification(for: event, minutesUntil: minutesUntil)
    }
    
    private func showCustomNotification(for event: Event, minutesUntil: Int) {
        // Play sound alert if enabled
        if notificationSoundEnabled {
            playNotificationSound()
        }
        
        let notificationWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 300),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        notificationWindow.backgroundColor = .clear
        notificationWindow.isOpaque = false
        notificationWindow.level = .floating
        notificationWindow.center()
        
        let hostingView = NSHostingView(
            rootView: NotificationOverlayView(
                event: event,
                minutesUntil: minutesUntil,
                onJoin: {
                    if let url = event.url {
                        NSWorkspace.shared.open(url)
                    }
                    notificationWindow.close()
                },
                onSnooze: {
                    notificationWindow.close()
                },
                onDismiss: {
                    notificationWindow.close()
                }
            )
        )
        
        notificationWindow.contentView = hostingView
        notificationWindow.makeKeyAndOrderFront(nil)
        
        // Note: Removed auto-dismiss - user must manually dismiss
    }
    
    private func playNotificationSound() {
        // Try to play a noticeable system sound
        if let sound = NSSound(named: "Glass") {
            sound.play()
        } else if let sound = NSSound(named: "Basso") {
            sound.play()
        } else if let sound = NSSound(named: "Funk") {
            sound.play()
        } else {
            // Fallback to system beep
            NSSound.beep()
        }
    }
}
