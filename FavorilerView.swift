import SwiftUI

struct FavorilerView: View {
    @EnvironmentObject var databaseManager: DatabaseManager
    @State private var favoriTarifler: [Tarif] = []
    
    var body: some View {
        NavigationView {
            List {
                if favoriTarifler.isEmpty {
                    Text("Favori tarifleriniz bulunmamaktadır. Beğendiğiniz tarifleri kalp simgesine dokunarak favorilerinize ekleyebilirsiniz.")
                        .foregroundColor(.gray)
                        .padding()
                } else {
                    ForEach(favoriTarifler) { tarif in
                        NavigationLink(destination: TarifDetayView(tarif: tarif)) {
                            HStack {
                                Image(tarif.fotografAdi)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 80, height: 80)
                                    .cornerRadius(10)
                                    .clipped()
                                
                                VStack(alignment: .leading) {
                                    Text(tarif.ad)
                                        .font(.headline)
                                    Text(tarif.kategori)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Image(systemName: tarif.favori ? "heart.fill" : "heart")
                                    .foregroundColor(tarif.favori ? .red : .gray)
                                    .onTapGesture {
                                        databaseManager.updateTarifFavoriStatus(tarifId: tarif.id, isFavori: !tarif.favori)
                                        loadFavoriteRecipes() 
                                    }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete(perform: deleteTarif)
                }
            }
            .navigationTitle("Favori Tarifler")
            .navigationBarTitleDisplayMode(.large)
            .onAppear(perform: loadFavoriteRecipes)
            .refreshable { 
                loadFavoriteRecipes()
            }
        }
    }
    
    private func loadFavoriteRecipes() {
        favoriTarifler = databaseManager.veritabanindanFavoriTarifleriCek()
    }
    
    private func deleteTarif(at offsets: IndexSet) {
        offsets.forEach { index in
            let tarif = favoriTarifler[index]
            databaseManager.updateTarifFavoriStatus(tarifId: tarif.id, isFavori: false) 
        }
        loadFavoriteRecipes() 
    }
}

// Preview Provider
struct FavorilerView_Previews: PreviewProvider {
    static var previews: some View {
        let dbManager = DatabaseManager()
        // Preview için örnek favori tarifler ekle
        _ = dbManager.addTarif(tarif: Tarif(id: 100, ad: "Örnek Favori Tarif 1", vegan: false, vejetaryen: true, kategori: "Ana Yemek", fotografAdi: "placeholder", hazirlamaSuresi: "30 dk", pismeSuresi: "60 dk", porsiyonSayisi: 4, aciklama: "Deneme tarifi.", yapilisAdimlari: "Adım 1", toplamKalori: 500.0, favori: true))
        _ = dbManager.addTarif(tarif: Tarif(id: 101, ad: "Örnek Favori Tarif 2", vegan: true, vejetaryen: true, kategori: "Çorba", fotografAdi: "placeholder", hazirlamaSuresi: "20 dk", pismeSuresi: "25 dk", porsiyonSayisi: 2, aciklama: "Başka deneme.", yapilisAdimlari: "Adım 2", toplamKalori: 300.0, favori: true))
        
        return FavorilerView()
            .environmentObject(dbManager)
    }
}

