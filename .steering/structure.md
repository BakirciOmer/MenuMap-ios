# Project Structure

```
MenuMap/
├── App/
│   ├── MenuMapApp.swift        # @main entry point; initialises Firebase and Google Maps
│   └── AppearanceManager.swift # Singleton theme manager (system/light/dark) + ThemeModePicker view
│
├── Models/
│   └── Place.swift             # Codable struct: id, name, lat/lon, menuUrl, status, city, category, createdBy
│
├── ViewModels/
│   ├── AuthViewModel.swift     # ObservableObject: sign-in, sign-up, Apple Sign-In, email verification, profile fetch
│   ├── MapViewModel.swift      # ObservableObject: Firestore listener for places, location, city selection, submit/edit/delete
│   └── AdminViewModel.swift    # ObservableObject: pending submissions, approve (transaction), reject
│
├── Views/
│   ├── ContentView.swift       # Root view; owns AuthViewModel, applies color scheme
│   ├── MainTabView.swift       # TabView: Map | Admin (admin-only) | Profile
│   ├── MapView.swift           # Main map screen with GoogleMapView wrapper, search, add/edit modes, place card
│   ├── AdminView.swift         # Submission review list with approve/reject actions
│   ├── AuthView.swift          # Login / register form + Apple Sign-In button
│   ├── ProfileView.swift       # User profile, stats, theme picker, feedback, account deletion
│   ├── QRScannerView.swift     # UIViewControllerRepresentable wrapping AVFoundation QR scanner
│   ├── SafariView.swift        # UIViewControllerRepresentable wrapping SFSafariViewController
│   └── GoogleMapViewWrapper.swift  # (stub, currently empty)
│
├── MenuMap/
│   ├── Assets.xcassets/        # App icon, accent colour
│   ├── Info.plist
│   └── MenuMap.entitlements
│
├── GoogleService-Info.plist    # Firebase config (do not commit secrets)
└── codemagic.yaml              # CI/CD pipeline definition
```

## Architecture Conventions

- **MVVM**: Views hold `@StateObject` or `@ObservedObject` references to ViewModels. No business logic in Views beyond UI state.
- **ViewModel ownership**: `AuthViewModel` is created once at the root (`ContentView`) and passed down via `@ObservedObject`. `MapViewModel` and `AdminViewModel` are created with `@StateObject` inside their owning view.
- **Firestore access**: Always done inside ViewModels, never directly from Views. Use `[weak self]` in all closures. Dispatch UI updates to the main queue via `DispatchQueue.main.async`.
- **UIKit bridges**: Use `UIViewRepresentable` / `UIViewControllerRepresentable` for Google Maps, QR scanner, and Safari. Coordinators handle delegate callbacks and update SwiftUI bindings.
- **Singleton**: `AppearanceManager.shared` is the only singleton; access it via `@ObservedObject` in views.
- **MARK comments**: Group code with `// MARK: -` sections. Turkish descriptions are fine (matching existing code).
- **Error handling**: Surface errors through `@Published var errorMessage: String?` on the ViewModel. Show them inline in the View or via `.alert`.
- **Firestore transactions**: Use `db.runTransaction` for atomic multi-document writes (e.g., approving a submission).
- **UserDefaults keys**: Prefix with `@menu_map_` (e.g., `@menu_map_last_city`, `@menu_map_theme_mode`).
