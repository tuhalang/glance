//
//  PinnedLink.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import Foundation

struct PinnedLink: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var url: String
    var icon: String
}

