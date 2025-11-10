//
//  GoogleOAuthManager.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation
import AppKit
import AuthenticationServices

/// Manages Google OAuth authentication flow
/// Uses custom URL scheme (loopback/localhost is blocked by Google)
/// For macOS desktop apps, must use "Desktop app" client type with custom URL scheme
class GoogleOAuthManager: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = GoogleOAuthManager()
    
    // Google OAuth Configuration
    // Loopback (localhost) flow is blocked by Google - must use custom URL scheme
    // In Google Cloud Console, create OAuth client with type "Desktop app"
    // Add redirect URI: com.utilsawesome.Glance:/oauth/callback
    private let clientId = "69646241287-eanobhf7kvlfbnnvdntl3t9e1v6mthon.apps.googleusercontent.com"
    private let redirectURI = "com.utilsawesome.Glance:/oauth/callback"
    private let scopes = [
        "https://www.googleapis.com/auth/calendar.readonly",
        "https://www.googleapis.com/auth/calendar.events.readonly"
    ]
    
    private var currentAuthContinuation: CheckedContinuation<OAuthTokens, Error>?
    private var webAuthSession: ASWebAuthenticationSession?
    
    private override init() {
        super.init()
    }
    
    /// Start OAuth flow using ASWebAuthenticationSession
    func authenticate() async throws -> OAuthTokens {
        return try await withCheckedThrowingContinuation { continuation in
            currentAuthContinuation = continuation
            
            // Build OAuth authorization URL
            var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
            components.queryItems = [
                URLQueryItem(name: "client_id", value: clientId),
                URLQueryItem(name: "redirect_uri", value: redirectURI),
                URLQueryItem(name: "response_type", value: "code"),
                URLQueryItem(name: "scope", value: scopes.joined(separator: " ")),
                URLQueryItem(name: "access_type", value: "offline"),
                URLQueryItem(name: "prompt", value: "consent")
            ]
            
            guard let authURL = components.url else {
                continuation.resume(throwing: OAuthError.invalidURL)
                return
            }
            
            print("🔗 Starting OAuth flow with redirect URI: \(redirectURI)")
            
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: "com.utilsawesome.Glance",
                completionHandler: { [weak self] callbackURL, error in
                    guard let self = self else { return }
                    
                    if let error = error {
                        let nsError = error as NSError
                        if nsError.domain == ASWebAuthenticationSessionErrorDomain,
                           nsError.code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                            self.currentAuthContinuation?.resume(throwing: OAuthError.userCancelled)
                        } else {
                            print("❌ OAuth session error: \(error)")
                            self.currentAuthContinuation?.resume(throwing: error)
                        }
                        self.currentAuthContinuation = nil
                        self.webAuthSession = nil
                        return
                    }
                    
                    guard let callbackURL = callbackURL else {
                        self.currentAuthContinuation?.resume(throwing: OAuthError.invalidURL)
                        self.currentAuthContinuation = nil
                        self.webAuthSession = nil
                        return
                    }
                    
                    print("✅ Received callback URL: \(callbackURL.absoluteString)")
                    
                    guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                          let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
                        print("⚠️ Missing authorization code in callback")
                        self.currentAuthContinuation?.resume(throwing: OAuthError.invalidURL)
                        self.currentAuthContinuation = nil
                        self.webAuthSession = nil
                        return
                    }
                    
                    Task {
                        do {
                            let tokens = try await self.exchangeCodeForTokens(code)
                            self.currentAuthContinuation?.resume(returning: tokens)
                            self.currentAuthContinuation = nil
                            self.webAuthSession = nil
                        } catch {
                            self.currentAuthContinuation?.resume(throwing: error)
                            self.currentAuthContinuation = nil
                            self.webAuthSession = nil
                        }
                    }
                }
            )
            
            session.presentationContextProvider = self
            session.start()
            self.webAuthSession = session
        }
    }
    
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        // Return the key window or create a new window if needed
        if let keyWindow = NSApplication.shared.windows.first(where: { $0.isKeyWindow }) {
            return keyWindow
        }
        // Fallback: create a temporary window
        let window = NSWindow()
        window.makeKeyAndOrderFront(nil)
        return window
    }
    
    /// Handle OAuth callback with authorization code (fallback for AppDelegate)
    func handleCallback(code: String) async throws -> OAuthTokens {
        print("🔄 GoogleOAuthManager.handleCallback called with code length: \(code.count)")
        
        let tokens = try await exchangeCodeForTokens(code)
        
        // Resume continuation if it exists (from authenticate() call)
        if let continuation = currentAuthContinuation {
            print("✅ Resuming authentication continuation")
            continuation.resume(returning: tokens)
            currentAuthContinuation = nil
        } else {
            print("⚠️ No active continuation found - callback may have been delayed")
        }
        
        return tokens
    }
    
    /// Exchange authorization code for access token
    private func exchangeCodeForTokens(_ code: String) async throws -> OAuthTokens {
        guard let tokenURL = URL(string: "https://oauth2.googleapis.com/token") else {
            print("❌ Invalid token exchange URL")
            throw OAuthError.tokenExchangeFailed
        }
        
        print("🔄 Exchanging code for tokens at: \(tokenURL.absoluteString)")
        print("   Redirect URI: \(redirectURI)")
        print("   Client ID: \(clientId.prefix(20))...")
        
        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30.0
        
        // Use URLComponents to properly encode form data
        var components = URLComponents()
        components.queryItems = [
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "grant_type", value: "authorization_code")
        ]
        
        // Remove leading "?" from query string
        let bodyString = components.query ?? ""
        request.httpBody = bodyString.data(using: .utf8)
        
        print("📤 Sending token exchange request...")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ Invalid HTTP response")
                throw OAuthError.tokenExchangeFailed
            }
            
            print("📥 Token exchange response: \(httpResponse.statusCode)")
            
            guard httpResponse.statusCode == 200 else {
                if let errorData = String(data: data, encoding: .utf8) {
                    print("❌ Token exchange failed (\(httpResponse.statusCode)): \(errorData)")
                }
                throw OAuthError.tokenExchangeFailed
            }
            
            let tokenResponse = try JSONDecoder().decode(GoogleTokenResponse.self, from: data)
            print("✅ Token exchange successful")
            
            return OAuthTokens(
                accessToken: tokenResponse.access_token,
                refreshToken: tokenResponse.refresh_token,
                expiresIn: tokenResponse.expires_in
            )
        } catch let error as NSError {
            print("❌ Network error during token exchange:")
            print("   Domain: \(error.domain)")
            print("   Code: \(error.code)")
            print("   Description: \(error.localizedDescription)")
            if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? NSError {
                print("   Underlying error: \(underlyingError)")
            }
            throw OAuthError.tokenExchangeFailed
        } catch {
            print("❌ Unexpected error during token exchange: \(error)")
            throw OAuthError.tokenExchangeFailed
        }
    }
    
    /// Refresh access token
    func refreshAccessToken(_ refreshToken: String) async throws -> OAuthTokens {
        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "refresh_token": refreshToken,
            "client_id": clientId,
            "grant_type": "refresh_token"
        ]
        
        request.httpBody = body.map { "\($0.key)=\($0.value)" }.joined(separator: "&").data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw OAuthError.tokenRefreshFailed
        }
        
        let tokenResponse = try JSONDecoder().decode(GoogleTokenResponse.self, from: data)
        
        return OAuthTokens(
            accessToken: tokenResponse.access_token,
            refreshToken: refreshToken, // Keep original refresh token
            expiresIn: tokenResponse.expires_in
        )
    }
}

struct OAuthTokens {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int
    let expirationDate: Date
    
    init(accessToken: String, refreshToken: String?, expiresIn: Int) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresIn = expiresIn
        self.expirationDate = Date().addingTimeInterval(TimeInterval(expiresIn))
    }
    
    var isExpired: Bool {
        Date() >= expirationDate
    }
}

struct GoogleTokenResponse: Codable {
    let access_token: String
    let refresh_token: String?
    let expires_in: Int
    let token_type: String
}

enum OAuthError: LocalizedError {
    case invalidURL
    case tokenExchangeFailed
    case tokenRefreshFailed
    case userCancelled
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid OAuth URL"
        case .tokenExchangeFailed:
            return "Failed to exchange authorization code for tokens"
        case .tokenRefreshFailed:
            return "Failed to refresh access token"
        case .userCancelled:
            return "User cancelled authentication"
        }
    }
}

