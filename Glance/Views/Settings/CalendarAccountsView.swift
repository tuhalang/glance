//
//  CalendarAccountsView.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import SwiftUI

struct CalendarAccountsView: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    @State private var isConnectingApple = false
    @State private var isConnectingGoogle = false
    @State private var isConnectingOutlook = false
    @State private var showPermissionAlert = false
    @State private var permissionAlertMessage = ""
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Calendar Providers Section
                SettingsSection(title: "Calendar Providers") {
                    VStack(spacing: 0) {
                        // Apple Calendar
                        CalendarAccountRow(
                            providerName: "Apple Calendar",
                            icon: "🍎",
                            iconColor: .red,
                            isConnected: appleProvider?.isAuthenticated ?? false,
                            isEnabled: appleProvider?.isEnabled ?? false,
                            isConnecting: $isConnectingApple
                        ) {
                            if appleProvider?.isAuthenticated == true {
                                disconnectApple()
                            } else {
                                connectApple()
                            }
                        } toggleEnabled: {
                            eventViewModel.toggleProvider("apple")
                        }
                        
                        Divider()
                        
                        // Google Calendar
                        CalendarAccountRow(
                            providerName: "Google Calendar",
                            icon: "G",
                            iconColor: .blue,
                            isConnected: googleProvider?.isAuthenticated ?? false,
                            isEnabled: googleProvider?.isEnabled ?? false,
                            isConnecting: $isConnectingGoogle
                        ) {
                            if googleProvider?.isAuthenticated == true {
                                disconnectGoogle()
                            } else {
                                connectGoogle()
                            }
                        } toggleEnabled: {
                            eventViewModel.toggleProvider("google")
                        }
                        
                        Divider()
                        
                        // Microsoft Outlook
                        CalendarAccountRow(
                            providerName: "Microsoft Outlook",
                            icon: "O",
                            iconColor: .orange,
                            isConnected: outlookProvider?.isAuthenticated ?? false,
                            isEnabled: outlookProvider?.isEnabled ?? false,
                            isConnecting: $isConnectingOutlook
                        ) {
                            if outlookProvider?.isAuthenticated == true {
                                disconnectOutlook()
                            } else {
                                connectOutlook()
                            }
                        } toggleEnabled: {
                            eventViewModel.toggleProvider("outlook")
                        }
                    }
                }
                
                // Info Section
                SettingsSection(title: "How it works") {
                    VStack(alignment: .leading, spacing: 8) {
                        InfoRow(icon: "link", text: "Click 'Connect' to sign in with your account")
                        InfoRow(icon: "togglepower", text: "Toggle the switch to enable/disable a calendar")
                        InfoRow(icon: "calendar", text: "Events from enabled calendars will appear in your timeline")
                    }
                    .padding(.vertical, 8)
                }
            }
            .padding(20)
        }
        .alert("Calendar Permission Required", isPresented: $showPermissionAlert) {
            Button("Open System Settings") {
                // Open System Settings to Calendar permissions
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                    NSWorkspace.shared.open(url)
                }
            }
            Button("OK", role: .cancel) { }
        } message: {
            Text(permissionAlertMessage)
        }
    }
    
    private var appleProvider: AppleCalendarProvider? {
        eventViewModel.calendarProviders.first { $0.id == "apple" } as? AppleCalendarProvider
    }
    
    private var googleProvider: GoogleCalendarProvider? {
        eventViewModel.calendarProviders.first { $0.id == "google" } as? GoogleCalendarProvider
    }
    
    private var outlookProvider: OutlookCalendarProvider? {
        eventViewModel.calendarProviders.first { $0.id == "outlook" } as? OutlookCalendarProvider
    }
    
    private func connectApple() {
        guard let provider = appleProvider else { return }
        isConnectingApple = true
        
        Task {
            do {
                // Request calendar permission - this will show the system dialog if notDetermined
                try await provider.requestAccess()
                await MainActor.run {
                    isConnectingApple = false
                    // Automatically enable provider after successful connection
                    if !eventViewModel.enabledProviders.contains("apple") {
                        eventViewModel.toggleProvider("apple")
                    } else {
                        // Already enabled, just reload events
                        eventViewModel.refreshEvents()
                    }
                }
            } catch {
                await MainActor.run {
                    isConnectingApple = false
                    print("❌ Failed to connect Apple Calendar: \(error)")
                    
                    // Show user-friendly error message
                    if let calendarError = error as? CalendarProviderError {
                        switch calendarError {
                        case .accessDenied:
                            permissionAlertMessage = "Calendar access was denied. Please grant permission in System Settings > Privacy & Security > Calendars."
                        case .notAuthenticated:
                            permissionAlertMessage = "Calendar access is required to view events."
                        default:
                            permissionAlertMessage = "Failed to connect Apple Calendar: \(error.localizedDescription)"
                        }
                    } else {
                        permissionAlertMessage = "Failed to connect Apple Calendar: \(error.localizedDescription)"
                    }
                    showPermissionAlert = true
                }
            }
        }
    }
    
    private func disconnectApple() {
        guard let provider = appleProvider else { return }
        
        Task {
            do {
                try await provider.signOut()
                await MainActor.run {
                    eventViewModel.refreshEvents()
                }
            } catch {
                print("❌ Failed to disconnect Apple Calendar: \(error)")
            }
        }
    }
    
    private func connectGoogle() {
        guard let provider = googleProvider else { return }
        isConnectingGoogle = true
        
        Task {
            do {
                try await provider.requestAccess()
                await MainActor.run {
                    isConnectingGoogle = false
                    // Automatically enable provider after successful connection
                    if !eventViewModel.enabledProviders.contains("google") {
                        eventViewModel.toggleProvider("google")
                    } else {
                        // Already enabled, just reload events
                        eventViewModel.refreshEvents()
                    }
                }
            } catch {
                await MainActor.run {
                    isConnectingGoogle = false
                    print("❌ Failed to connect Google Calendar: \(error)")
                }
            }
        }
    }
    
    private func disconnectGoogle() {
        guard let provider = googleProvider else { return }
        
        Task {
            do {
                try await provider.signOut()
                await MainActor.run {
                    eventViewModel.refreshEvents()
                }
            } catch {
                print("❌ Failed to disconnect Google Calendar: \(error)")
            }
        }
    }
    
    private func connectOutlook() {
        guard let provider = outlookProvider else { return }
        isConnectingOutlook = true
        
        Task {
            do {
                try await provider.requestAccess()
                await MainActor.run {
                    isConnectingOutlook = false
                    // Automatically enable provider after successful connection
                    if !eventViewModel.enabledProviders.contains("outlook") {
                        eventViewModel.toggleProvider("outlook")
                    } else {
                        // Already enabled, just reload events
                        eventViewModel.refreshEvents()
                    }
                }
            } catch {
                await MainActor.run {
                    isConnectingOutlook = false
                    print("❌ Failed to connect Outlook: \(error)")
                }
            }
        }
    }
    
    private func disconnectOutlook() {
        guard let provider = outlookProvider else { return }
        
        Task {
            do {
                try await provider.signOut()
                await MainActor.run {
                    eventViewModel.refreshEvents()
                }
            } catch {
                print("❌ Failed to disconnect Outlook: \(error)")
            }
        }
    }
}

