import SwiftUI

/// Noor Nagar for iPhone and iPad. The town itself is the same page as on the web, carried inside the app,
/// so everything works without a connection. Only the real weather needs the internet.
@main
struct NoorNagarApp: App {
    var body: some Scene {
        WindowGroup {
            TownView()
                .ignoresSafeArea()
                .background(Color("LaunchSky").ignoresSafeArea())
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
        }
    }
}
