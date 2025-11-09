//
//  UrgentBadge.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct UrgentBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color.white)
                .frame(width: 6, height: 6)
            
            Text("IN 5 MINS")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.green)
        .cornerRadius(6)
    }
}

#Preview {
    UrgentBadge()
}

