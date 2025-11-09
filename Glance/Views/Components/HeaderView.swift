//
//  HeaderView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct HeaderView: View {
    @EnvironmentObject var eventViewModel: EventViewModel
    
    var body: some View {
        HStack {
            Button(action: { eventViewModel.refreshEvents() }) {
                Label("Today", systemImage: "arrow.clockwise")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(PrimaryButtonStyle())
            
            Spacer()
            
            HStack(spacing: 12) {
                Button(action: {}) {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(IconButtonStyle())
                
                Button(action: openSettings) {
                    Image(systemName: "gear")
                }
                .buttonStyle(IconButtonStyle())
            }
        }
        .padding()
    }
    
    private func openSettings() {
        // Activate app first
        NSApp.activate(ignoringOtherApps: true)
        
        // For SwiftUI Settings scene, find and trigger the Preferences menu item
        if let mainMenu = NSApp.mainMenu {
            // Find Preferences menu item in any menu
            for menuItem in mainMenu.items {
                if let submenu = menuItem.submenu {
                    for item in submenu.items {
                        if item.title.contains("Preferences") || item.title.contains("Settings") || item.keyEquivalent == "," {
                            if let action = item.action {
                                NSApp.sendAction(action, to: item.target, from: nil)
                                return
                            }
                        }
                    }
                }
            }
        }
        
        // Fallback: Direct call to show preferences
        if NSApp.responds(to: Selector(("showPreferencesWindow:"))) {
            NSApp.perform(Selector(("showPreferencesWindow:")), with: nil)
        }
    }
}

#Preview {
    let viewModel = EventViewModel()
    return HeaderView()
        .environmentObject(viewModel)
}
