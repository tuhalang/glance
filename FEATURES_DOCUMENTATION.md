# Glance - Feature Documentation

This document provides detailed technical documentation for each feature implemented in the Glance application.

---

## Table of Contents

1. [Multi-Calendar Provider Integration](#1-multi-calendar-provider-integration)
2. [OAuth Authentication System](#2-oauth-authentication-system)
3. [Event Storage & Caching](#3-event-storage--caching)
4. [Auto-Join Meeting Detection](#4-auto-join-meeting-detection)
5. [Notification System](#5-notification-system)
6. [Pinned Links Management](#6-pinned-links-management)
7. [Event Status Detection](#7-event-status-detection)
8. [5-Minute Automatic Refetch Timer](#8-5-minute-automatic-refetch-timer)

---

## 1. Multi-Calendar Provider Integration

### Overview
Glance supports multiple calendar providers through a unified `CalendarProvider` protocol, allowing users to connect and sync events from Apple Calendar, Google Calendar, and Microsoft Outlook simultaneously.

### Architecture

#### CalendarProvider Protocol
```swift
protocol CalendarProvider: ObservableObject {
    var id: String { get }
    var name: String { get }
    var isAuthenticated: Bool { get }
    var isEnabled: Bool { get set }
    
    func requestAccess() async throws
    func loadEvents(from startDate: Date, to endDate: Date) async throws -> [Event]
    func refreshToken() async throws
    func signOut() async throws
}
```

**Key Features:**
- Unified interface for all calendar providers
- ObservableObject for reactive UI updates
- Async/await for modern Swift concurrency
- Error handling through throws

### Implemented Providers

#### 1.1 Apple Calendar Provider
**File:** `Glance/Providers/AppleCalendarProvider.swift`

**Implementation Details:**
- Uses EventKit framework (`EKEventStore`)
- Requests calendar access via `requestAccess(to:completion:)`
- Loads events using `EKEventStore.events(matching:)` with date predicate
- No OAuth required (uses system permissions)
- Event ID format: `"apple_\(ekEvent.eventIdentifier)"`

**Key Methods:**
- `requestAccess()`: Requests calendar permission from user
- `loadEvents(from:to:)`: Fetches events from EventKit within date range
- `refreshToken()`: No-op (Apple Calendar doesn't use tokens)

**Error Handling:**
- `CalendarProviderError.notAuthorized`: User denied calendar access
- `CalendarProviderError.networkError`: EventKit errors

#### 1.2 Google Calendar Provider
**File:** `Glance/Providers/GoogleCalendarProvider.swift`

**Implementation Details:**
- Uses Google Calendar API v3
- OAuth 2.0 authentication via `GoogleOAuthManager`
- Token storage in Keychain via `KeychainHelper`
- API endpoint: `https://www.googleapis.com/calendar/v3/calendars/primary/events`
- Event ID format: `"google_\(item.id)"`

**Key Methods:**
- `requestAccess()`: Initiates OAuth flow via `GoogleOAuthManager.shared.authenticate()`
- `loadEvents(from:to:)`: Fetches events from Google Calendar API
- `refreshToken()`: Refreshes access token using refresh token
- `saveTokens()` / `loadTokens()`: Persists tokens securely in Keychain

**API Parameters:**
- `timeMin`: ISO8601 formatted start date
- `timeMax`: ISO8601 formatted end date
- `singleEvents`: `true` to expand recurring events
- `orderBy`: `startTime` for chronological ordering

**Token Management:**
- Access tokens stored with key: `"google_access_token"`
- Refresh tokens stored with key: `"google_refresh_token"`
- Automatic token refresh before API calls if expired

#### 1.3 Outlook Calendar Provider
**File:** `Glance/Providers/OutlookCalendarProvider.swift`

**Implementation Details:**
- Uses Microsoft Graph API v1.0
- OAuth 2.0 authentication via `OutlookOAuthManager`
- Token storage in Keychain via `KeychainHelper`
- API endpoint: `https://graph.microsoft.com/v1.0/me/calendar/calendarView`
- Event ID format: `"outlook_\(item.id)"`

**Key Methods:**
- `requestAccess()`: Initiates OAuth flow via `OutlookOAuthManager.shared.authenticate()`
- `loadEvents(from:to:)`: Fetches events from Microsoft Graph API
- `refreshToken()`: Refreshes access token using refresh token
- `saveTokens()` / `loadTokens()`: Persists tokens securely in Keychain

**API Parameters:**
- `startDateTime`: ISO8601 formatted start date
- `endDateTime`: ISO8601 formatted end date
- `$orderby`: `start/dateTime` for chronological ordering
- `$select`: Specific fields to retrieve

**Special Handling:**
- Extracts plain text from HTML body content
- Handles both HTML and text content types
- Strips HTML tags using regex for description field

### Event Aggregation

**File:** `Glance/ViewModels/EventViewModel.swift`

**Process:**
1. Iterates through all enabled and authenticated providers
2. Loads events from each provider concurrently
3. Aggregates all events into single array
4. Sorts events by start date
5. Removes duplicates based on event ID
6. Preserves `isAutoJoined` flag when merging events

**Date Range:**
- Default: Last 1 day to next 7 days
- Configurable via `loadEventsFromProviders()` method

**Error Handling:**
- Individual provider errors don't block other providers
- Errors logged but continue processing
- Global error shown only if no events loaded from any provider

---

## 2. OAuth Authentication System

### Overview
Secure OAuth 2.0 authentication for Google Calendar and Microsoft Outlook using `ASWebAuthenticationSession` for in-app authentication flow.

### Architecture

#### Google OAuth Manager
**File:** `Glance/Providers/OAuth/GoogleOAuthManager.swift`

**Configuration:**
- Client ID: Configured in code (should be moved to config)
- Redirect URI: `com.utilsawesome.Glance:/oauth/callback`
- Scopes:
  - `https://www.googleapis.com/auth/calendar.readonly`
  - `https://www.googleapis.com/auth/calendar.events.readonly`

**Flow:**
1. **Authorization Request:**
   - Builds authorization URL with required parameters
   - Uses `ASWebAuthenticationSession` for in-app browser
   - Sets `access_type=offline` for refresh token
   - Sets `prompt=consent` to ensure refresh token

2. **Callback Handling:**
   - Receives callback URL with authorization code
   - Extracts code from URL query parameters
   - Exchanges code for tokens via POST to token endpoint

3. **Token Exchange:**
   - Endpoint: `https://oauth2.googleapis.com/token`
   - Method: POST with form-urlencoded body
   - Parameters: `code`, `client_id`, `redirect_uri`, `grant_type=authorization_code`
   - Returns: `access_token`, `refresh_token`, `expires_in`

4. **Token Refresh:**
   - Endpoint: `https://oauth2.googleapis.com/token`
   - Parameters: `refresh_token`, `client_id`, `grant_type=refresh_token`
   - Returns: New `access_token` and `expires_in`

**Error Handling:**
- `OAuthError.invalidURL`: Invalid callback or token URL
- `OAuthError.tokenExchangeFailed`: Token exchange failed
- `OAuthError.tokenRefreshFailed`: Token refresh failed
- `OAuthError.userCancelled`: User cancelled authentication

**Security:**
- Uses `ASWebAuthenticationPresentationContextProviding` for secure presentation
- Tokens stored in Keychain (not UserDefaults)
- No client secret required (desktop app flow)

#### Outlook OAuth Manager
**File:** `Glance/Providers/OAuth/OutlookOAuthManager.swift`

**Configuration:**
- Client ID: Configured in code (TODO: Replace with actual Azure AD app ID)
- Redirect URI: `com.utilsawesome.Glance:/oauth/callback`
- Tenant ID: `common` (supports multi-tenant)
- Scopes:
  - `https://graph.microsoft.com/Calendars.Read`
  - `https://graph.microsoft.com/User.Read`

**Flow:**
1. **Authorization Request:**
   - Builds authorization URL: `https://login.microsoftonline.com/{tenant}/oauth2/v2.0/authorize`
   - Uses `ASWebAuthenticationSession` for in-app browser
   - Includes `state=outlook` parameter for provider identification

2. **Callback Handling:**
   - Receives callback URL with authorization code
   - Extracts code from URL query parameters
   - Exchanges code for tokens via POST to token endpoint

3. **Token Exchange:**
   - Endpoint: `https://login.microsoftonline.com/{tenant}/oauth2/v2.0/token`
   - Method: POST with form-urlencoded body
   - Parameters: `code`, `client_id`, `redirect_uri`, `grant_type=authorization_code`, `scope`
   - Returns: `access_token`, `refresh_token`, `expires_in`, `token_type`

4. **Token Refresh:**
   - Same endpoint as token exchange
   - Parameters: `refresh_token`, `client_id`, `grant_type=refresh_token`, `scope`
   - Returns: New `access_token` and `expires_in`

**Error Handling:**
- Same error types as Google OAuth
- Detailed logging for debugging token exchange failures

### URL Scheme Handling

**File:** `Glance/GlanceApp.swift` (AppDelegate)

**Implementation:**
- Registers URL scheme: `com.utilsawesome.Glance`
- Handles OAuth callbacks via `application(_:open:)` method
- Extracts authorization code and provider state from URL
- Routes to appropriate OAuth manager based on state parameter

**Callback Format:**
```
com.utilsawesome.Glance:/oauth/callback?code=xxx&state=google|outlook
```

---

## 3. Event Storage & Caching

### Overview
Events are cached locally using UserDefaults for fast app startup and offline access. The cache includes event data and auto-join status.

### Architecture

#### CachedEvent Model
**File:** `Glance/ViewModels/EventViewModel.swift`

```swift
struct CachedEvent: Codable {
    let id: String
    let title: String
    let startDate: Date?
    let endDate: Date?
    let location: String?
    let url: String?
    let attendees: Int
    let isPinned: Bool
    let isAutoJoined: Bool
    let description: String?
}
```

**Storage Key:** `glance_cachedEvents`

### Loading Cached Events

**Method:** `loadCachedEvents()`

**Process:**
1. Loads data from UserDefaults using `glance_cachedEvents` key
2. Attempts to decode as `CachedEvent` array (new format)
3. Falls back to old format if decoding fails (backward compatibility)
4. Syncs `isAutoJoined` flag with `AutoJoinManager` joined events
5. Converts `CachedEvent` to `Event` objects
6. Updates `events` array on main thread

**Backward Compatibility:**
- Handles old cached events without `isAutoJoined` field
- Defaults `isAutoJoined` to `false` for old events
- Migrates old format to new format automatically

**Timing:**
- Called in `EventViewModel.init()` for fast startup
- Loads immediately before network fetch

### Saving Cached Events

**Method:** `saveCachedEvents(_ events: [Event])`

**Process:**
1. Converts `Event` objects to `CachedEvent` objects
2. Encodes to JSON using `JSONEncoder`
3. Saves to UserDefaults with `glance_cachedEvents` key
4. Saves last fetch date with `glance_lastFetchDate` key

**Timing:**
- Called after every event fetch from providers
- Called when marking events as auto-joined
- Ensures cache is always up-to-date

### Auto-Join Status Persistence

**Method:** `markEventAsAutoJoined(_ eventId: String)`

**Process:**
1. Finds event in `events` array by ID
2. Sets `isAutoJoined` flag to `true`
3. Saves updated events to cache
4. Persists across app restarts

**Integration:**
- Listens for `EventAutoJoined` notification from `AutoJoinManager`
- Updates cache immediately when event is auto-joined
- Syncs with `AutoJoinManager` joined events on load

---

## 4. Auto-Join Meeting Detection

### Overview
Automatically detects meeting URLs and joins meetings when events start, with configurable delay and countdown alert.

### Architecture

#### Meeting Platform Detector
**File:** `Glance/Utilities/MeetingPlatformDetector.swift`

**Supported Platforms:**
- Zoom (`zoom.us`, `zoom.com`)
- Google Meet (`meet.google.com`, `hangouts.google.com`)
- Microsoft Teams (`teams.microsoft.com`, `teams.live.com`)
- WebEx (`webex.com`, `cisco.webex.com`)
- GoToMeeting (`gotomeeting.com`, `gotowebinar.com`)
- BlueJeans (`bluejeans.com`)
- Jitsi (`jitsi.org`, `meet.jit.si`)

**Key Methods:**
- `detectPlatform(from:)`: Detects platform from URL
- `isMeetingLink(_:)`: Checks if URL is a meeting link
- `extractMeetingInfo(from:)`: Extracts meeting information
- `extractMeetingId(from:platform:)`: Extracts platform-specific meeting ID

**Detection Logic:**
- Case-insensitive URL string matching
- Pattern-based detection for each platform
- Returns `MeetingPlatform.unknown` if no match

#### Auto-Join Manager
**File:** `Glance/Utilities/AutoJoinManager.swift`

**Configuration (UserDefaults):**
- `glance_autoJoinEnabled`: Boolean flag to enable/disable
- `glance_autoJoinDelay`: Time interval delay before joining (default: 0)
- `glance_showNotificationBeforeJoin`: Show countdown alert (default: true)
- `glance_joinedEvents`: Array of joined event IDs

**Key Methods:**

1. **`startMonitoring(_ event: Event)`**
   - Validates event has meeting URL
   - Checks if already monitored/joined/auto-joined
   - Schedules join timer at `event.startDate + autoJoinDelay`
   - Optionally schedules pre-join notification

2. **`joinMeeting(for event: Event)`**
   - Prevents duplicate joins (checks `joinedEvents` and `isAutoJoined`)
   - Marks event as joined in `joinedEvents` set
   - Posts `EventAutoJoined` notification
   - Opens meeting URL via `NSWorkspace.shared.open()`
   - Stops monitoring after join

3. **`showCountdownAlert(for event: Event)`**
   - Creates floating NSWindow with countdown UI
   - 10-second countdown with join/cancel buttons
   - Auto-joins if countdown reaches zero
   - User can cancel to prevent join

4. **`updateMonitoredEvents(_ events: [Event])`**
   - Removes monitoring for events no longer in list
   - Adds monitoring for new live/urgent events
   - Checks `isAutoJoined` flag before monitoring

**Monitoring Logic:**
- Only monitors events with status `.live` or `.urgent`
- Skips events already joined or auto-joined
- Uses `Timer` with `RunLoop.main` for scheduling
- Cleans up timers when events are removed

**Persistence:**
- Joined events saved to UserDefaults
- Loaded on app startup
- Cleaned up after 24 hours (old events removed)

**Integration with EventViewModel:**
- Called automatically when events are loaded/refetched
- Receives `EventAutoJoined` notification to update cache
- Syncs joined events with cached events on load

---

## 5. Notification System

### Overview
Dual notification system: scheduled notifications via `UNUserNotificationCenter` and custom overlay notifications for urgent events.

### Architecture

#### Scheduled Notifications
**File:** `Glance/ViewModels/EventViewModel.swift` - `scheduleNotifications(for:)`

**Configuration:**
- Notification timings: 15min, 10min, 5min, 2min before event
- Configurable via `SettingsViewModel`
- Sound toggle via `glance_notificationSound` setting

**Process:**
1. Cancels all existing pending notifications
2. Gets enabled notification timings from settings
3. For each event and timing:
   - Calculates notification date (`event.startDate - minutesBefore`)
   - Creates `UNMutableNotificationContent` with title, subtitle, body
   - Creates `UNTimeIntervalNotificationTrigger` with time interval
   - Schedules notification with unique identifier: `"{eventId}_{minutesBefore}min"`
4. Only schedules for future events
5. Logs scheduled count

**Notification Content:**
- Title: "Meeting Starting Soon"
- Subtitle: Event title
- Body: "Starting in X minute(s)"
- Sound: Based on user preference
- UserInfo: `eventId`, `eventTitle`

**Timing:**
- Scheduled automatically on every event refetch (every 5 minutes)
- Rescheduled when events are updated
- Cancelled and recreated to avoid duplicates

#### Custom Overlay Notifications
**File:** `Glance/ViewModels/NotificationViewModel.swift`

**Implementation:**
- Floating NSWindow with SwiftUI content
- Custom `NotificationOverlayView` component
- Shows event details, time until start, join/snooze/dismiss buttons
- Plays system sound if enabled

**Trigger:**
- Fallback for events starting within 1 minute
- Polls every 30 seconds as backup
- Primary notifications handled by scheduled system

**Sound Playback:**
- Tries system sounds: "Glass", "Basso", "Funk"
- Falls back to system beep if none available
- Respects `glance_notificationSound` setting

#### Notification Permission
**File:** `Glance/ViewModels/NotificationViewModel.swift` - `requestNotificationPermission()`

**Process:**
- Requests authorization for `.alert`, `.sound`, `.badge`
- Sets `UNUserNotificationCenter.delegate` if granted
- Updates `isNotificationEnabled` published property

**Timing:**
- Called on app startup in `GlanceApp.setupViewModels()`
- Required before scheduling notifications

---

## 6. Pinned Links Management

### Overview
Quick access to frequently used meeting links with custom names and icons, stored locally in UserDefaults.

### Architecture

#### PinnedLink Model
**File:** `Glance/Models/PinnedLink.swift`

```swift
struct PinnedLink: Identifiable, Codable {
    let id: UUID
    let name: String
    let url: String
    let icon: String
}
```

**Storage Key:** `glance_pinnedLinks`

### Management Methods

**File:** `Glance/ViewModels/EventViewModel.swift`

1. **`loadPinnedLinks()`**
   - Loads from UserDefaults
   - Falls back to default links if none exist
   - Default links: Daily Standup, War Room, Office Hours

2. **`savePinnedLinks()`**
   - Encodes array to JSON
   - Saves to UserDefaults

3. **`addPinnedLink(_:)`**
   - Appends to array
   - Saves immediately

4. **`removePinnedLink(_:)`**
   - Removes by ID
   - Saves immediately

5. **`movePinnedLink(from:to:)`**
   - Reorders using SwiftUI `move` modifier
   - Saves immediately

6. **`openLink(_:)`**
   - Opens URL via `NSWorkspace.shared.open()`

### UI Integration

**File:** `Glance/Views/Components/PinnedLinksSection.swift`

- Displays pinned links in scrollable list
- Shows icon, name, and clickable link
- Supports drag-to-reorder (via `onMove` modifier)
- Context menu for remove action

---

## 7. Event Status Detection

### Overview
Real-time event status calculation based on current time and event start/end dates.

### Architecture

#### EventStatus Enum
**File:** `Glance/Models/EventStatus.swift`

```swift
enum EventStatus {
    case live      // Currently happening
    case urgent    // Starting within 5 minutes
    case soon      // Starting within 15 minutes
    case upcoming  // Future event
    case past      // Already ended
}
```

#### Status Calculation
**File:** `Glance/Models/Event.swift` - `status` computed property

**Logic:**
1. **Live**: `now >= startDate && now <= endDate`
2. **Urgent**: `now < startDate && minutesUntil <= 5`
3. **Soon**: `now < startDate && minutesUntil <= 15 && minutesUntil > 5`
4. **Upcoming**: `now < startDate && minutesUntil > 15`
5. **Past**: `now > endDate`

**Usage:**
- Used for filtering events (e.g., auto-join only monitors `.live` and `.urgent`)
- Used for UI badges (LiveBadge, UrgentBadge)
- Used for sorting and grouping events

---

## 8. 5-Minute Automatic Refetch Timer

### Overview
Automatic background refetch of events every 5 minutes with automatic notification scheduling and auto-join monitoring updates.

### Architecture

#### Timer Implementation
**File:** `Glance/ViewModels/EventViewModel.swift` - `startMonitoring()`

**Configuration:**
- Interval: 300 seconds (5 minutes)
- Repeats: `true`
- Run Loop Mode: `.common` (fires even when app is in background)

**Process:**
1. Invalidates existing timer if any
2. Creates new `Timer.scheduledTimer` with 5-minute interval
3. Adds timer to `RunLoop.main` with `.common` mode
4. On trigger: Calls `loadEventsFromProviders()` asynchronously

**Lifecycle:**
- Started in `GlanceApp.setupViewModels()` on app launch
- Can be stopped via `stopMonitoring()` if needed
- Automatically restarts if `startMonitoring()` called again

#### Refetch Flow

**Method:** `loadEventsFromProviders()`

**On Each Refetch:**
1. **Load Events:**
   - Fetches from all enabled/authenticated providers
   - Aggregates and deduplicates events
   - Preserves `isAutoJoined` flags

2. **Save Cache:**
   - Converts events to `CachedEvent` format
   - Saves to UserDefaults
   - Updates last fetch date

3. **Update Auto-Join:**
   - Calls `autoJoinManager.updateMonitoredEvents()`
   - Starts monitoring for new live/urgent events
   - Stops monitoring for removed events

4. **Schedule Notifications:**
   - Cancels existing notifications
   - Schedules new notifications for upcoming events
   - Respects user notification preferences

5. **Update UI:**
   - Updates `events` array on main thread
   - Updates `nextUpcomingEvent`
   - Clears or sets error message

**Error Handling:**
- Individual provider errors don't block others
- Global error shown only if no events loaded
- Errors logged for debugging

#### Manual Refresh

**Method:** `manualRefresh()`

- Triggers same refetch flow as automatic timer
- Useful for refresh button in UI
- Can be called anytime to force update

---

## Data Flow Summary

### App Startup Flow
1. `GlanceApp` initializes `EventViewModel` and `NotificationViewModel`
2. `EventViewModel.init()` loads cached events (fast startup)
3. `EventViewModel.init()` loads pinned links
4. `EventViewModel.init()` sets up providers
5. `GlanceApp.setupViewModels()` requests notification permission
6. `GlanceApp.setupViewModels()` calls `eventViewModel.loadEvents()` (network fetch)
7. `GlanceApp.setupViewModels()` calls `eventViewModel.startMonitoring()` (starts 5-min timer)

### Event Refetch Flow (Every 5 Minutes)
1. Timer triggers `loadEventsFromProviders()`
2. Fetches events from all enabled providers
3. Aggregates and deduplicates events
4. Saves to cache (UserDefaults)
5. Updates auto-join monitoring
6. Schedules notifications
7. Updates UI on main thread

### Auto-Join Flow
1. Event becomes `.live` or `.urgent`
2. `AutoJoinManager.updateMonitoredEvents()` detects it
3. `AutoJoinManager.startMonitoring()` schedules join timer
4. At join time, shows countdown alert (10 seconds)
5. User can join now or cancel
6. If countdown reaches zero, auto-joins
7. Opens meeting URL via `NSWorkspace`
8. Marks event as joined
9. Posts `EventAutoJoined` notification
10. `EventViewModel` marks event as `isAutoJoined` in cache

### OAuth Flow
1. User clicks "Connect" for Google/Outlook in Settings
2. `CalendarProvider.requestAccess()` called
3. `OAuthManager.authenticate()` starts `ASWebAuthenticationSession`
4. User authenticates in in-app browser
5. OAuth provider redirects to `com.utilsawesome.Glance:/oauth/callback?code=xxx&state=provider`
6. `AppDelegate.application(_:open:)` receives callback
7. Extracts code and state
8. Calls `OAuthManager.handleCallback(code:)`
9. Exchanges code for tokens via API
10. Saves tokens to Keychain
11. Updates provider `isAuthenticated` status
12. Automatically enables provider
13. Triggers event fetch

---

## Security Considerations

### Token Storage
- OAuth tokens stored in Keychain (not UserDefaults)
- Uses `KeychainHelper` wrapper for secure storage
- Access tokens and refresh tokens stored separately

### OAuth Security
- Uses `ASWebAuthenticationSession` (secure in-app browser)
- No client secret required (desktop app flow)
- Refresh tokens used for long-term access
- Tokens never logged or exposed

### Data Privacy
- Events stored locally only (UserDefaults)
- No data sent to third-party services (except calendar APIs)
- User controls which calendars to sync
- Can disconnect providers anytime

---

## Performance Optimizations

### Fast Startup
- Cached events loaded immediately (synchronous)
- Network fetch happens in background
- UI shows cached events while fetching

### Efficient Refetching
- Only fetches enabled/authenticated providers
- Concurrent fetching from multiple providers
- Deduplication prevents duplicate events
- Preserves flags when merging events

### Background Operation
- Timer runs on `.common` run loop mode
- Works even when app is in background
- Async/await for non-blocking operations
- Main thread only for UI updates

---

## Error Handling

### Provider Errors
- Individual provider errors don't block others
- Errors logged with provider name
- Global error shown only if no events loaded
- User can retry by refreshing

### OAuth Errors
- User cancellation handled gracefully
- Token exchange failures logged with details
- Network errors caught and reported
- Invalid URLs detected early

### Cache Errors
- Backward compatibility with old cache format
- Missing cache handled gracefully (empty events)
- Corrupted cache falls back to empty state
- Last fetch date tracked for debugging

---

## Future Enhancements

### Potential Improvements
1. **SQLite Storage**: Replace UserDefaults with SQLite for better performance
2. **Incremental Sync**: Only fetch changed events instead of full refetch
3. **Conflict Resolution**: Handle duplicate events from multiple providers
4. **Event Editing**: Allow editing events directly in app
5. **Calendar Selection**: Let users choose specific calendars (not just primary)
6. **Offline Mode**: Better handling when network unavailable
7. **Sync Status**: Show last sync time and status per provider

---

## Testing Recommendations

### Unit Tests
- `CalendarProvider` implementations
- `MeetingPlatformDetector` URL detection
- `AutoJoinManager` monitoring logic
- Event status calculation
- Cache save/load operations

### Integration Tests
- OAuth flow end-to-end
- Multi-provider event aggregation
- Auto-join with countdown
- Notification scheduling
- Timer refetch mechanism

### UI Tests
- Calendar account connection flow
- Event display and filtering
- Pinned links management
- Settings configuration
- Auto-join countdown interaction

---

**Last Updated:** 2025-01-11  
**Version:** 1.0.0

