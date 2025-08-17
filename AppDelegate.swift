import SwiftUI
import UIKit
import SQLite3

class AppDelegate: NSObject, UIApplicationDelegate {
    var db: OpaquePointer?
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        let fileURL = try! FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("tarifler.sqlite")
        
        if sqlite3_open(fileURL.path, &db) != SQLITE_OK {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("Error opening database: \(errmsg)")
            db = nil 
        } else {
            print("Successfully opened the database.")
            
        }
        
        return true
    }
    
}
