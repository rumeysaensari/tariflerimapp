import SwiftUI

struct TarifDetayView: View {
    let tarif: Tarif 
    @State private var isFavori: Bool

    @EnvironmentObject var databaseManager: DatabaseManager
    
    init(tarif: Tarif) {
        self.tarif = tarif
        _isFavori = State(initialValue: tarif.favori) 
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                // Tarif Görseli
                if !tarif.fotografAdi.isEmpty {
                    Image(tarif.fotografAdi)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity, maxHeight: 300)
                        .clipped()
                        .cornerRadius(10)
                        .padding(.horizontal)
                } else {
                    Image(systemName: "photo.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 300)
                        .foregroundColor(.gray)
                        .padding(.horizontal)
                }
                
                // Tarif Adı ve Favori Butonu
                HStack {
                    Text(tarif.ad)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Spacer()
                    // Favori butonu
                    Button {
                        // Favori durumunu tersine çevir
                        isFavori.toggle()
                        // Veritabanında güncelle
                        databaseManager.updateTarifFavoriStatus(tarifId: tarif.id, isFavori: isFavori)
                        print("Tarif '\(tarif.ad)' favori durumu: \(isFavori)")
                    } label: {
                        Image(systemName: isFavori ? "heart.fill" : "heart")
                            .font(.title)
                            .foregroundColor(isFavori ? .red : .gray)
                    }
                }
                .padding(.horizontal)
                
                // Kısa Açıklama (eğer varsa)
                if let aciklama = tarif.aciklama, !aciklama.isEmpty {
                    Text(aciklama)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }
                
                // Bilgi Satırları (Hazırlık, Pişirme Süresi, Porsiyon, Kalori)
                HStack {
                    if let hazirlamaSuresi = tarif.hazirlamaSuresi {
                        BilgiKutusu(baslik: "Hazırlık", deger: hazirlamaSuresi, ikon: "hourglass")
                    }
                    Spacer()
                    if let pismeSuresi = tarif.pismeSuresi {
                        BilgiKutusu(baslik: "Pişirme", deger: pismeSuresi, ikon: "timer")
                    }
                    Spacer()
                    if let porsiyonSayisi = tarif.porsiyonSayisi {
                        BilgiKutusu(baslik: "Porsiyon", deger: "\(porsiyonSayisi)", ikon: "person.2.fill")
                    }
                    Spacer()
                    if let toplamKalori = tarif.toplamKalori {
                        BilgiKutusu(baslik: "Kalori", deger: "\(Int(toplamKalori)) kcal", ikon: "flame.fill")
                    }
                }
                .padding(.horizontal)
                
                // Yapılış Adımları
                VStack(alignment: .leading, spacing: 10) {
                    Text("Yapılış Adımları")
                        .font(.title2)
                        .fontWeight(.bold)
                        .padding(.bottom, 5)
                    
                    Text(tarif.yapilisAdimlari)
                        .font(.body)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// Yardımcı View: Bilgi Kutusu
struct BilgiKutusu: View {
    let baslik: String
    let deger: String
    let ikon: String
    
    var body: some View {
        VStack {
            Image(systemName: ikon)
                .font(.title2)
                .foregroundColor(.pink)
            Text(baslik)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(deger)
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .frame(width: 80, height: 80)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(10)
    }
}

struct TarifDetayView_Previews: PreviewProvider {
    static var previews: some View {
        let exampleTarif = Tarif(
            id: 1,
            ad: "Yeşil Mercimek Çorbası",
            vegan: true,
            vejetaryen: true,
            kategori: "Vegan Yemekler",
            fotografAdi: "mercimek_corbasi",
            hazirlamaSuresi: "15 dk",
            pismeSuresi: "30 dk",
            porsiyonSayisi: 4,
            aciklama: "Besleyici ve doyurucu bir vegan çorba. Hem sağlıklı hem de lezzetli!",
            yapilisAdimlari: "1. Mercimeği yıkayıp süzün. 2. Soğanı ve sarımsağı doğrayın. 3. Tencerede zeytinyağını ısıtın, soğan ve sarımsağı pembeleşinceye kadar kavurun. 4. Salçayı ekleyip kokusu çıkana kadar kavurun. 5. Mercimeği, domates püresini ve sebze suyunu ekleyin. 6. Kaynamaya başlayınca kısık ateşte mercimekler yumuşayana kadar pişirin. 7. Tuz, karabiber ve nane ekleyip karıştırın. Sıcak servis yapın.",
            toplamKalori: 250.0,
            favori: false 
        )
        NavigationView {
            TarifDetayView(tarif: exampleTarif)
                .environmentObject(DatabaseManager()) 
        }
    }
}

