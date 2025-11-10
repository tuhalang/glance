//
//  AppleCalendarProvider.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation
import EventKit
import Combine

/// Apple Calendar provider using EventKit
class AppleCalendarProvider: CalendarProvider {
    let id = "apple"
    let name = "Apple Calendar"
    
    @Published var isAuthenticated: Bool = false
    @Published var isEnabled: Bool = true
    
    private let eventStore = EKEventStore()
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        checkAuthorizationStatus()
    }
    
    // MARK: - CalendarProvider
    
    func requestAccess() async throws {
        let status = EKEventStore.authorizationStatus(for: .event)
        
        switch status {
        case .notDetermined:
            return try await withCheckedThrowingContinuation { continuation in
                eventStore.requestFullAccessToEvents { granted, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                        return
                    }
                    
                    Task { @MainActor in
                        self.isAuthenticated = granted
                        if granted {
                            continuation.resume()
                        } else {
                            continuation.resume(throwing: CalendarProviderError.accessDenied)
                        }
                    }
                }
            }
        case .fullAccess:
            await MainActor.run {
                self.isAuthenticated = true
            }
        case .restricted, .denied:
            await MainActor.run {
                self.isAuthenticated = false
            }
            throw CalendarProviderError.accessDenied
        @unknown default:
            await MainActor.run {
                self.isAuthenticated = false
            }
            throw CalendarProviderError.unknownError
        }
    }
    
    func loadEvents(from startDate: Date, to endDate: Date) async throws -> [Event] {
        guard isAuthenticated else {
            throw CalendarProviderError.notAuthenticated
        }
        
        let status = EKEventStore.authorizationStatus(for: .event)
        guard status == .fullAccess else {
            throw CalendarProviderError.accessDenied
        }
        
        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: nil
        )
        
        let ekEvents = eventStore.events(matching: predicate)
        
        return ekEvents.map { ekEvent in
            Event(
                id: "apple_\(ekEvent.eventIdentifier)",
                title: ekEvent.title ?? "Untitled Event",
                startDate: ekEvent.startDate ?? Date(),
                endDate: ekEvent.endDate ?? Date(),
                location: ekEvent.location,
                url: ekEvent.url,
                attendees: ekEvent.attendees?.count ?? 0,
                isPinned: false,
                isAutoJoined: false,
                description: ekEvent.notes?.isEmpty == false ? ekEvent.notes : nil
            )
        }
    }
    
    func refreshToken() async throws {
        // Apple Calendar doesn't use tokens, just check authorization
        try await requestAccess()
    }
    
    func signOut() async throws {
        // Apple Calendar doesn't have sign out, just mark as not authenticated
        await MainActor.run {
            self.isAuthenticated = false
        }
    }
    
    // MARK: - Private Methods
    
    private func checkAuthorizationStatus() {
        let status = EKEventStore.authorizationStatus(for: .event)
        isAuthenticated = (status == .fullAccess)
    }
}

/// Calendar provider errors
enum CalendarProviderError: LocalizedError {
    case notAuthenticated
    case accessDenied
    case networkError
    case invalidResponse
    case unknownError
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Calendar provider is not authenticated"
        case .accessDenied:
            return "Calendar access was denied"
        case .networkError:
            return "Network error occurred"
        case .invalidResponse:
            return "Invalid response from calendar provider"
        case .unknownError:
            return "An unknown error occurred"
        }
    }
}

