//
//  ThreeDObjectManager.swift
//  DoodlePopVIsionOS
//
//  Created by Kellie Ho on 2025-10-18.
//

import Foundation
import FirebaseCore
import FirebaseStorage
import FirebaseFirestore
import RealityKit
import SwiftUI

@MainActor
@Observable
class ThreeDObjectManager {
    private var storage: Storage?
    private var storageRef: StorageReference?
    private var firestore: Firestore?
    
    var objects: [ThreeDObject] = []
    var isLoading = false
    var errorMessage: String?
    
    init() {
        // Initialize Firebase Storage after Firebase is configured
        Task {
            await initializeStorage()
        }
    }
    
    private func initializeStorage() async {
        print("ThreeDObjectManager: Waiting for Firebase to initialize...")
        
        // Wait for Firebase to be configured
        while FirebaseApp.app() == nil {
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
        }
        
        print("ThreeDObjectManager: Firebase initialized, setting up Firestore and Storage...")
        self.firestore = Firestore.firestore()
        self.storage = Storage.storage()
        self.storageRef = storage?.reference()
        print("ThreeDObjectManager: Firestore and Storage setup complete")
    }
    
    func loadObjects() async {
        // Wait for Firestore to be initialized
        while firestore == nil {
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
        }
        
        guard let firestore = firestore else {
            self.errorMessage = "Firestore not initialized"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            print("Attempting to load objects from Firestore drawings collection...")
            
            let snapshot = try await firestore.collection("drawings").getDocuments()
            print("Found \(snapshot.documents.count) documents in drawings collection")
            
            var loadedObjects: [ThreeDObject] = []
            
            for document in snapshot.documents {
                print("Processing document: \(document.documentID)")
                let data = document.data()
                
                // Check if this document has a UsdzFinal field
                if let usdzFinalValue = data["UsdzFinal"] {
                    if let usdzFinalURL = usdzFinalValue as? String, !usdzFinalURL.isEmpty && usdzFinalURL != "null" {
                        print("Found UsdzFinal URL: \(usdzFinalURL)")
                        
                        // Extract filename from URL for display
                        let fileName = URL(string: usdzFinalURL)?.lastPathComponent ?? document.documentID
                        let isUsdzFile = fileName.lowercased().hasSuffix(".usdz")
                        
                        let object = ThreeDObject(
                            id: document.documentID,
                            name: fileName,
                            size: 0, // We don't have size info from Firestore
                            contentType: isUsdzFile ? "model/vnd.usdz+zip" : "unknown",
                            lastModified: document.data()["updatedAt"] as? Timestamp ?? Timestamp(),
                            downloadURL: usdzFinalURL,
                            isUsdz: isUsdzFile
                        )
                        loadedObjects.append(object)
                        print("Added object: \(fileName)")
                    } else {
                        print("Document \(document.documentID) has null or empty UsdzFinal field: \(usdzFinalValue)")
                    }
                } else {
                    print("Document \(document.documentID) does not have UsdzFinal field")
                }
            }
            
            self.objects = loadedObjects.sorted { $0.lastModified.dateValue() > $1.lastModified.dateValue() }
            print("Successfully loaded \(self.objects.count) objects with UsdzFinal URLs")
        } catch {
            self.errorMessage = "Failed to load 3D objects from Firestore: \(error.localizedDescription)"
            print("Error loading 3D objects from Firestore: \(error)")
            print("Error details: \(error)")
        }
        
        isLoading = false
    }
    
    func downloadObject(_ object: ThreeDObject) async -> URL? {
        do {
            let localURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(object.id).usdz")
            
            print("Downloading \(object.name) from URL: \(object.downloadURL)")
            print("Saving to: \(localURL.path)")
            
            // Download the file from the URL
            guard let url = URL(string: object.downloadURL) else {
                self.errorMessage = "Invalid URL: \(object.downloadURL)"
                return nil
            }
            
            let (data, response) = try await URLSession.shared.data(from: url)
            
            // Verify we got a valid response
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                self.errorMessage = "Failed to download file: HTTP \(response)"
                return nil
            }
            
            // Save the data to local file
            try data.write(to: localURL)
            
            // Verify the file was downloaded
            let fileExists = FileManager.default.fileExists(atPath: localURL.path)
            print("File downloaded successfully: \(fileExists)")
            
            if fileExists {
                let fileSize = try FileManager.default.attributesOfItem(atPath: localURL.path)[.size] as? Int64 ?? 0
                print("Downloaded file size: \(fileSize) bytes")
            }
            
            return localURL
        } catch {
            self.errorMessage = "Failed to download \(object.name): \(error.localizedDescription)"
            print("Error downloading object: \(error)")
            print("Error details: \(error)")
            return nil
        }
    }
    
    func deleteObject(_ object: ThreeDObject) async {
        guard let firestore = firestore else {
            self.errorMessage = "Firestore not initialized"
            return
        }
        
        do {
            // Delete the document from Firestore
            try await firestore.collection("drawings").document(object.id).delete()
            objects.removeAll { $0.id == object.id }
            print("Successfully deleted document: \(object.id)")
        } catch {
            self.errorMessage = "Failed to delete \(object.name): \(error.localizedDescription)"
            print("Error deleting object: \(error)")
        }
    }
}

struct ThreeDObject: Identifiable, Hashable {
    let id: String
    let name: String
    let size: Int64
    let contentType: String
    let lastModified: Timestamp
    let downloadURL: String
    let isUsdz: Bool
    
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useKB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: lastModified.dateValue())
    }
    
    var fileTypeDisplay: String {
        return isUsdz ? "USDZ" : "GLB"
    }
}
