# OAuth Setup Guide for Glance

## Summary: Two Ways to Read Calendar Events

### Option 1: Use macOS Calendar App (EventKit) - Current Approach ✅
**No login needed in Glance!**

1. User adds Google/Outlook account in **System Settings > Internet Accounts**
2. macOS syncs calendars to Calendar app
3. Glance reads from Calendar app using EventKit
4. **Works immediately** - no OAuth setup needed

**Pros:** Simple, works out of the box  
**Cons:** Requires users to configure accounts in System Settings first

### Option 2: Direct OAuth Login (New Implementation) 🆕
**Users login directly in Glance app**

1. User clicks "Connect Google Calendar" in Glance settings
2. Browser opens for OAuth login
3. User authorizes Glance
4. Glance fetches events directly from Google Calendar API
5. **No macOS Calendar app needed**

**Pros:** Better UX, works independently  
**Cons:** Requires OAuth setup (see below)

## Setup Instructions for Direct OAuth

### Google Calendar OAuth Setup

1. **Create Google Cloud Project**
   - Go to https://console.cloud.google.com
   - Create new project or select existing
   - Enable "Google Calendar API"

2. **Create OAuth 2.0 Credentials**
   - Go to "APIs & Services" > "Credentials"
   - Click "Create Credentials" > "OAuth client ID"
   - **Application type: "Web application"** (required for HTTP redirect URIs)
     - ⚠️ **Important:** Google OAuth 2.0 policy requires HTTP/HTTPS redirect URIs for desktop apps
     - Custom URL schemes are NOT accepted by Google
   - Add authorized redirect URI: `http://localhost:8080/oauth/callback`
     - ⚠️ **Critical:** Must be exactly `http://localhost:8080/oauth/callback` (not `https://`)
     - This is a localhost redirect URI as required by Google's OAuth 2.0 policy
   - Copy the Client ID

3. **Update Code**
   - Open `Glance/Providers/OAuth/GoogleOAuthManager.swift`
   - The Client ID is already configured (or replace with your actual Client ID)
   - The redirect URI is already set to: `http://localhost:8080/oauth/callback`
   - The app uses `ASWebAuthenticationSession` which handles localhost redirects automatically

4. **No URL Scheme Needed**
   - Google OAuth uses HTTP localhost redirects, not custom URL schemes
   - `ASWebAuthenticationSession` handles the callback automatically
   - The custom URL scheme in `Info.plist` is only used for Outlook OAuth

### Microsoft Outlook OAuth Setup

1. **Register App in Azure AD**
   - Go to https://portal.azure.com
   - Navigate to "Azure Active Directory" > "App registrations"
   - Click "New registration"
   - Name: "Glance"
   - **Platform:** Select "Mobile and desktop applications"
   - Redirect URI: `com.utilsawesome.Glance:/oauth/callback`
   - Copy Application (client) ID

2. **Configure API Permissions**
   - Go to "API permissions"
   - Add permissions:
     - Microsoft Graph > Delegated > `Calendars.Read`
     - Microsoft Graph > Delegated > `User.Read`
   - Click "Grant admin consent"

3. **Update Code**
   - Open `Glance/Providers/OAuth/OutlookOAuthManager.swift`
   - Replace `YOUR_AZURE_CLIENT_ID` with your Application ID

## How It Works

### Current Flow (EventKit)
```
User → System Settings → Add Google Account → macOS Calendar App → EventKit → Glance
```

### New Flow (Direct OAuth)
```
User → Glance Settings → "Connect Google" → Browser OAuth → Google API → Glance
```

## Recommendation

**Use both approaches:**
- **Apple Calendar**: Always use EventKit (native, no setup)
- **Google/Outlook**: 
  - Option A: Use EventKit if user already has accounts synced
  - Option B: Use direct OAuth if user wants to add account just for Glance
  - Let users choose in settings!

This gives maximum flexibility and best user experience.

## Troubleshooting

### Google OAuth Issues

**Q: "Desktop app" option not available?**  
A: Use "Web application" instead. It works the same way with custom URL schemes.

**Q: Redirect URI not working?**  
A: Make sure:
- Redirect URI in Google Console matches exactly: `http://localhost:8080/oauth/callback`
- Must use `http://` (not `https://`) for localhost
- Port `8080` must match the port in the code
- Google requires HTTP/HTTPS redirect URIs (custom URL schemes are rejected)

**Q: "Error 400: invalid_request" or "redirect_uri_mismatch" error?**  
A: The redirect URI in Google Console must match exactly what's in your code:
- Check for typos in the redirect URI
- Ensure format is: `http://localhost:8080/oauth/callback` (with `http://` not `https://`)
- Verify the port number matches (8080)
- **Important:** Google does NOT accept custom URL schemes like `com.utilsawesome.Glance://oauth/callback`

### Testing OAuth Flow

1. Run the app
2. Click "Connect Google Calendar" in settings
3. A browser window should open with Google login (handled by `ASWebAuthenticationSession`)
4. After login, Google redirects to `http://localhost:8080/oauth/callback?code=...`
5. `ASWebAuthenticationSession` automatically captures the callback and extracts the authorization code
6. App exchanges the code for access and refresh tokens
7. Tokens are saved securely and calendar events are loaded

**Note:** `ASWebAuthenticationSession` handles the localhost redirect automatically - no manual URL scheme handling needed!
