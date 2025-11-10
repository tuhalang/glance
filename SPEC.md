# Glance - Project Specification

## Overview
Glance is a macOS menu bar application that provides quick access to calendar events, meeting links, and event management. It displays upcoming events in a clean, timeline-based interface with support for pinned quick links.

## Current Architecture

### Technology Stack
- **Platform**: macOS 15.0+
- **Language**: Swift 5.0
- **UI Framework**: SwiftUI
- **Calendar Integration**: EventKit (Apple Calendar)
- **Notifications**: UserNotifications
- **Architecture**: MVVM (Model-View-ViewModel)

### Project Structure
```
Glance/
├── Models/
│   ├── Event.swift          # Event data model
│   ├── EventGroup.swift     # Grouped events by date
│   ├── EventStatus.swift    # Event status enum (live, urgent, soon, upcoming, past)
│   └── PinnedLink.swift     # Pinned quick link model
├── ViewModels/
│   ├── EventViewModel.swift        # Calendar events management
│   ├── NotificationViewModel.swift # Notification handling
│   └── SettingsViewModel.swift    # App settings management
├── Views/
│   ├── MainView.swift              # Main popover window
│   ├── EventsTimelineView.swift    # Timeline of events
│   ├── Components/
│   │   ├── EventCard.swift         # Individual event card
│   │   ├── PinnedLinksSection.swift # Quick links section
│   │   ├── HeaderView.swift        # Top header with refresh/settings
│   │   └── MenuBarIconView.swift   # Menu bar icon
│   └── Settings/                   # Settings views
└── GlanceApp.swift                 # App entry point
```

## Current Features (Phase 1)

### ✅ Core Functionality
- **Menu Bar Integration**
  - Menu bar icon with dynamic updates (color changes based on urgency)
  - Popover window on click
  - Pure SwiftUI implementation using `MenuBarExtra`

- **Calendar Integration**
  - Multi-calendar provider support (Apple Calendar, Google Calendar, Microsoft Outlook)
  - OAuth authentication for Google and Outlook calendars
  - Real-time event monitoring with automatic refetch every 5 minutes
  - Event status detection (Live, Urgent, Soon, Upcoming, Past)
  - Calendar permission handling
  - Local event caching using UserDefaults for fast startup

- **Event Display**
  - Timeline view grouped by date (Today, Tomorrow, etc.)
  - Event cards with:
    - Title, time, location
    - Meeting URL support
    - Attendee count
    - Status badges (Live, Urgent)
  - Auto-scroll to current/upcoming events

- **Quick Links (Pinned Links)**
  - Add/remove pinned links
  - Custom icons and names
  - Quick access to frequently used meeting links
  - Local storage (UserDefaults)

- **Event Storage & Synchronization**
  - Events are cached locally using UserDefaults for fast app startup
  - Automatic refetch from calendar providers every 5 minutes
  - On each refetch:
    - Events are loaded from all enabled calendar providers
    - Events are saved to local cache (UserDefaults)
    - Notifications are automatically scheduled for upcoming events
    - Auto-join monitoring is updated for live/urgent events
  - Events preserve auto-join status across refetches
  - Backward compatibility with old cached event format

- **Notifications**
  - Configurable notification timing (15min, 10min, 5min, 2min before)
  - Notification sound toggle
  - Overlay notifications for urgent events
  - Automatic notification scheduling on each event refetch (every 5 minutes)
  - Notifications are rescheduled when events are updated

- **Settings**
  - General settings
  - Notification preferences
  - Quick links management
  - Auto-launch option

### Data Models

#### Event
```swift
- id: String
- title: String
- startDate: Date
- endDate: Date
- location: String?
- url: URL?
- attendees: Int
- isPinned: Bool
- isAutoJoined: Bool  // Tracks if event was auto-joined to prevent duplicate joins
- status: EventStatus (computed)
```

#### CachedEvent (Local Storage)
```swift
- id: String
- title: String
- startDate: Date?
- endDate: Date?
- location: String?
- url: String?
- attendees: Int
- isPinned: Bool
- isAutoJoined: Bool
- description: String?
```
Stored in UserDefaults under key `glance_cachedEvents` for fast app startup.

#### PinnedLink
```swift
- id: UUID
- name: String
- url: String
- icon: String
```

### UI Components

- **MainView**: Main container (360x600px)
- **EventsTimelineView**: Scrollable timeline of events
- **EventCard**: Individual event display with metadata
- **PinnedLinksSection**: Quick access links section
- **HeaderView**: Refresh button and settings access
- **MenuBarIconView**: Dynamic menu bar icon

## Phase 2 Features (Planned)

### ✅ Google Calendar / Outlook Integration (Implemented)
- **Features**:
  - Support for Google Calendar API
  - Support for Microsoft Outlook/Office 365 API
  - Multi-calendar account management
  - Calendar selection/sync preferences
  - OAuth authentication flow using ASWebAuthenticationSession
  - Token refresh handling
  - Secure token storage using Keychain