struct CalendarAccountRow: View {
    let providerName: String
    let icon: String
    let iconColor: Color
    let isConnected: Bool
    let isEnabled: Bool
    @Binding var isConnecting: Bool
    
    let connectAction: () -> Void
    let toggleEnabled: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 36, height: 36)
                
                Text(icon)
                    .font(.system(size: 18, weight: .semibold))
            }
            
            // Provider info
            VStack(alignment: .leading, spacing: 3) {
                Text(providerName)
                    .font(.system(size: 13, weight: .semibold))
                
                HStack(spacing: 6) {
                    Circle()
                        .fill(isConnected ? Color.green : Color.gray.opacity(0.5))
                        .frame(width: 6, height: 6)
                    
                    Text(isConnected ? "Connected" : "Not connected")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Enable/Disable toggle
            Toggle("", isOn: Binding(
                get: { isEnabled },
                set: { _ in toggleEnabled() }
            ))
            .disabled(!isConnected)
            .toggleStyle(.switch)
            
            // Connect/Disconnect button
            Button(action: connectAction) {
                if isConnecting {
                    ProgressView()
                        .scaleEffect(0.7)
                        .frame(width: 70, height: 26)
                } else {
                    Text(isConnected ? "Disconnect" : "Connect")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(isConnected ? .red : .white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .background(isConnected ? Color.red.opacity(0.1) : Color.blue)
                        .cornerRadius(5)
                }
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(isConnecting)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
    }
}

struct InfoRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 16)
            
            Text(text)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }
}


#Preview {
    CalendarAccountsView()
        .environmentObject(EventViewModel())
        .frame(width: 500, height: 400)
}

