import SwiftUI

struct ContentView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @ObservedObject private var appearance = AppearanceManager.shared

    var body: some View {
        MainTabView(authViewModel: authViewModel)
            // Seçilen tema tüm uygulamayı sarar; "Sistem" modunda telefon teması takip edilir
            .preferredColorScheme(appearance.mode.colorScheme)
    }
}
