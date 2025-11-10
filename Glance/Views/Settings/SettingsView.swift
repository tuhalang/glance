//
//  SettingsView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//
import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()
    @EnvironmentObject var eventViewModel: EventViewModel
    
    var body: some View {
        TabView {
            CalendarAccountsView()
                .tabItem {
                    Label("Calendars", systemImage: "calendar")
                }
            
            GeneralSettingsView(viewModel: viewModel)
                .tabItem {
                    Label("General", systemImage: "gear")
                }
            
            NotificationSettingsView(viewModel: viewModel)
                .tabItem {
                    Label("Notifications", systemImage: "bell")
                }
            
            QuickLinksSettingsView()
                .tabItem {
                    Label("Quick Links", systemImage: "link")
                }
        }
        .frame(width: 600, height: 500)
    }
}

#Preview {
    let eventViewModel = EventViewModel()
    return SettingsView()
        .environmentObject(eventViewModel)
}
