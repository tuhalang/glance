//
//  QuickLinksSettingsView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct QuickLinksSettingsView: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    @State private var showAddSheet = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Quick Links")
                    .font(.headline)
                
                Spacer()
                
                Button(action: { showAddSheet = true }) {
                    Label("Add Link", systemImage: "plus")
                }
            }
            
            if eventViewModel.pinnedLinks.isEmpty {
                Text("No quick links yet. Add your frequently used meeting links.")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(eventViewModel.pinnedLinks) { link in
                        HStack {
                            Text(link.icon)
                                .font(.title2)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(link.name)
                                    .font(.system(size: 14, weight: .semibold))
                                
                                Text(link.url)
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            
                            Spacer()
                            
                            Button(action: { eventViewModel.removePinnedLink(link) }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding()
        .sheet(isPresented: $showAddSheet) {
            AddQuickLinkSheet()
                .environmentObject(eventViewModel)
        }
    }
}

#Preview {
    let viewModel = EventViewModel()
    viewModel.pinnedLinks = [
        PinnedLink(id: UUID(), name: "Daily Standup", url: "https://zoom.us/j/123456", icon: "🎯"),
        PinnedLink(id: UUID(), name: "War Room", url: "https://meet.google.com/war", icon: "💬"),
    ]
    
    return QuickLinksSettingsView()
        .environmentObject(viewModel)
}
