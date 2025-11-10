# Calendar Authentication Guide

## Two Approaches to Reading Calendar Events

### Approach 1: EventKit (Current - macOS Calendar App)
**How it works:**
- Users add Google/Outlook accounts in **System Settings > Internet Accounts**
- macOS syncs those calendars to the **Calendar app**
- Our app uses EventKit to read from the Calendar app
- **No separate login needed** in our app

**Pros:**
- ✅ Simple - uses native macOS integration
- ✅ No OAuth implementation needed
- ✅ Works with any calendar account added to macOS
- ✅ Automatic sync handled by macOS

**Cons:**
- ❌ Users must configure accounts in System Settings first
- ❌ Less control over sync timing
- ❌ Can't access calendars not synced to macOS Calendar app
- ❌ Dependent on macOS Calendar app

### Approach 2: Direct API Integration (Recommended)
**How it works:**
- Users login directly in our app using OAuth
- We fetch events directly from Google Calendar API / Microsoft Graph API
- **Bypasses macOS Calendar app completely**

**Pros:**
- ✅ Better user experience - login directly in app
- ✅ More control over data fetching
- ✅ Can access calendars not synced to macOS
- ✅ Independent of macOS Calendar app
- ✅ Can show which account events come from

**Cons:**
- ❌ Requires OAuth implementation
- ❌ Need to handle token refresh
- ❌ More complex code

## Recommended Hybrid Approach

**Best of both worlds:**
1. **Apple Calendar**: Use EventKit (no login needed)
2. **Google Calendar**: Direct OAuth login in app
3. **Outlook**: Direct OAuth login in app

This gives users flexibility:
- Use EventKit if they already have accounts synced
- Use direct login if they want to add accounts just for Glance
- Use both simultaneously

## Implementation Plan

We'll implement direct OAuth for Google and Outlook while keeping EventKit for Apple Calendar.

