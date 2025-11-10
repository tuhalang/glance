//
//  CalendarProvider.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation
import Combine

/// Protocol for calendar providers (Apple Calendar, Google Calendar, Outlook, etc.)
protocol CalendarProvider: ObservableObject {
    /// Unique identifier for the provider
    var id: String { get }
    
    /// Display name for the provider
    var name: String { get }
    
    /// Whether the provider is currently authenticated
    var isAuthenticated: Bool { get }
    
    /// Whether the provider is enabled
    var isEnabled: Bool { get set }
    
    /// Request calendar access/authentication
    func requestAccess() async throws
    
    /// Load events from the calendar
    /// - Parameters:
    ///   - startDate: Start date for event range
    ///   - endDate: End date for event range
    /// - Returns: Array of events
    func loadEvents(from startDate: Date, to endDate: Date) async throws -> [Event]
    
    /// Refresh authentication token if needed
    func refreshToken() async throws
    
    /// Sign out/disconnect the provider
    func signOut() async throws
}

/// Calendar account information
struct CalendarAccount: Identifiable, Codable {
    let id: UUID
    let providerId: String
    let providerName: String
    let accountEmail: String?
    let isEnabled: Bool
    let lastSyncDate: Date?
    
    init(id: UUID = UUID(), providerId: String, providerName: String, accountEmail: String? = nil, isEnabled: Bool = true, lastSyncDate: Date? = nil) {
        self.id = id
        self.providerId = providerId
        self.providerName = providerName
        self.accountEmail = accountEmail
        self.isEnabled = isEnabled
        self.lastSyncDate = lastSyncDate
    }
}

/// Calendar provider types
enum CalendarProviderType: String, Codable, CaseIterable {
    case apple = "apple"
    case google = "google"
    case outlook = "outlook"
    
    var displayName: String {
        switch self {
        case .apple: return "Apple Calendar"
        case .google: return "Google Calendar"
        case .outlook: return "Microsoft Outlook"
        }
    }
}

