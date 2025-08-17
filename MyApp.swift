import SwiftUI

@main
struct MyApp: App {
    
    @StateObject private var databaseManager = DatabaseManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView() 
                .environmentObject(databaseManager) 
        }
    }
}

