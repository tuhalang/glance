//
//  EventGroup.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import Foundation

struct EventGroup: Identifiable {
    let id: String
    let title: String
    let events: [Event]
}

