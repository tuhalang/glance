//
//  EventStatus.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

enum EventStatus {
    case past, upcoming, soon, urgent, live
    
    var color: Color {
        switch self {
        case .past: return .gray
        case .upcoming: return .blue
        case .soon: return .orange
        case .urgent: return .red
        case .live: return .green
        }
    }
}

