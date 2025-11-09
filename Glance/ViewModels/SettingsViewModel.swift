//
//  SettingsViewModel.swift
//  Glance
//
//  Created by Hung Pham on 9/11/25.
//

import Foundation
import SwiftUI

class SettingsViewModel: ObservableObject {
    @AppStorage("glance_autoLaunch") var autoLaunch = true
    @AppStorage("glance_use24HourFormat") var use24HourFormat = false
    @AppStorage("glance_notification15min") var notification15min = true
    @AppStorage("glance_notification10min") var notification10min = true
    @AppStorage("glance_notification5min") var notification5min = true
    @AppStorage("glance_notification2min") var notification2min = false
    @AppStorage("glance_notificationSound") var notificationSound = true
}
