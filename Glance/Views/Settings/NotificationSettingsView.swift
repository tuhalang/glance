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
        Form {
            Section {
                Text("Show notifications before meetings:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Toggle("15 minutes before", isOn: $viewModel.notification15min)
                Toggle("10 minutes before", isOn: $viewModel.notification10min)
                Toggle("5 minutes before", isOn: $viewModel.notification5min)
                Toggle("2 minutes before", isOn: $viewModel.notification2min)
                
                Divider()
                
                Toggle("Play sound", isOn: $viewModel.notificationSound)
            } header: {
                Text("Notification Timing")
                    .font(.headline)
            }
        }
        .padding()
    }
}

#Preview {
    NotificationSettingsView(viewModel: SettingsViewModel())
}
