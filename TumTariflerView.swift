import SwiftUI

struct TumTariflerView: View {
    @EnvironmentObject var databaseManager: DatabaseManager
    @State private var allTarifler: [Tarif] = []
    
    var body: some View {
        NavigationView {
            List(allTarifler) { tarif in
                
                NavigationLink(destination: TarifDetayView(tarif: tarif)) {
                    HStack {
                        // Tarif görseli
                        if !tarif.fotografAdi.isEmpty {
                            Image(tarif.fotografAdi)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 80, height: 80)
                                .clipped()
                                .cornerRadius(8)
                        } else {
                            Image(systemName: "photo") // Varsayılan ikon
                                .resizable()
                                .scaledToFit()
                                .frame(width: 80, height: 80)
                                .foregroundColor(.gray)
                                .cornerRadius(8)
                        }
                        
                        VStack(alignment: .leading) {
                            Text(tarif.ad)
                                .font(.headline)
                            Text(tarif.kategori) 
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            Text(tarif.aciklama ?? "Açıklama yok.") 
                                .font(.caption)
                                .lineLimit(2) // 2 satırla sınırlayalım
                        }
                        Spacer()
                    }
                    .padding(.vertical, 5) 
                }
                .navigationTitle("Tüm Tarifler")
                .navigationBarTitleDisplayMode(.large)
                .onAppear {
                    self.allTarifler = databaseManager.veritabanindanTumTarifleriCek()
                }
            }
        }
    }
}


