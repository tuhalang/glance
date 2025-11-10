//
//  OutlookOAuthManager.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation
import AppKit
import AuthenticationServices

/// Manages Microsoft Outlook/Office 365 OAuth authentication flow
/// Uses ASWebAuthenticationSession for in-app authentication (consistent with Google)
class OutlookOAuthManager: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = OutlookOAuthManager()
    
    // Microsoft OAuth Configuration
    // TODO: Replace with your actual Azure AD App Registration details
    private let clientId = "YOUR_AZURE_CLIENT_ID"
    private let redirectURI = "com.utilsawesome.Glance:/oauth/callback"
    private let tenantId = "common" // or your specific tenant ID
    private let scopes = [
        "https://graph.microsoft.com/Calendars.Read",
        "https://graph.microsoft.com/User.Read"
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
            var components = URLComponents(string: "https://login.microsoftonline.com/\(tenantId)/oauth2/v2.0/authorize")!
            components.queryItems = [
                URLQueryItem(name: "client_id", value: clientId),
                URLQueryItem(name: "redirect_uri", value: redirectURI),
                URLQueryItem(name: "response_type", value: "code"),
                URLQueryItem(name: "scope", value: scopes.joined(separator: " ")),
                URLQueryItem(name: "response_mode", value: "query"),
                URLQueryItem(name: "state", value: "outlook") // Add state to identify provider
            ]
            
            guard let authURL = components.url else {
                continuation.resume(throwing: OAuthError.invalidURL)
                return
            }
            
            print("🔗 Starting Outlook OAuth flow with redirect URI: \(redirectURI)")
            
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
        print("🔄 OutlookOAuthManager.handleCallback called with code length: \(code.count)")
        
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
        guard let tokenURL = URL(string: "https://login.microsoftonline.com/\(tenantId)/oauth2/v2.0/token") else {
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
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "scope", value: scopes.joined(separator: " "))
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
            
            let tokenResponse = try JSONDecoder().decode(OutlookTokenResponse.self, from: data)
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
        guard let tokenURL = URL(string: "https://login.microsoftonline.com/\(tenantId)/oauth2/v2.0/token") else {
            throw OAuthError.tokenRefreshFailed
        }
        
        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30.0
        
        // Use URLComponents to properly encode form data
        var components = URLComponents()
        components.queryItems = [
            URLQueryItem(name: "refresh_token", value: refreshToken),
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "grant_type", value: "refresh_token"),
            URLQueryItem(name: "scope", value: scopes.joined(separator: " "))
        ]
        
        // Remove leading "?" from query string
        let bodyString = components.query ?? ""
        request.httpBody = bodyString.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            if let httpResponse = response as? HTTPURLResponse,
               let errorData = String(data: data, encoding: .utf8) {
                print("❌ Token refresh failed (\(httpResponse.statusCode)): \(errorData)")
            }
            throw OAuthError.tokenRefreshFailed
        }
        
        let tokenResponse = try JSONDecoder().decode(OutlookTokenResponse.self, from: data)
        
        return OAuthTokens(
            accessToken: tokenResponse.access_token,
            refreshToken: refreshToken, // Keep original refresh token
            expiresIn: tokenResponse.expires_in
        )
    }
}

struct OutlookTokenResponse: Codable {
    let access_token: String
    let refresh_token: String?
    let expires_in: Int
    let token_type: String
}

