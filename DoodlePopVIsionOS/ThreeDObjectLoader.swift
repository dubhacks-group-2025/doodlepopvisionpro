//
//  ThreeDObjectLoader.swift
//  DoodlePopVIsionOS
//
//  Created by Kellie Ho on 2025-10-18.
//

import Foundation
import RealityKit
import SwiftUI
import Combine

@MainActor
class ThreeDObjectLoader: ObservableObject {
    @Published var loadedEntities: [String: Entity] = [:]
    @Published var loadingStates: [String: Bool] = [:]
    
    func load3DObject(from url: URL, for objectId: String, isUsdz: Bool = false) async -> Entity? {
        loadingStates[objectId] = true
        
        do {
            let fileType = isUsdz ? "USDZ" : "GLB"
            print("Loading \(fileType) file from: \(url.path)")
            print("File exists: \(FileManager.default.fileExists(atPath: url.path))")
            
            // Try different methods to load the 3D file
            var entity: Entity?
            
            if isUsdz {
                // For USDZ files, first check the actual file format
                let data = try Data(contentsOf: url)
                print("File data size: \(data.count) bytes")
                
                // Check the file header to determine actual format
                let actualFileType: String
                if data.count >= 4 {
                    let header = String(data: data.prefix(4), encoding: .ascii) ?? ""
                    print("File header: \(header)")
                    
                    if header == "glTF" {
                        actualFileType = "GLB"
                        print("File is actually a GLB file, not USDZ")
                    } else if header.hasPrefix("PK") {
                        actualFileType = "USDZ"
                        print("File appears to be a valid USDZ file")
                    } else {
                        actualFileType = "Unknown"
                        print("Unknown file format")
                    }
                } else {
                    actualFileType = "Unknown"
                }
                
                // Try loading based on actual file format
                if actualFileType == "GLB" {
                    // Treat as GLB file even though it has .usdz extension
                    do {
                        entity = try await Entity(contentsOf: url)
                        print("Successfully loaded GLB file (misnamed as USDZ)")
                    } catch {
                        print("GLB Entity(contentsOf:) failed: \(error)")
                        
                        // Try as ModelEntity
                        do {
                            let modelEntity = try await ModelEntity(contentsOf: url)
                            entity = modelEntity
                            print("Successfully loaded GLB as ModelEntity")
                        } catch {
                            print("GLB ModelEntity(contentsOf:) failed: \(error)")
                            
                            // Create fallback for GLB
                            let fallbackEntity = Entity()
                            fallbackEntity.name = objectId
                            let placeholderEntity = createPlaceholderEntity(for: objectId, fileSize: data.count)
                            fallbackEntity.addChild(placeholderEntity)
                            entity = fallbackEntity
                            print("Created GLB fallback entity")
                        }
                    }
                } else {
                    // Try loading as actual USDZ
                    do {
                        let scene = try await Entity.load(contentsOf: url)
                        entity = scene
                        print("Successfully loaded USDZ scene using Entity.load(contentsOf:)")
                    } catch {
                        print("USDZ Entity.load(contentsOf:) failed: \(error)")
                        
                        // Try direct Entity loading
                        do {
                            entity = try await Entity(contentsOf: url)
                            print("Successfully loaded USDZ entity using Entity(contentsOf:)")
                        } catch {
                            print("USDZ Entity(contentsOf:) failed: \(error)")
                            
                            // Try as ModelEntity
                            do {
                                let modelEntity = try await ModelEntity(contentsOf: url)
                                entity = modelEntity
                                print("Successfully loaded USDZ as ModelEntity")
                            } catch {
                                print("USDZ ModelEntity(contentsOf:) failed: \(error)")
                                
                                // Create fallback for USDZ
                                let fallbackEntity = Entity()
                                fallbackEntity.name = objectId
                                let placeholderEntity = createUsdzPlaceholderEntity(for: objectId, fileSize: data.count)
                                fallbackEntity.addChild(placeholderEntity)
                                entity = fallbackEntity
                                print("Created USDZ fallback entity with enhanced placeholder")
                            }
                        }
                    }
                }
            } else {
                // For GLB files, use the previous fallback logic
                do {
                    entity = try await Entity(contentsOf: url)
                    print("Successfully loaded GLB entity using Entity(contentsOf:)")
                } catch {
                    print("Entity(contentsOf:) failed: \(error)")
                    
                    // Method 2: Try loading as ModelEntity
                    do {
                        let modelEntity = try await ModelEntity(contentsOf: url)
                        entity = modelEntity
                        print("Successfully loaded GLB as ModelEntity")
                    } catch {
                        print("ModelEntity(contentsOf:) failed: \(error)")
                        
                        // Method 2.5: Try with different file extension
                        do {
                            let tempURL = url.appendingPathExtension("usdz")
                            try FileManager.default.copyItem(at: url, to: tempURL)
                            let modelEntity = try await ModelEntity(contentsOf: tempURL)
                            try FileManager.default.removeItem(at: tempURL)
                            entity = modelEntity
                            print("Successfully loaded GLB as USDZ")
                        } catch {
                            print("USDZ conversion failed: \(error)")
                            
                            // Method 3: Try loading with explicit file type
                        do {
                            let data = try Data(contentsOf: url)
                            print("File data size: \(data.count) bytes")
                            
                            // Check if it's a valid GLB file (should start with "glTF")
                            if data.count >= 4 {
                                let header = String(data: data.prefix(4), encoding: .ascii) ?? ""
                                print("File header: \(header)")
                                
                                if header == "glTF" {
                                    print("File appears to be a valid GLB/GLTF file")
                                } else {
                                    print("File doesn't appear to be a valid GLB/GLTF file")
                                }
                            }
                            
                            // Try to create a more interesting fallback entity
                            let fallbackEntity = Entity()
                            fallbackEntity.name = objectId
                            
                            // Create a more detailed placeholder based on the object name
                            let placeholderEntity = createPlaceholderEntity(for: objectId, fileSize: data.count)
                            fallbackEntity.addChild(placeholderEntity)
                            
                            entity = fallbackEntity
                            print("Created fallback entity with enhanced placeholder")
                        } catch {
                            print("All loading methods failed: \(error)")
                            throw error
                        }
                        }
                    }
                }
            }
            
            guard let loadedEntity = entity else {
                throw NSError(domain: "GLBLoader", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to load entity"])
            }
            
            // Scale the entity to a reasonable size for visionOS
            loadedEntity.scale = [0.1, 0.1, 0.1]
            
            // Add physics to make it pickable and interactive
            loadedEntity.generateCollisionShapes(recursive: true)
            
            // Add physics body if it's a ModelEntity
            if let modelEntity = loadedEntity as? ModelEntity {
                modelEntity.physicsBody = PhysicsBodyComponent(massProperties: .default, material: .default, mode: .dynamic)
            }
            
            // Also add physics to any child entities
            for child in loadedEntity.children {
                if let modelChild = child as? ModelEntity {
                    modelChild.generateCollisionShapes(recursive: true)
                    modelChild.physicsBody = PhysicsBodyComponent(massProperties: .default, material: .default, mode: .dynamic)
                }
            }
            
            loadedEntities[objectId] = loadedEntity
            loadingStates[objectId] = false
            
            return loadedEntity
        } catch {
            print("Error loading GLB file: \(error)")
            print("URL path: \(url.path)")
            print("File exists: \(FileManager.default.fileExists(atPath: url.path))")
            loadingStates[objectId] = false
            return nil
        }
    }
    
    func unloadEntity(for objectId: String) {
        loadedEntities.removeValue(forKey: objectId)
        loadingStates.removeValue(forKey: objectId)
    }
    
    func isLoaded(_ objectId: String) -> Bool {
        return loadedEntities[objectId] != nil
    }
    
    func isLoading(_ objectId: String) -> Bool {
        return loadingStates[objectId] ?? false
    }
    
    private func createPlaceholderEntity(for objectId: String, fileSize: Int) -> Entity {
        let container = Entity()
        container.name = "\(objectId)_placeholder"
        
        // Create a more interesting placeholder based on the object
        if objectId.contains("nanobanana") {
            // Create a banana-like shape
            let banana = ModelEntity(mesh: .generateCylinder(height: 0.2, radius: 0.05))
            banana.model?.materials = [SimpleMaterial(color: .yellow, isMetallic: false)]
            banana.name = "banana_shape"
            
            // Add physics to make it pickable and interactive
            banana.generateCollisionShapes(recursive: true)
            banana.physicsBody = PhysicsBodyComponent(massProperties: .default, material: .default, mode: .dynamic)
            
            container.addChild(banana)
            
            // Add a small stem
            let stem = ModelEntity(mesh: .generateCylinder(height: 0.05, radius: 0.01))
            stem.model?.materials = [SimpleMaterial(color: .green, isMetallic: false)]
            stem.position = [0, 0.1, 0]
            stem.name = "banana_stem"
            
            // Add physics to stem
            stem.generateCollisionShapes(recursive: true)
            stem.physicsBody = PhysicsBodyComponent(massProperties: .default, material: .default, mode: .dynamic)
            
            container.addChild(stem)
        } else {
            // Create a generic 3D object placeholder
            let box = ModelEntity(mesh: .generateBox(size: 0.1))
            box.model?.materials = [SimpleMaterial(color: .blue, isMetallic: false)]
            box.name = "generic_shape"
            
            // Add physics to make it pickable and interactive
            box.generateCollisionShapes(recursive: true)
            box.physicsBody = PhysicsBodyComponent(massProperties: .default, material: .default, mode: .dynamic)
            
            container.addChild(box)
        }
        
        // Add a label showing the file size
        let labelEntity = Entity()
        labelEntity.name = "file_info"
        // Note: In a real implementation, you'd add a text entity here
        // For now, we'll just add a small indicator
        let indicator = ModelEntity(mesh: .generateSphere(radius: 0.01))
        indicator.model?.materials = [SimpleMaterial(color: .white, isMetallic: false)]
        indicator.position = [0, -0.08, 0]
        indicator.name = "file_size_indicator"
        
        // Add physics to indicator
        indicator.generateCollisionShapes(recursive: true)
        indicator.physicsBody = PhysicsBodyComponent(massProperties: .default, material: .default, mode: .dynamic)
        
        labelEntity.addChild(indicator)
        container.addChild(labelEntity)
        
        // Add physics to the entire container
        container.generateCollisionShapes(recursive: true)
        
        // Add physics body if container is a ModelEntity (it's not, but we can add physics to children)
        // The physics will be handled by the individual ModelEntity children
        
        return container
    }
    
    private func createUsdzPlaceholderEntity(for objectId: String, fileSize: Int) -> Entity {
        let container = Entity()
        container.name = "\(objectId)_usdz_placeholder"
        
        if objectId.contains("nanobanana") {
            // Create a more detailed banana preview for USDZ files
            let banana = ModelEntity(mesh: .generateCylinder(height: 0.4, radius: 0.1))
            banana.model?.materials = [SimpleMaterial(color: .yellow, isMetallic: false)]
            banana.name = "usdz_banana_shape"
            container.addChild(banana)
            
            let stem = ModelEntity(mesh: .generateCylinder(height: 0.1, radius: 0.02))
            stem.model?.materials = [SimpleMaterial(color: .green, isMetallic: false)]
            stem.position = [0, 0.2, 0]
            stem.name = "usdz_banana_stem"
            container.addChild(stem)
            
            // Add some texture details
            let spots = ModelEntity(mesh: .generateSphere(radius: 0.01))
            spots.model?.materials = [SimpleMaterial(color: .brown, isMetallic: false)]
            spots.position = [0.05, 0.1, 0]
            spots.name = "usdz_banana_spot"
            container.addChild(spots)
        } else {
            // Create a more detailed generic shape for USDZ files
            let box = ModelEntity(mesh: .generateBox(size: 0.2))
            box.model?.materials = [SimpleMaterial(color: .blue, isMetallic: false)]
            box.name = "usdz_generic_shape"
            container.addChild(box)
            
            // Add some details
            let detail = ModelEntity(mesh: .generateSphere(radius: 0.05))
            detail.model?.materials = [SimpleMaterial(color: .white, isMetallic: false)]
            detail.position = [0, 0.1, 0]
            detail.name = "usdz_detail"
            container.addChild(detail)
        }
        
        // Add a USDZ indicator
        let indicator = ModelEntity(mesh: .generateSphere(radius: 0.02))
        indicator.model?.materials = [SimpleMaterial(color: .green, isMetallic: false)]
        indicator.position = [0, -0.15, 0]
        indicator.name = "usdz_indicator"
        container.addChild(indicator)
        
        return container
    }
}
