//
//  OutlookCalendarModels.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation

struct OutlookCalendarResponse: Codable {
    let value: [OutlookCalendarEvent]
}

struct OutlookCalendarEvent: Codable {
    let id: String
    let subject: String?
    let body: OutlookEventBody?
    let start: OutlookEventDateTime
    let end: OutlookEventDateTime
    let location: OutlookLocation?
    let webLink: String?
    let attendees: [OutlookAttendee]?
    let isAllDay: Bool?
}

struct OutlookEventBody: Codable {
    let content: String?
    let contentType: String?
}

struct OutlookEventDateTime: Codable {
    let dateTime: Date
    let timeZone: String?
    
    enum CodingKeys: String, CodingKey {
        case dateTime
        case timeZone
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        timeZone = try? container.decode(String.self, forKey: .timeZone)
        
        if let dateTimeString = try? container.decode(String.self, forKey: .dateTime) {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: dateTimeString) {
                dateTime = date
            } else {
                // Fallback to basic ISO8601
                let basicFormatter = ISO8601DateFormatter()
                dateTime = basicFormatter.date(from: dateTimeString) ?? Date()
            }
        } else {
            dateTime = Date()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        try container.encode(formatter.string(from: dateTime), forKey: .dateTime)
        if let timeZone = timeZone {
            try container.encode(timeZone, forKey: .timeZone)
        }
    }
}

struct OutlookLocation: Codable {
    let displayName: String?
    let locationType: String?
}

struct OutlookAttendee: Codable {
    let emailAddress: OutlookEmailAddress?
    let type: String?
    let status: OutlookResponseStatus?
}

struct OutlookEmailAddress: Codable {
    let name: String?
    let address: String?
}

struct OutlookResponseStatus: Codable {
    let response: String?
    let time: Date?
}

