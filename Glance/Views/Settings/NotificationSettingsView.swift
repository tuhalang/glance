//
//  NotificationSettingsView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct NotificationSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Notification Timing Section
                SettingsSection(title: "Notification Timing") {
                    VStack(spacing: 12) {
                        SettingsRow(
                            icon: "clock.badge",
                            title: "15 minutes before",
                            description: "Get notified 15 minutes before meetings start",
                            toggle: $viewModel.notification15min
                        )
                        
                        Divider()
                        
                        SettingsRow(
                            icon: "clock.badge",
                            title: "10 minutes before",
                            description: "Get notified 10 minutes before meetings start",
                            toggle: $viewModel.notification10min
                        )
                        
                        Divider()
                        
                        SettingsRow(
                            icon: "clock.badge",
                            title: "5 minutes before",
                            description: "Get notified 5 minutes before meetings start",
                            toggle: $viewModel.notification5min
                        )
                        
                        Divider()
                        
                        SettingsRow(
                            icon: "clock.badge",
                            title: "2 minutes before",
                            description: "Get notified 2 minutes before meetings start",
                            toggle: $viewModel.notification2min
                        )
                    }
                }
                
                // Sound Settings Section
                SettingsSection(title: "Sound & Alerts") {
                    VStack(spacing: 12) {
                        SettingsRow(
                            icon: "speaker.wave.2.fill",
                            title: "Play sound",
                            description: "Play a sound when notifications appear",
                            toggle: $viewModel.notificationSound
                        )
                    }
                }
            }
            .padding(20)
        }
    }
}


#Preview {
    NotificationSettingsView(viewModel: SettingsViewModel())
}
