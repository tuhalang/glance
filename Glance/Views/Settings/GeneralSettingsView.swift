//
//  GeneralSettingsView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct GeneralSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @StateObject private var autoJoinManager = AutoJoinManager.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // General Settings
                SettingsSection(title: "General") {
                    VStack(spacing: 12) {
                        SettingsRow(
                            icon: "arrow.turn.up.right",
                            title: "Launch at login",
                            description: "Automatically start Glance when you log in",
                            toggle: $viewModel.autoLaunch
                        )
                        
                        Divider()
                        
                        SettingsRow(
                            icon: "clock",
                            title: "24-hour time format",
                            description: "Display times in 24-hour format (e.g., 14:30)",
                            toggle: $viewModel.use24HourFormat
                        )
                    }
                }
                
                // Auto-Join Settings
                SettingsSection(title: "Auto-Join Meetings") {
                    VStack(spacing: 12) {
                        SettingsRow(
                            icon: "video.fill",
                            title: "Enable auto-join",
                            description: "Automatically join meetings when they start",
                            toggle: Binding(
                                get: { autoJoinManager.isAutoJoinEnabled },
                                set: { autoJoinManager.isAutoJoinEnabled = $0 }
                            )
                        )
                        
                        if autoJoinManager.isAutoJoinEnabled {
                            Divider()
                            
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "timer")
                                        .foregroundColor(.secondary)
                                        .frame(width: 20)
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Join delay")
                                            .font(.system(size: 13, weight: .medium))
                                        
                                        Text("Wait before joining (seconds)")
                                            .font(.system(size: 11))
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    Picker("", selection: Binding(
                                        get: { Int(autoJoinManager.autoJoinDelay) },
                                        set: { autoJoinManager.autoJoinDelay = TimeInterval($0) }
                                    )) {
                                        Text("0").tag(0)
                                        Text("5").tag(5)
                                        Text("10").tag(10)
                                        Text("15").tag(15)
                                        Text("30").tag(30)
                                    }
                                    .frame(width: 80)
                                }
                                
                                Divider()
                                
                                SettingsRow(
                                    icon: "bell.fill",
                                    title: "Show notification before joining",
                                    description: "Get notified 30 seconds before auto-joining",
                                    toggle: Binding(
                                        get: { autoJoinManager.showNotificationBeforeJoin },
                                        set: { autoJoinManager.showNotificationBeforeJoin = $0 }
                                    )
                                )
                            }
                            .padding(.leading, 28)
                        }
                    }
                }
                
                // About Section
                SettingsSection(title: "About") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "app.badge")
                                .foregroundColor(.blue)
                                .frame(width: 20)
                            
                            Text("Glance v1.0")
                                .font(.system(size: 13, weight: .medium))
                        }
                        
                        Text("A beautiful menu bar app to never miss important meetings")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .padding(.leading, 28)
                    }
                }
            }
            .padding(20)
        }
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
            
            VStack(spacing: 0) {
                content
            }
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 0.5)
            )
        }
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    let description: String?
    @Binding var toggle: Bool
    
    init(icon: String, title: String, description: String? = nil, toggle: Binding<Bool>) {
        self.icon = icon
        self.title = title
        self.description = description
        self._toggle = toggle
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                
                if let description = description {
                    Text(description)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Toggle("", isOn: $toggle)
                .labelsHidden()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

#Preview {
    GeneralSettingsView(viewModel: SettingsViewModel())
}
