//
//  ContentView.swift
//  DoodlePopVIsionOS
//
//  Created by Kellie Ho on 2025-10-18.
//

import SwiftUI
import RealityKit

struct ContentView: View {
    @Environment(AppModel.self) var appModel

    var body: some View {
        ModelViewer()
    }
}

#Preview(windowStyle: .automatic) {
    ContentView()
        .environment(AppModel())
}
