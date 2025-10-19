//
//  AppModel.swift
//  DoodlePopVIsionOS
//
//  Created by Kellie Ho on 2025-10-18.
//

import SwiftUI

/// Maintains app-wide state
@MainActor
@Observable
class AppModel {
    // 3D Object Management
    let threeDObjectManager = ThreeDObjectManager()
    let threeDObjectLoader = ThreeDObjectLoader()
}
