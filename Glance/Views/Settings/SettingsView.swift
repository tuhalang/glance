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
        .frame(width: 500, height: 400)
    }
}

#Preview {
    let eventViewModel = EventViewModel()
    return SettingsView()
        .environmentObject(eventViewModel)
}
