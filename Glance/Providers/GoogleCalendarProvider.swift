//
//  GoogleCalendarProvider.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation
import Combine

/// Google Calendar provider (placeholder for future implementation)
class GoogleCalendarProvider: CalendarProvider {
    let id = "google"
    let name = "Google Calendar"
    
    @Published var isAuthenticated: Bool = false
    @Published var isEnabled: Bool = false
    
    var accessToken: String? // Made internal for OAuth callback handling
    var refreshToken: String? // Made internal for OAuth callback handling
    
    init() {
        // Load saved tokens if available
        loadTokens()
    }
    
    // MARK: - CalendarProvider
    
    func requestAccess() async throws {
        do {
            let tokens = try await GoogleOAuthManager.shared.authenticate()
            await MainActor.run {
                self.accessToken = tokens.accessToken
                self.refreshToken = tokens.refreshToken
                self.isAuthenticated = true
            }
            saveTokens()
        } catch {
            await MainActor.run {
                self.isAuthenticated = false
            }
            throw error
        }
    }
    
    func loadEvents(from startDate: Date, to endDate: Date) async throws -> [Event] {
        guard isAuthenticated, var currentAccessToken = accessToken else {
            throw CalendarProviderError.notAuthenticated
        }
        
        // Refresh token if expired
        if let refreshToken = refreshToken {
            // Check if token is expired (simplified - in production, check expirationDate)
            // For now, always try to refresh if we have refresh token
            do {
                let tokens = try await GoogleOAuthManager.shared.refreshAccessToken(refreshToken)
                await MainActor.run {
                    self.accessToken = tokens.accessToken
                    currentAccessToken = tokens.accessToken
                }
                saveTokens()
            } catch {
                // If refresh fails, try to re-authenticate
                print("⚠️ Token refresh failed: \(error)")
            }
        }
        
        // Format dates for API
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timeMin = formatter.string(from: startDate)
        let timeMax = formatter.string(from: endDate)
        
        // Build API request
        var components = URLComponents(string: "https://www.googleapis.com/calendar/v3/calendars/primary/events")!
        components.queryItems = [
            URLQueryItem(name: "timeMin", value: timeMin),
            URLQueryItem(name: "timeMax", value: timeMax),
            URLQueryItem(name: "singleEvents", value: "true"),
            URLQueryItem(name: "orderBy", value: "startTime")
        ]
        
        guard let url = components.url else {
            throw CalendarProviderError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        // Use currentAccessToken which may have been refreshed
        let tokenToUse = await MainActor.run { accessToken ?? currentAccessToken }
        request.setValue("Bearer \(tokenToUse)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw CalendarProviderError.networkError
        }
        
        let calendarResponse = try JSONDecoder().decode(GoogleCalendarResponse.self, from: data)
        
        return calendarResponse.items.map { item in
            Event(
                id: "google_\(item.id)",
                title: item.summary ?? "Untitled Event",
                startDate: item.start.dateTime ?? item.start.date ?? Date(),
                endDate: item.end.dateTime ?? item.end.date ?? Date(),
                location: item.location,
                url: item.hangoutLink != nil ? URL(string: item.hangoutLink!) : nil,
                attendees: item.attendees?.count ?? 0,
                isPinned: false,
                isAutoJoined: false,
                description: item.description
            )
        }
    }
    
    func refreshToken() async throws {
        guard let refreshToken = refreshToken else {
            throw CalendarProviderError.notAuthenticated
        }
        
        let tokens = try await GoogleOAuthManager.shared.refreshAccessToken(refreshToken)
        await MainActor.run {
            self.accessToken = tokens.accessToken
        }
        saveTokens()
    }
    
    func signOut() async throws {
        await MainActor.run {
            self.isAuthenticated = false
            self.accessToken = nil
            self.refreshToken = nil
        }
        saveTokens()
    }
    
    // MARK: - Private Methods
    
    private func loadTokens() {
        // Load tokens from secure storage
        accessToken = KeychainHelper.shared.get(key: "google_access_token")
        refreshToken = KeychainHelper.shared.get(key: "google_refresh_token")
        isAuthenticated = accessToken != nil
    }
    
    func saveTokens() {
        // Save tokens to secure storage
        if let token = accessToken {
            KeychainHelper.shared.set(key: "google_access_token", value: token)
        } else {
            KeychainHelper.shared.delete(key: "google_access_token")
        }
        if let token = refreshToken {
            KeychainHelper.shared.set(key: "google_refresh_token", value: token)
        } else {
            KeychainHelper.shared.delete(key: "google_refresh_token")
        }
    }
}

extension CalendarProviderError {
    static let notImplemented = CalendarProviderError.unknownError
}

