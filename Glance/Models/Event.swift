//
//  Event.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import Foundation

struct Event: Identifiable, Equatable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let location: String?
    let url: URL?
    let attendees: Int
    var isPinned: Bool
    var isAutoJoined: Bool
    let description: String?
    
    var status: EventStatus {
        let now = Date()
        if now >= startDate && now <= endDate {
            return .live
        } else if now < startDate {
            let minutes = Calendar.current.dateComponents([.minute], from: now, to: startDate).minute ?? 0
            if minutes <= 5 {
                return .urgent
            } else if minutes <= 15 {
                return .soon
            }
            return .upcoming
        } else {
            return .past
        }
    }
    
    static func == (lhs: Event, rhs: Event) -> Bool {
        lhs.id == rhs.id
    }
}
