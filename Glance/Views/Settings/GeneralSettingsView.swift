//
//  GeneralSettingsView.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct GeneralSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    
    var body: some View {
        Form {
            Section {
                Toggle("Launch at login", isOn: $viewModel.autoLaunch)
                Toggle("Use 24-hour time format", isOn: $viewModel.use24HourFormat)
            } header: {
                Text("General")
                    .font(.headline)
            }
            
            Section {
                Text("Glance v1.0")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("A beautiful menu bar app to never miss important meetings")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("About")
                    .font(.headline)
            }
        }
        .padding()
    }
}

#Preview {
    GeneralSettingsView(viewModel: SettingsViewModel())
}
