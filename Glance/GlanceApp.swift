//
//  GlanceApp.swift
//  Glance
//
//  Created by Hung Pham on 6/11/25.
//

import SwiftUI
// TEMPORARILY: Removed EventKit import - using Google/Outlook APIs only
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
                    // Set up URL handling delegate
                    print("🔧 Setting up AppDelegate...")
                    AppDelegate.shared.eventViewModel = eventViewModel
                    if NSApplication.shared.delegate == nil {
                        NSApplication.shared.delegate = AppDelegate.shared
                        print("✅ AppDelegate set as NSApplication delegate")
                    } else {
                        print("⚠️ NSApplication delegate already set: \(type(of: NSApplication.shared.delegate))")
                    }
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
        // Connect view models
        eventViewModel.setNotificationViewModel(notificationViewModel)
        notificationViewModel.setEventViewModel(eventViewModel)
        
        // Request notification permission first
        notificationViewModel.requestNotificationPermission()
        
        // Load events directly - don't request access on startup
        // Users can connect calendars in Settings, and events will load automatically
        // Events are loaded from cache immediately, then refreshed from APIs
        eventViewModel.loadEvents()
        
        // Start monitoring for periodic refresh (every 5 minutes)
        // On each refetch:
        // - Events are loaded from all enabled calendar providers
        // - Events are saved to local cache (UserDefaults)
        // - Notifications are scheduled for upcoming events
        // - Auto-join monitoring is updated for live/urgent events
        eventViewModel.startMonitoring()
    }
}

// AppDelegate to handle URL callbacks at App level (not Scene level)
class AppDelegate: NSObject, NSApplicationDelegate {
    static let shared = AppDelegate()
    var eventViewModel: EventViewModel?
    
    private override init() {
        super.init()
        print("🔧 AppDelegate initialized")
    }
    
    func application(_ application: NSApplication, open urls: [URL]) {
        print("📥 AppDelegate.application(_:open:) called with \(urls.count) URL(s)")
        for url in urls {
            print("   URL: \(url.absoluteString)")
            print("   Scheme: \(url.scheme ?? "nil")")
            print("   Host: \(url.host ?? "nil")")
            print("   Path: \(url.path)")
            print("   Query: \(url.query ?? "nil")")
            handleOAuthCallback(url)
        }
    }
    
    func applicationWillFinishLaunching(_ notification: Notification) {
        print("🚀 AppDelegate.applicationWillFinishLaunching called")
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        print("✅ AppDelegate.applicationDidFinishLaunching called")
    }
    
    private func handleOAuthCallback(_ url: URL) {
        // Handle OAuth callback URL for both Google and Outlook
        // Format: com.utilsawesome.Glance:/oauth/callback?code=xxx&state=google|outlook
        print("🔗 Received OAuth callback: \(url.absoluteString)")
        
        guard url.scheme == "com.utilsawesome.Glance" else {
            print("⚠️ Invalid URL scheme: \(url.scheme ?? "nil")")
            return
        }
        
        // Extract authorization code and state from URL
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            print("⚠️ Failed to parse URL components")
            return
        }
        
        guard let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
            print("⚠️ OAuth callback missing authorization code")
            print("   Query items: \(components.queryItems?.map { "\($0.name)=\($0.value ?? "")" }.joined(separator: ", ") ?? "none")")
            return
        }
        
        // Determine provider from state parameter
        let state = components.queryItems?.first(where: { $0.name == "state" })?.value ?? "google"
        print("✅ Extracted code and state: provider=\(state), code length=\(code.count)")
        
        Task {
            await handleAuthorizationCode(code, provider: state)
        }
    }
    
    private func handleAuthorizationCode(_ code: String, provider: String) async {
        print("🔄 Processing authorization code for provider: \(provider)")
        
        guard let eventViewModel = eventViewModel else {
            print("❌ EventViewModel not available")
            return
        }
        
        switch provider.lowercased() {
        case "google":
            // Google OAuth callback (fallback if ASWebAuthenticationSession doesn't catch it)
            do {
                print("🔄 Exchanging Google OAuth code for tokens (via AppDelegate fallback)...")
                let tokens = try await GoogleOAuthManager.shared.handleCallback(code: code)
                print("✅ Successfully obtained tokens: access_token length=\(tokens.accessToken.count), refresh_token=\(tokens.refreshToken != nil ? "present" : "nil")")
                
                // Update Google provider with tokens
                await eventViewModel.handleGoogleOAuthCallback(tokens: tokens)
                print("✅ Google Calendar connected successfully")
            } catch {
                print("❌ Failed to exchange Google OAuth code: \(error)")
                if let oauthError = error as? OAuthError {
                    print("   Error type: \(oauthError)")
                }
            }
            
        case "outlook", "microsoft":
            // Outlook OAuth callback
            do {
                print("🔄 Exchanging Outlook OAuth code for tokens...")
                let tokens = try await OutlookOAuthManager.shared.handleCallback(code: code)
                print("✅ Successfully obtained tokens")
                
                // Update Outlook provider with tokens
                await eventViewModel.handleOutlookOAuthCallback(tokens: tokens)
                print("✅ Outlook Calendar connected successfully")
            } catch {
                print("❌ Failed to exchange Outlook OAuth code: \(error)")
            }
            
        default:
            print("⚠️ Unknown OAuth provider: \(provider)")
        }
    }
}
