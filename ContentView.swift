import SwiftUI


struct ContentView: View {
    
    @EnvironmentObject var databaseManager: DatabaseManager
    @State private var selectedTab: Tab = .search // Başlangıç sekmesi .search 
    
    enum Tab: String, CaseIterable, Identifiable {
        case search = "Malzeme ile Ara"
        case allRecipes = "Tüm Tarifler"
        case calorieCalculator = "Kalori Hesapla"
        case favorites = "Favoriler" // Favoriler sekmesi aktif 
        
        var id: String { self.rawValue }
        
        var iconName: String {
            switch self {
            case .search: return "magnifyingglass"
            case .allRecipes: return "book.closed.fill"
            case .calorieCalculator: return "flame.fill"
            case .favorites: return "heart.fill" // Favoriler ikonu aktif
            }
        }
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // 1. Malzeme ile Yemek Arama Sayfası
            MalzemeAramaView()
                .tabItem {
                    Label(Tab.search.rawValue, systemImage: Tab.search.iconName)
                }
                .tag(Tab.search)
                .environmentObject(databaseManager) 
            
            // 2. Tüm Yemek Tarifleri Sayfası
            TumTariflerView()
                .tabItem {
                    Label(Tab.allRecipes.rawValue, systemImage: Tab.allRecipes.iconName)
                }
                .tag(Tab.allRecipes)
                .environmentObject(databaseManager) 
            
            // 3. Kalori Hesaplama Sayfası
            KaloriHesaplamaView()
                .tabItem {
                    Label(Tab.calorieCalculator.rawValue, systemImage: Tab.calorieCalculator.iconName)
                }
                .tag(Tab.calorieCalculator)
                .environmentObject(databaseManager) 
            // 4. Favoriler Sayfası 
            FavorilerView()
                .tabItem {
                    Label(Tab.favorites.rawValue, systemImage: Tab.favorites.iconName)
                }
                .tag(Tab.favorites)
                .environmentObject(databaseManager) 
            
            //ekran sorunu için
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .ignoresSafeArea(.all, edges: .all)
        }
    }
    
    // önizlemeyi sağlamak için
    struct ContentView_Previews: PreviewProvider {
        static var previews: some View {
            ContentView()
                .environmentObject(DatabaseManager())
        }
    }
}

