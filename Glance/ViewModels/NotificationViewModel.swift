//
//  NotificationViewModel.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//
import Foundation
import SwiftUI
import UserNotifications

class NotificationViewModel: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var isNotificationEnabled: Bool = false
    
    private var eventViewModel: EventViewModel?
    private var notifiedEvents: Set<String> = []
    private var timer: Timer?
    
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
        startMonitoring()
    }
    
    private func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.checkUpcomingEvents()
        }
    }
    
    private func checkUpcomingEvents() {
        guard let events = eventViewModel?.events else { return }
        
        for event in events {
            guard !notifiedEvents.contains(event.id) else { continue }
            
            if let minutes = eventViewModel?.minutesUntilEvent(event),
               minutes <= 5 && minutes >= 0 {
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
        
        // Auto-dismiss after 30 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
            notificationWindow.close()
        }
    }
}
