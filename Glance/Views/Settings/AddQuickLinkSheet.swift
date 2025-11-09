//
//  AddQuickLinkSheet.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import SwiftUI

struct AddQuickLinkSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var eventViewModel: EventViewModel
    
    @State private var name = ""
    @State private var url = ""
    @State private var selectedIcon = "🎯"
    
    let availableIcons = ["🎯", "💬", "☕", "📞", "🏢", "👥", "💻", "📊", "🎨", "🚀", "⚡", "🔥", "💡", "🎪", "🎭"]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Add Quick Link")
                .font(.headline)
            
            Form {
                Section("Details") {
                    TextField("Name (e.g., Daily Standup)", text: $name)
                    TextField("URL (e.g., https://zoom.us/j/123456)", text: $url)
                }
                
                Section("Icon") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 50))], spacing: 12) {
                        ForEach(availableIcons, id: \.self) { icon in
                            Button(action: { selectedIcon = icon }) {
                                Text(icon)
                                    .font(.system(size: 32))
                                    .frame(width: 50, height: 50)
                                    .background(selectedIcon == icon ? Color.blue.opacity(0.2) : Color.clear)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
            
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                
                Spacer()
                
                Button("Add") {
                    let link = PinnedLink(
                        id: UUID(),
                        name: name,
                        url: url,
                        icon: selectedIcon
                    )
                    eventViewModel.addPinnedLink(link)
                    dismiss()
                }
                .disabled(name.isEmpty || url.isEmpty)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(width: 400, height: 450)
    }
}

#Preview {
    let viewModel = EventViewModel()
    return AddQuickLinkSheet()
        .environmentObject(viewModel)
}

