//
//  GlanceApp.swift
//  Glance
//
//  Created by Hung Pham on 6/11/25.
//

import SwiftUI
import EventKit
import UserNotifications

@main
struct GlanceApp: App {
    @StateObject private var eventViewModel = EventViewModel()
    @StateObject private var notificationViewModel = NotificationViewModel()
    
    var body: some Scene {
        MenuBarExtra {
            MainView()
                .environmentObject(eventViewModel)
                .environmentObject(notificationViewModel)
                .task {
                    setupViewModels()
                }
        } label: {
            MenuBarIconView()
                .environmentObject(eventViewModel)
        }
        .menuBarExtraStyle(.window)
        
        Settings {
            SettingsView()
                .environmentObject(eventViewModel)
        }
    }
    
    private func setupViewModels() {
        eventViewModel.requestCalendarAccess()
        eventViewModel.startMonitoring()
        
        notificationViewModel.requestNotificationPermission()
        notificationViewModel.setEventViewModel(eventViewModel)
    }
}