- **Implementation**:
  - `CalendarProvider` protocol for unified calendar access
  - `GoogleCalendarProvider` and `OutlookCalendarProvider` implementations
  - `GoogleOAuthManager` and `OutlookOAuthManager` for OAuth flows
  - `EventViewModel` supports multiple providers
  - Settings UI for account management (`CalendarAccountsView`)

### ✅ Meeting Join Detection (Auto-open Zoom) (Implemented)
- **Features**:
  - Detect meeting URLs (Zoom, Teams, Google Meet, WebEx, etc.)
  - Auto-open meeting link when event starts
  - Configurable auto-join settings (delay, notification before join)
  - Support for multiple meeting platforms
  - Prevents duplicate joins (tracks auto-joined events)
  - Countdown alert before auto-joining

- **Implementation**:
  - `MeetingPlatformDetector` for URL pattern detection
  - `AutoJoinManager` for managing auto-join logic
  - Background monitoring for live/urgent events
  - User preferences for auto-join behavior
  - Events marked as `isAutoJoined` to prevent duplicate joins
  - Auto-join status persisted in local cache

### ⌨️ Keyboard Shortcuts
- **Requirements**:
  - Global keyboard shortcuts (⌘+1, ⌘+2, etc.)
  - Quick access to pinned links
  - Shortcut to open/close popover
  - Customizable shortcuts

- **Implementation Notes**:
  - Use `NSApplication` for global shortcuts
  - Create `ShortcutManager` class
  - Settings UI for shortcut configuration
  - Support for modifier keys (⌘, ⌥, ⌃, ⇧)

### 🎨 Drag to Reorder Pinned Links
- **Requirements**:
  - Drag-and-drop reordering in pinned links section
  - Visual feedback during drag
  - Persist order to storage

- **Implementation Notes**:
  - Use SwiftUI `onMove` modifier
  - Update `PinnedLinksSection` component
  - Save order to UserDefaults

### 📋 Right-Click Context Menu on Events
- **Requirements**:
  - Context menu on event cards
  - Actions: Join meeting, Copy link, Add to calendar, etc.
  - Quick actions based on event type

- **Implementation Notes**:
  - Use SwiftUI `contextMenu` modifier
  - Update `EventCard` component
  - Add action handlers to `EventViewModel`

### 📊 Meeting Analytics Dashboard
- **Requirements**:
  - View meeting statistics (time spent, meeting frequency)
  - Weekly/monthly summaries
  - Meeting type breakdown
  - Time zone analysis

- **Implementation Notes**:
  - Create `AnalyticsViewModel`
  - New `AnalyticsView` component
  - Data aggregation from calendar events
  - Charts/visualizations

## Phase 3 Features (Future)

### ☁️ iCloud Sync for Pinned Links
- **Requirements**:
  - Sync pinned links across devices
  - Conflict resolution
  - Real-time sync updates

- **Implementation Notes**:
  - Use CloudKit or NSUbiquitousKeyValueStore
  - Create `CloudSyncManager`
  - Handle sync conflicts

### 👥 Team Sharing (Shared Quick Links)
- **Requirements**:
  - Share pinned links with team members
  - Team link collections
  - Permission management

- **Implementation Notes**:
  - Backend service or CloudKit
  - Team management UI
  - Invitation system

### 🤖 AI Meeting Insights
- **Requirements**:
  - Meeting summary generation
  - Action item extraction
  - Meeting effectiveness scoring
  - Smart scheduling suggestions

- **Implementation Notes**:
  - Integration with AI service (OpenAI, etc.)
  - Natural language processing
  - Meeting transcript analysis (if available)

### 🚗 Travel Time Calculation
- **Requirements**:
  - Calculate travel time to meeting locations
  - Integration with Maps/Apple Maps
  - Departure reminders
  - Location-based notifications

- **Implementation Notes**:
  - Use CoreLocation and MapKit
  - Calculate routes and travel time
  - Update event status with travel time

### 💬 Slack/Teams Integration
- **Requirements**:
  - Post meeting reminders to Slack/Teams
  - Meeting status updates
  - Integration with workspace calendars

- **Implementation Notes**:
  - Slack/Teams API integration
  - OAuth authentication
  - Webhook support

## Technical Considerations

### Performance
- Efficient event loading and caching using UserDefaults
- Background refresh every 5 minutes without blocking UI
- Fast app startup by loading cached events immediately
- Optimized timeline rendering for large event lists
- Automatic cleanup of old cached events (older than 24 hours for auto-joined events)

### Security & Privacy
- Secure storage of OAuth tokens
- Local-first data storage
- Privacy-focused calendar access

### Accessibility
- VoiceOver support
- Keyboard navigation
- High contrast mode support

### Localization
- Multi-language support (future)
- Date/time formatting per locale
- RTL language support

## Development Guidelines

### Code Style
- Swift naming conventions
- MVVM architecture pattern
- ObservableObject for state management
- SwiftUI best practices

### Testing Strategy
- Unit tests for ViewModels
- UI tests for critical flows
- Integration tests for calendar providers

### Version Control
- Feature branches
- Semantic versioning
- Changelog maintenance

## Future Considerations

- iPad/iPhone companion app
- Widget support
- macOS Shortcuts integration
- Apple Watch complications
- Browser extension for quick link access

