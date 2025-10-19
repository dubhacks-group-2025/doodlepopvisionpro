<!-- @format -->

# DoodlePop VisionOS

A native visionOS application for managing and viewing 3D objects with Firebase
integration. The app provides an interactive 3D model viewer that retrieves
objects from Firestore and displays them with physics-enabled interaction
capabilities.

## Overview

DoodlePop VisionOS is designed to showcase 3D object management in an immersive
spatial computing environment. Users can browse, preview, and interact with 3D
models stored in Firebase, with support for both USDZ and GLB file formats.

## Technical Stack

### Core Technologies

- **SwiftUI** - Modern declarative UI framework
- **RealityKit** - 3D rendering and physics engine
- **visionOS** - Apple's spatial computing platform
- **Swift** - Primary programming language

### Backend & Data Management

- **Firebase Firestore** - NoSQL database for 3D object metadata
- **Firebase Storage** - Cloud storage for 3D model files
- **Firebase Core** - Authentication and configuration

### 3D Graphics & Interaction

- **RealityKit** - 3D scene rendering and physics simulation
- **ModelEntity** - 3D model representation and manipulation
- **PhysicsBodyComponent** - Physics simulation for interactive objects
- **DragGesture** - Touch-based rotation controls

### File Format Support

- **USDZ** - Apple's preferred 3D format (primary)
- **GLB** - Khronos Group 3D format (fallback)
- **Automatic Format Detection** - Header-based file type identification

## Architecture

### Core Components

#### AppModel

Central state management using `@Observable` for reactive UI updates.

```swift
@MainActor
@Observable
class AppModel {
    let threeDObjectManager = ThreeDObjectManager()
    let threeDObjectLoader = ThreeDObjectLoader()
}
```

#### ThreeDObjectManager

Handles Firebase Firestore integration and object metadata management.

- **Firestore Integration**: Queries `drawings` collection for objects with
  `UsdzFinal` field
- **URL-based Downloads**: Downloads 3D files directly from Firebase Storage
  URLs
- **Error Handling**: Comprehensive error management with user feedback

#### ThreeDObjectLoader

Manages 3D model loading and rendering with RealityKit.

- **Format Detection**: Analyzes file headers to determine actual format
- **Multiple Loading Methods**: Fallback strategies for different file types
- **Placeholder System**: Enhanced visual placeholders for unsupported formats
- **Physics Integration**: Automatic collision shapes and physics bodies

#### ModelViewer

Main UI component providing the 3D viewing experience.

- **Split-panel Interface**: Object list and 3D viewer
- **Preview Modal**: Non-destructive object preview system
- **Interactive Controls**: Drag-to-rotate gesture handling
- **Loading States**: Progress indicators and error messaging

## Data Flow

1. **Initialization**: Firebase configuration and Firestore connection
2. **Object Discovery**: Query Firestore `drawings` collection for documents
   with `UsdzFinal` field
3. **Metadata Processing**: Extract object information and validate URLs
4. **File Download**: Download 3D files from Firebase Storage URLs
5. **Format Detection**: Analyze file headers to determine actual format
6. **Model Loading**: Load 3D models using appropriate RealityKit methods
7. **Rendering**: Display models with physics and interaction capabilities

## Firebase Integration

### Firestore Structure

```
drawings/
├── document_id_1/
│   ├── UsdzFinal: "https://storage.googleapis.com/..."
│   └── updatedAt: Timestamp
└── document_id_2/
    ├── UsdzFinal: "https://storage.googleapis.com/..."
    └── updatedAt: Timestamp
```

### Storage Configuration

- **Bucket**: `dubhacks2025-26629.firebasestorage.app`
- **Path**: `3d_models/` directory
- **Access**: Public read access for 3D model files

## File Format Handling

### USDZ Support

- **Primary Format**: Apple's native 3D format
- **Loading Methods**: `Entity.load(contentsOf:)`, `Entity(contentsOf:)`,
  `ModelEntity(contentsOf:)`
- **Validation**: PK header detection for ZIP-based USDZ files

### GLB Support

- **Fallback Format**: Khronos Group standard
- **Format Detection**: glTF header identification
- **Placeholder System**: Enhanced visual representations for unsupported files

### Format Detection Algorithm

```swift
if header == "glTF" {
    actualFileType = "GLB"
} else if header.hasPrefix("PK") {
    actualFileType = "USDZ"
} else {
    actualFileType = "Unknown"
}
```

## Physics and Interaction

### Physics Implementation

- **Collision Shapes**: Automatic generation for all 3D objects
- **Physics Bodies**: Dynamic physics simulation
- **Material Properties**: Realistic physics materials

### Gesture Controls

- **Rotation**: Drag gesture for 3D object rotation
- **Physics Interaction**: Objects respond to physics simulation
- **Visual Feedback**: Smooth animation and interaction

## Error Handling

### Network Errors

- **Connection Issues**: Retry mechanisms for failed downloads
- **Invalid URLs**: Validation and error reporting
- **Timeout Handling**: Graceful degradation for slow connections

### File Format Errors

- **Unsupported Formats**: Fallback to placeholder system
- **Corrupted Files**: Error detection and user notification
- **Loading Failures**: Multiple loading method attempts

### User Experience

- **Loading States**: Progress indicators during operations
- **Error Messages**: Clear, actionable error descriptions
- **Fallback UI**: Graceful degradation for failed operations

## Development Setup

### Prerequisites

- Xcode 15.0 or later
- visionOS SDK
- Firebase project with Firestore and Storage enabled

### Configuration

1. **Firebase Setup**: Configure `GoogleService-Info.plist` with your project
   credentials
2. **Bundle ID**: Ensure bundle identifier matches Firebase configuration
3. **Storage Rules**: Configure Firebase Storage for public read access
4. **Firestore Rules**: Set up appropriate read/write permissions

### Build Configuration

- **Environment Variable**: `FIREBASE_SOURCE_FIRESTORE=1` for visionOS
  compatibility
- **Target Platform**: visionOS Simulator or Apple Vision Pro
- **Deployment Target**: visionOS 1.0+

## Performance Considerations

### Memory Management

- **Lazy Loading**: Objects loaded on-demand
- **Cache Management**: Temporary file cleanup
- **Entity Pooling**: Reuse of 3D entities where possible

### Rendering Optimization

- **Level of Detail**: Appropriate model complexity for performance
- **Physics Optimization**: Efficient collision detection
- **Gesture Responsiveness**: Smooth 60fps interaction

## Future Enhancements

### Planned Features

- **Object Search**: Filtering and search capabilities
- **Batch Operations**: Multiple object management
- **Custom Materials**: Advanced material system
- **Animation Support**: Keyframe animation playback

### Technical Improvements

- **Caching System**: Persistent local storage for frequently accessed models
- **Progressive Loading**: Streaming 3D model loading
- **Advanced Physics**: More sophisticated physics interactions
- **Performance Monitoring**: Real-time performance metrics

## License

This project is part of the DubHacks 2025 hackathon and is available under the
MIT License.

## Contributing

This is a hackathon project. For questions or contributions, please contact the
development team.

## Support

For technical support or questions about the implementation, please refer to the
Firebase documentation and Apple's visionOS development guides.
