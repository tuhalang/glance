//
//  OutlookCalendarProvider.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation
import Combine

/// Microsoft Outlook/Office 365 Calendar provider (placeholder for future implementation)
class OutlookCalendarProvider: CalendarProvider {
    let id = "outlook"
    let name = "Microsoft Outlook"
    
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
            let tokens = try await OutlookOAuthManager.shared.authenticate()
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
        guard isAuthenticated, let currentAccessToken = accessToken else {
            throw CalendarProviderError.notAuthenticated
        }
        
        // Refresh token if expired
        var tokenToUse = currentAccessToken
        if let refreshToken = refreshToken {
            do {
                let tokens = try await OutlookOAuthManager.shared.refreshAccessToken(refreshToken)
                await MainActor.run {
                    self.accessToken = tokens.accessToken
                }
                tokenToUse = tokens.accessToken
                saveTokens()
            } catch {
                print("⚠️ Token refresh failed: \(error)")
            }
        }
        
        // Format dates for Microsoft Graph API
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let startDateTime = formatter.string(from: startDate)
        let endDateTime = formatter.string(from: endDate)
        
        // Build API request
        var components = URLComponents(string: "https://graph.microsoft.com/v1.0/me/calendar/calendarView")!
        components.queryItems = [
            URLQueryItem(name: "startDateTime", value: startDateTime),
            URLQueryItem(name: "endDateTime", value: endDateTime),
            URLQueryItem(name: "$orderby", value: "start/dateTime"),
            URLQueryItem(name: "$select", value: "id,subject,body,start,end,location,webLink,attendees")
        ]
        
        guard let url = components.url else {
            throw CalendarProviderError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(tokenToUse)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw CalendarProviderError.networkError
        }
        
        let graphResponse = try JSONDecoder().decode(OutlookCalendarResponse.self, from: data)
        
        return graphResponse.value.map { item in
            // Extract description from body content (strip HTML if present)
            let description: String? = {
                guard let bodyContent = item.body?.content else { return nil }
                // If HTML, try to extract plain text (simple approach)
                let cleanedContent: String
                if item.body?.contentType == "html" {
                    // Remove HTML tags (simple regex approach)
                    cleanedContent = bodyContent
                        .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                } else {
                    cleanedContent = bodyContent.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                return cleanedContent.isEmpty ? nil : cleanedContent
            }()
            
            return Event(
                id: "outlook_\(item.id)",
                title: item.subject ?? "Untitled Event",
                startDate: item.start.dateTime,
                endDate: item.end.dateTime,
                location: item.location?.displayName,
                url: item.webLink != nil ? URL(string: item.webLink!) : nil,
                attendees: item.attendees?.count ?? 0,
                isPinned: false,
                isAutoJoined: false,
                description: description
            )
        }
    }
    
    func refreshToken() async throws {
        guard let refreshToken = refreshToken else {
            throw CalendarProviderError.notAuthenticated
        }
        
        let tokens = try await OutlookOAuthManager.shared.refreshAccessToken(refreshToken)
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
        accessToken = KeychainHelper.shared.get(key: "outlook_access_token")
        refreshToken = KeychainHelper.shared.get(key: "outlook_refresh_token")
        isAuthenticated = accessToken != nil
    }
    
    func saveTokens() {
        // Save tokens to secure storage
        if let token = accessToken {
            KeychainHelper.shared.set(key: "outlook_access_token", value: token)
        } else {
            KeychainHelper.shared.delete(key: "outlook_access_token")
        }
        if let token = refreshToken {
            KeychainHelper.shared.set(key: "outlook_refresh_token", value: token)
        } else {
            KeychainHelper.shared.delete(key: "outlook_refresh_token")
        }
    }
}

