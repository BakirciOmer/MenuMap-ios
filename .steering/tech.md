# Tech Stack

## Platform
- iOS (SwiftUI), targeting iPhone
- Swift, Xcode project (`MenuMap.xcodeproj`)
- Minimum deployment target: defined in `MenuMap.xcodeproj/project.pbxproj`

## Frameworks & Libraries

| Library | Version | Purpose |
|---|---|---|
| Firebase iOS SDK | 12.16.0 | Auth, Firestore |
| Google Maps iOS SDK | 10.15.0 | Map rendering (`GMSMapView`) |
| AuthenticationServices | system | Apple Sign-In |
| AVFoundation | system | QR code scanning |
| SafariServices | system | In-app menu browser (`SFSafariViewController`) |
| CoreLocation / MapKit | system | Reverse geocoding, coordinate types |

Dependencies are managed via **Swift Package Manager** (SPM). Lock file: `MenuMap.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.

## Firebase Services Used
- **Firebase Auth** — email/password + Apple Sign-In
- **Firestore** — `places`, `placeSubmissions`, `users`, `feedbacks` collections

## CI/CD
Codemagic (`codemagic.yaml`) builds and signs an IPA on push to `main` using an App Store distribution profile. Publishing is configured but `submit_to_app_store` is `false` (manual submission).

## Build & Run
Open `MenuMap.xcodeproj` in Xcode and run the `MenuMap` scheme on a device or simulator. There is no Makefile or CLI build script — all building is done through Xcode or the Codemagic pipeline.

> The Google Maps API key is set in `App/MenuMapApp.swift` via `GMSServices.provideAPIKey(...)`. Firebase is configured via `GoogleService-Info.plist`.
