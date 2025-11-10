# Glance - Development Todo List

## Phase 2 Features 🚀

### 1. Google Calendar / Outlook Integration ✅
- [x] Create `CalendarProvider` protocol
- [x] Implement `GoogleCalendarProvider` with OAuth
- [x] Implement `OutlookCalendarProvider` with OAuth
- [x] Update `EventViewModel` to support multiple providers
- [x] Create calendar account management UI (`CalendarAccountsView`)
- [x] Add calendar selection/sync preferences in Settings
- [x] Handle OAuth token refresh
- [x] Test multi-calendar event aggregation
- [x] Error handling for API failures (basic implementation)
- [x] Documentation for calendar providers (OAuth setup guides)

**Priority**: High  
**Estimated Effort**: 3-4 weeks  
**Dependencies**: Google Calendar API, Microsoft Graph API

---

### 2. Meeting Join Detection (Auto-open Zoom) ✅
- [x] Create `MeetingPlatformDetector` utility
- [x] Detect URLs for Zoom, Teams, Google Meet, WebEx, etc.
- [x] Implement auto-join logic in `AutoJoinManager`
- [x] Add background monitoring for live events
- [x] Create auto-join settings UI
- [x] Add notification before auto-joining (countdown alert)
- [x] Handle multiple meeting platforms
- [x] Test auto-join functionality
- [x] Add user confirmation option (countdown with cancel)
- [x] Prevent duplicate joins (isAutoJoined flag tracking)

**Priority**: High  
**Estimated Effort**: 1-2 weeks  
**Dependencies**: URL detection patterns, background tasks

---

### 3. Event Storage & Automatic Refetch ✅
- [x] Implement local event caching using UserDefaults
- [x] Create `CachedEvent` model for storage
- [x] Load cached events on app startup for fast loading
- [x] Implement 5-minute automatic refetch timer
- [x] Automatic notification scheduling on each refetch
- [x] Automatic auto-join monitoring update on each refetch
- [x] Preserve `isAutoJoined` flag across refetches
- [x] Backward compatibility with old cached event format
- [x] Manual refresh capability

**Priority**: High  
**Estimated Effort**: 1 week  
**Status**: ✅ Complete

---

### 4. Keyboard Shortcuts (⌘+1, ⌘+2, etc.)
- [ ] Create `ShortcutManager` class
- [ ] Implement global keyboard shortcut registration
- [ ] Map shortcuts to pinned links (⌘+1, ⌘+2, etc.)
- [ ] Add shortcut to open/close popover
- [ ] Create shortcuts settings UI
- [ ] Handle shortcut conflicts
- [ ] Support modifier keys (⌘, ⌥, ⌃, ⇧)
- [ ] Test shortcuts in different contexts
- [ ] Add visual feedback for shortcuts

**Priority**: Medium  
**Estimated Effort**: 1 week  
**Dependencies**: NSApplication, Carbon framework

---

### 5. Drag to Reorder Pinned Links
- [ ] Add drag-and-drop support to `PinnedLinksSection`
- [ ] Implement `onMove` modifier
- [ ] Add visual feedback during drag
- [ ] Update `EventViewModel` to handle reordering
- [ ] Persist order to UserDefaults
- [ ] Add haptic feedback
- [ ] Test reordering functionality
- [ ] Handle edge cases (empty list, single item)

**Priority**: Medium  
**Estimated Effort**: 3-5 days  
**Dependencies**: SwiftUI drag-and-drop APIs

---

### 6. Right-Click Context Menu on Events
- [ ] Add `contextMenu` to `EventCard`
- [ ] Implement "Join Meeting" action
- [ ] Implement "Copy Link" action
- [ ] Implement "Add to Calendar" action
- [ ] Implement "Copy Event Details" action
- [ ] Add platform-specific actions
- [ ] Handle actions based on event type
- [ ] Test context menu functionality
- [ ] Add keyboard shortcuts to menu items

**Priority**: Medium  
**Estimated Effort**: 2-3 days  
**Dependencies**: SwiftUI contextMenu, URL handling

---

### 7. Meeting Analytics Dashboard
- [ ] Create `AnalyticsViewModel`
- [ ] Implement data aggregation logic
- [ ] Create `AnalyticsView` component
- [ ] Add weekly/monthly summaries
- [ ] Implement meeting type breakdown
- [ ] Add time zone analysis
- [ ] Create charts/visualizations
- [ ] Add export functionality
- [ ] Test analytics calculations
- [ ] Add settings for analytics preferences

**Priority**: Low  
**Estimated Effort**: 2-3 weeks  
**Dependencies**: Chart library (Swift Charts), data aggregation

---

## Phase 3 Features 🔮

### 8. iCloud Sync for Pinned Links
- [ ] Set up CloudKit container
- [ ] Create `CloudSyncManager` class
- [ ] Implement sync logic for pinned links
- [ ] Handle conflict resolution
- [ ] Add sync status indicator
- [ ] Test sync across devices
- [ ] Handle offline scenarios
- [ ] Add sync settings UI
- [ ] Error handling for sync failures

