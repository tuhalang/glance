//
//  MeetingPlatformDetector.swift
//  Glance
//
//  Created by Hung Pham on 11/1/25.
//

import Foundation

/// Detects meeting platforms from URLs and provides platform-specific handling
enum MeetingPlatform: String, CaseIterable {
    case zoom = "zoom"
    case googleMeet = "googlemeet"
    case microsoftTeams = "teams"
    case webex = "webex"
    case gotomeeting = "gotomeeting"
    case bluejeans = "bluejeans"
    case jitsi = "jitsi"
    case unknown = "unknown"
    
    var displayName: String {
        switch self {
        case .zoom: return "Zoom"
        case .googleMeet: return "Google Meet"
        case .microsoftTeams: return "Microsoft Teams"
        case .webex: return "Webex"
        case .gotomeeting: return "GoToMeeting"
        case .bluejeans: return "BlueJeans"
        case .jitsi: return "Jitsi"
        case .unknown: return "Unknown"
        }
    }
    
    var icon: String {
        switch self {
        case .zoom: return "video.fill"
        case .googleMeet: return "video.fill"
        case .microsoftTeams: return "video.fill"
        case .webex: return "video.fill"
        case .gotomeeting: return "video.fill"
        case .bluejeans: return "video.fill"
        case .jitsi: return "video.fill"
        case .unknown: return "link"
        }
    }
}

struct MeetingInfo {
    let platform: MeetingPlatform
    let url: URL
    let meetingId: String?
    let joinUrl: URL
    
    init(platform: MeetingPlatform, url: URL, meetingId: String? = nil) {
        self.platform = platform
        self.url = url
        self.meetingId = meetingId
        self.joinUrl = url
    }
}

/// Utility class for detecting and handling meeting platforms
class MeetingPlatformDetector {
    static let shared = MeetingPlatformDetector()
    
    private init() {}
    
    /// Detect meeting platform from URL
    func detectPlatform(from url: URL) -> MeetingPlatform {
        let urlString = url.absoluteString.lowercased()
        
        // Zoom patterns
        if urlString.contains("zoom.us") || urlString.contains("zoom.com") {
            return .zoom
        }
        
        // Google Meet patterns
        if urlString.contains("meet.google.com") || urlString.contains("hangouts.google.com") {
            return .googleMeet
        }
        
        // Microsoft Teams patterns
        if urlString.contains("teams.microsoft.com") || urlString.contains("teams.live.com") {
            return .microsoftTeams
        }
        
        // Webex patterns
        if urlString.contains("webex.com") || urlString.contains("cisco.webex.com") {
            return .webex
        }
        
        // GoToMeeting patterns
        if urlString.contains("gotomeeting.com") || urlString.contains("gotowebinar.com") {
            return .gotomeeting
        }
        
        // BlueJeans patterns
        if urlString.contains("bluejeans.com") {
            return .bluejeans
        }
        
        // Jitsi patterns
        if urlString.contains("jitsi.org") || urlString.contains("meet.jit.si") {
            return .jitsi
        }
        
        return .unknown
    }
    
    /// Extract meeting information from URL
    func extractMeetingInfo(from url: URL) -> MeetingInfo? {
        let platform = detectPlatform(from: url)
        
        guard platform != .unknown else {
            return nil
        }
        
        let meetingId = extractMeetingId(from: url, platform: platform)
        
        return MeetingInfo(platform: platform, url: url, meetingId: meetingId)
    }
    
    /// Check if URL is a meeting link
    func isMeetingLink(_ url: URL) -> Bool {
        return detectPlatform(from: url) != .unknown
    }
    
    /// Extract meeting ID from URL based on platform
    private func extractMeetingId(from url: URL, platform: MeetingPlatform) -> String? {
        let urlString = url.absoluteString
        
        switch platform {
        case .zoom:
            // Zoom URL formats:
            // https://zoom.us/j/123456789
            // https://zoom.us/j/123456789?pwd=xxx
            if let match = urlString.range(of: #"/j/(\d+)"#, options: .regularExpression) {
                return String(urlString[match])
            }
            
        case .googleMeet:
            // Google Meet URL format: https://meet.google.com/abc-defg-hij
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let path = components.path.components(separatedBy: "/").last,
               !path.isEmpty {
                return path
            }
            
        case .microsoftTeams:
            // Teams URL format: https://teams.microsoft.com/l/meetup-join/...
            if let match = urlString.range(of: #"meetup-join/[^/]+"#, options: .regularExpression) {
                return String(urlString[match])
            }
            
        case .webex:
            // Webex URL format: https://example.webex.com/webexapp.php?MTID=xxx
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let queryItems = components.queryItems,
               let mtid = queryItems.first(where: { $0.name == "MTID" })?.value {
                return mtid
            }
            
        default:
            break
        }
        
        return nil
    }
    
    /// Get the best join URL for a meeting platform
    func getJoinUrl(for meetingInfo: MeetingInfo) -> URL {
        return meetingInfo.joinUrl
    }
}

