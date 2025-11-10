//
//  GoogleCalendarModels.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation

struct GoogleCalendarResponse: Codable {
    let items: [GoogleCalendarEvent]
}

struct GoogleCalendarEvent: Codable {
    let id: String
    let summary: String?
    let description: String?
    let location: String?
    let start: GoogleEventDateTime
    let end: GoogleEventDateTime
    let hangoutLink: String?
    let attendees: [GoogleAttendee]?
    let status: String?
}

struct GoogleEventDateTime: Codable {
    let dateTime: Date?
    let date: Date?
    
    enum CodingKeys: String, CodingKey {
        case dateTime
        case date
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Try to decode dateTime as ISO8601 string
        if let dateTimeString = try? container.decode(String.self, forKey: .dateTime) {
            // Google Calendar returns dates in RFC3339 format (ISO8601 with timezone)
            // Try multiple parsing strategies to handle different formats
            var parsedDate: Date?
            
            // Strategy 1: ISO8601DateFormatter with all options
            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds, .withTimeZone]
            parsedDate = isoFormatter.date(from: dateTimeString)
            
            // Strategy 2: Without fractional seconds
            if parsedDate == nil {
                isoFormatter.formatOptions = [.withInternetDateTime, .withTimeZone]
                parsedDate = isoFormatter.date(from: dateTimeString)
            }
            
            // Strategy 3: Custom formatter for RFC3339 format
            if parsedDate == nil {
                let customFormatter = DateFormatter()
                customFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
                customFormatter.locale = Locale(identifier: "en_US_POSIX")
                parsedDate = customFormatter.date(from: dateTimeString)
            }
            
            // Strategy 4: With milliseconds
            if parsedDate == nil {
                let customFormatter = DateFormatter()
                customFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
                customFormatter.locale = Locale(identifier: "en_US_POSIX")
                parsedDate = customFormatter.date(from: dateTimeString)
            }
            
            dateTime = parsedDate
        } else {
            dateTime = nil
        }
        
        // Try to decode date as date-only string (all-day events)
        if let dateString = try? container.decode(String.self, forKey: .date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.locale = Locale(identifier: "en_US_POSIX")
            // For all-day events, interpret as midnight in local timezone
            formatter.timeZone = TimeZone.current
            date = formatter.date(from: dateString)
        } else {
            date = nil
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let dateTime = dateTime {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            try container.encode(formatter.string(from: dateTime), forKey: .dateTime)
        }
        if let date = date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            try container.encode(formatter.string(from: date), forKey: .date)
        }
    }
}

struct GoogleAttendee: Codable {
    let email: String?
    let displayName: String?
    let responseStatus: String?
}