**Priority**: Medium  
**Estimated Effort**: 2 weeks  
**Dependencies**: CloudKit framework

---

### 9. Team Sharing (Shared Quick Links)
- [ ] Design team sharing data model
- [ ] Create backend service or CloudKit schema
- [ ] Implement team management UI
- [ ] Add invitation system
- [ ] Implement permission management
- [ ] Create shared link collections
- [ ] Add team member management
- [ ] Test sharing functionality
- [ ] Handle team conflicts

**Priority**: Low  
**Estimated Effort**: 3-4 weeks  
**Dependencies**: Backend service or CloudKit, team management

---

### 10. AI Meeting Insights
- [ ] Research AI service integration (OpenAI, etc.)
- [ ] Create `AIServiceManager` class
- [ ] Implement meeting summary generation
- [ ] Add action item extraction
- [ ] Implement meeting effectiveness scoring
- [ ] Add smart scheduling suggestions
- [ ] Create insights UI
- [ ] Handle API rate limits
- [ ] Test AI integration
- [ ] Add privacy controls

**Priority**: Low  
**Estimated Effort**: 4-5 weeks  
**Dependencies**: AI service API, natural language processing

---

### 11. Travel Time Calculation
- [ ] Integrate CoreLocation for user location
- [ ] Integrate MapKit for route calculation
- [ ] Create `TravelTimeCalculator` class
- [ ] Calculate travel time to meeting locations
- [ ] Add departure reminders
- [ ] Implement location-based notifications
- [ ] Update event status with travel time
- [ ] Add travel time settings
- [ ] Test location services
- [ ] Handle location permissions

**Priority**: Medium  
**Estimated Effort**: 2-3 weeks  
**Dependencies**: CoreLocation, MapKit, location permissions

---

### 12. Slack/Teams Integration
- [ ] Research Slack API integration
- [ ] Research Teams API integration
- [ ] Create `SlackIntegrationManager` class
- [ ] Create `TeamsIntegrationManager` class
- [ ] Implement OAuth authentication
- [ ] Add webhook support
- [ ] Implement meeting reminder posting
- [ ] Add meeting status updates
- [ ] Create integration settings UI
- [ ] Test integrations
- [ ] Handle API errors

**Priority**: Low  
**Estimated Effort**: 3-4 weeks  
**Dependencies**: Slack API, Microsoft Teams API, webhooks

---

## Technical Debt & Improvements 🔧

### Code Quality
- [ ] Fix Swift 6 language mode warnings
- [ ] Add comprehensive unit tests
- [ ] Add UI tests for critical flows
- [ ] Improve error handling
- [ ] Add logging framework
- [ ] Code documentation

### Performance
- [x] Optimize event loading (cached events on startup)
- [x] Implement event caching (UserDefaults with CachedEvent model)
- [ ] Optimize timeline rendering
- [x] Background refresh optimization (5-minute timer with automatic scheduling)

### UI/UX
- [ ] Improve accessibility (VoiceOver)
- [ ] Add keyboard navigation
- [ ] High contrast mode support
- [ ] Dark mode improvements
- [ ] Animation polish

### Infrastructure
- [ ] CI/CD pipeline setup
- [ ] Automated testing
- [ ] Crash reporting (Sentry, etc.)
- [ ] Analytics integration
- [ ] App Store preparation

---

## Notes

### Priority Levels
- **High**: Core functionality, user-requested features
- **Medium**: Nice-to-have features, quality improvements
- **Low**: Future enhancements, experimental features

### Estimated Effort
- Based on single developer working full-time
- Includes design, implementation, testing, and documentation
- May vary based on complexity and dependencies

### Dependencies
- External APIs may require approval/keys
- Some features depend on macOS version support
- Third-party libraries may need evaluation

---

## Progress Tracking

**Phase 1**: ✅ Complete  
**Phase 2**: 🚧 In Progress (3/7 features complete)
  - ✅ Google Calendar / Outlook Integration
  - ✅ Meeting Join Detection (Auto-open Zoom)
  - ✅ Event Storage & 5-minute Refetch Timer
  - [ ] Keyboard Shortcuts
  - [ ] Drag to Reorder Pinned Links
  - [ ] Right-Click Context Menu on Events
  - [ ] Meeting Analytics Dashboard  
**Phase 3**: 📋 Planned (0/6 features)

### Recently Completed (2025-01-11)
- ✅ Multi-calendar provider support (Google, Outlook, Apple)
- ✅ OAuth authentication with ASWebAuthenticationSession
- ✅ Event caching with UserDefaults for fast startup
- ✅ 5-minute automatic refetch timer
- ✅ Automatic notification scheduling on refetch
- ✅ Automatic auto-join monitoring update on refetch
- ✅ Auto-join status tracking (prevents duplicate joins)
- ✅ Local event storage with isAutoJoined flag persistence

Last Updated: 2025-01-11

