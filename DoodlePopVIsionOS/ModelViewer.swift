//
//  ModelViewer.swift
//  DoodlePopVIsionOS
//
//  Created by Kellie Ho on 2025-10-18.
//

import SwiftUI
import RealityKit

struct ModelViewer: View {
    @Environment(AppModel.self) var appModel
    @State private var selectedObject: ThreeDObject?
    @State private var isLoading = false
    @State private var showingPreviewModal = false
    @State private var previewObject: ThreeDObject?
    
    var body: some View {
        HStack(spacing: 0) {
            // Left panel - Object list
            VStack(alignment: .leading, spacing: 16) {
                Text("3D Objects")
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding(.horizontal)
                
                if appModel.threeDObjectManager.isLoading {
                    HStack {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Loading objects...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                } else if appModel.threeDObjectManager.objects.isEmpty {
                    Text("No 3D objects found")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(appModel.threeDObjectManager.objects) { object in
                                ObjectRow(
                                    object: object,
                                    isSelected: selectedObject?.id == object.id,
                                    isLoading: appModel.threeDObjectLoader.isLoading(object.id),
                                    isLoaded: appModel.threeDObjectLoader.isLoaded(object.id),
                                onSelect: { 
                                    selectedObject = object
                                    loadObject(object)
                                },
                                onLoad: {
                                    loadObject(object)
                                },
                                onUnload: {
                                    unloadObject(object)
                                },
                                onPreview: {
                                    previewObject = object
                                    showingPreviewModal = true
                                }
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                
                if let errorMessage = appModel.threeDObjectManager.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.horizontal)
                }
            }
            .frame(width: 300)
            .background(.regularMaterial)
            
            Divider()
            
            // Right panel - 3D Model viewer
            VStack {
                if let selectedObject = selectedObject {
                    Text(selectedObject.name)
                        .font(.headline)
                        .padding()
                    
                    if let entity = appModel.threeDObjectLoader.loadedEntities[selectedObject.id] {
                        VStack {
                            RealityView { content in
                                // Add the loaded 3D model
                                content.add(entity)
                                
                                // Add some lighting to make the object more visible
                                let light = DirectionalLight()
                                light.light.intensity = 1000
                                light.position = [0, 2, 0]
                                content.add(light)
                            } update: { content in
                                // Update the model if needed
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .gesture(
                                // Add rotation gesture for interaction
                                DragGesture()
                                    .onChanged { value in
                                        // Rotate the entity based on drag
                                        let rotation = Float(value.translation.width) * 0.01
                                        entity.orientation = simd_quatf(angle: rotation, axis: [0, 1, 0])
                                    }
                            )
                            
                            VStack(spacing: 4) {
                                if selectedObject.isUsdz {
                                    Text("Note: File detected as GLB format (misnamed as USDZ)")
                                        .font(.caption2)
                                        .foregroundColor(.orange)
                                        .padding(.horizontal)
                                } else {
                                    Text("Note: GLB files display as placeholders on visionOS")
                                        .font(.caption2)
                                        .foregroundColor(.orange)
                                        .padding(.horizontal)
                                }
                                
                                Text("Drag to rotate • Physics enabled for interaction")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal)
                            }
                        }
                    } else if appModel.threeDObjectLoader.isLoading(selectedObject.id) {
                        VStack {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("Loading model...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        VStack(spacing: 12) {
                            Image(systemName: "cube.box")
                                .font(.system(size: 50))
                                .foregroundColor(.secondary)
                            Text("Model not loaded")
                                .font(.caption)
                                .foregroundColor(.secondary)
                    if selectedObject.isUsdz {
                        Text("Note: File detected as GLB format (misnamed as USDZ)")
                            .font(.caption2)
                            .foregroundColor(.orange)
                            .multilineTextAlignment(.center)
                    } else {
                        Text("Note: GLB files show as placeholders on visionOS")
                            .font(.caption2)
                            .foregroundColor(.orange)
                            .multilineTextAlignment(.center)
                    }
                            Button("Load Model") {
                                loadObject(selectedObject)
                            }
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    VStack {
                        Image(systemName: "cube.box")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text("Select a 3D object to view")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            Task {
                await appModel.threeDObjectManager.loadObjects()
            }
        }
        .sheet(isPresented: $showingPreviewModal) {
            if let object = previewObject {
                ObjectPreviewModal(object: object, onUse: {
                    selectedObject = object
                    loadObject(object)
                    showingPreviewModal = false
                })
            }
        }
    }
    
    private func loadObject(_ object: ThreeDObject) {
        Task {
            if let url = await appModel.threeDObjectManager.downloadObject(object) {
                await appModel.threeDObjectLoader.load3DObject(from: url, for: object.id, isUsdz: object.isUsdz)
            }
        }
    }
    
    private func unloadObject(_ object: ThreeDObject) {
        appModel.threeDObjectLoader.unloadEntity(for: object.id)
        if selectedObject?.id == object.id {
            selectedObject = nil
        }
    }
    
    private func deleteObject(_ object: ThreeDObject) {
        Task {
            await appModel.threeDObjectManager.deleteObject(object)
            if selectedObject?.id == object.id {
                selectedObject = nil
            }
        }
    }
}

struct ObjectRow: View {
    let object: ThreeDObject
    let isSelected: Bool
    let isLoading: Bool
    let isLoaded: Bool
    let onSelect: () -> Void
    let onLoad: () -> Void
    let onUnload: () -> Void
    let onPreview: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(object.name)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
                
                HStack {
                    Text(object.formattedSize)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text(object.fileTypeDisplay)
                        .font(.caption2)
                        .foregroundColor(object.isUsdz ? .green : .orange)
                        .fontWeight(.medium)
                    
                    Text("•")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text(object.formattedDate)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if isLoading {
                ProgressView()
                    .scaleEffect(0.6)
            } else if isLoaded {
                Button("Unload") {
                    onUnload()
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            } else {
                Button("Load") {
                    onLoad()
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
            
            Button(action: onPreview) {
                Image(systemName: "eye")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
            .foregroundColor(.blue)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        )
        .onTapGesture {
            onSelect()
        }
    }
}

struct ObjectPreviewModal: View {
    let object: ThreeDObject
    let onUse: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var previewEntity: Entity?
    @State private var isLoading = true
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Object name and details
                VStack(spacing: 8) {
                    Text(object.name)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    HStack {
                        Text("Size: \(object.formattedSize)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("•")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("Type: \(object.fileTypeDisplay)")
                            .font(.caption)
                            .foregroundColor(object.isUsdz ? .green : .orange)
                            .fontWeight(.medium)
                    }
                }
                .padding()
                
                // 3D Preview
                ZStack {
                    if isLoading {
                        VStack {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("Loading preview...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } else if let entity = previewEntity {
                        RealityView { content in
                            content.add(entity)
                            
                            // Add lighting for better preview
                            let light = DirectionalLight()
                            light.light.intensity = 1000
                            light.position = [0, 2, 0]
                            content.add(light)
                        } update: { content in
                            // Update the model if needed
                        }
                        .frame(height: 300)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    let rotation = Float(value.translation.width) * 0.01
                                    entity.orientation = simd_quatf(angle: rotation, axis: [0, 1, 0])
                                }
                        )
                    } else {
                        VStack {
                            Image(systemName: "cube.box")
                                .font(.system(size: 50))
                                .foregroundColor(.secondary)
                            Text("Preview not available")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(height: 300)
                    }
                }
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Action buttons
                VStack(spacing: 12) {
                    Button("Use This Object") {
                        onUse()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    
                    Text("Drag to rotate preview")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding()
                
                Spacer()
            }
            .navigationTitle("Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            loadPreview()
        }
    }
    
    private func loadPreview() {
        Task {
            // Create a preview entity (placeholder for now)
            let preview = createPreviewEntity()
            await MainActor.run {
                self.previewEntity = preview
                self.isLoading = false
            }
        }
    }
    
    private func createPreviewEntity() -> Entity {
        let container = Entity()
        container.name = "\(object.id)_preview"
        
        if object.name.contains("nanobanana") {
            // Create a banana preview
            let banana = ModelEntity(mesh: .generateCylinder(height: 0.3, radius: 0.08))
            banana.model?.materials = [SimpleMaterial(color: .yellow, isMetallic: false)]
            banana.name = "banana_preview"
            container.addChild(banana)
            
            let stem = ModelEntity(mesh: .generateCylinder(height: 0.08, radius: 0.015))
            stem.model?.materials = [SimpleMaterial(color: .green, isMetallic: false)]
            stem.position = [0, 0.15, 0]
            stem.name = "banana_stem_preview"
            container.addChild(stem)
        } else {
            // Create a generic preview
            let box = ModelEntity(mesh: .generateBox(size: 0.15))
            box.model?.materials = [SimpleMaterial(color: .blue, isMetallic: false)]
            box.name = "generic_preview"
            container.addChild(box)
        }
        
        return container
    }
}

#Preview {
    ModelViewer()
        .environment(AppModel())
}
