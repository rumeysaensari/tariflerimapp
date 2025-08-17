import SwiftUI

struct KaloriHesaplamaView: View {
    @EnvironmentObject var databaseManager: DatabaseManager
    
    @State private var miktarGirisleri: [Int: Double] = [:] 
    @State private var toplamKalori: Double = 0.0 // Hesaplanan toplam kalori
    @State private var arananKaloriOgesiMetni: String = "" // Arama çubuğu metni
    
    var filteredKaloriOgleleri: [KaloriOgesi] {
        if arananKaloriOgesiMetni.isEmpty {
            return databaseManager.tumKaloriOgleleri
        } else {
            return databaseManager.tumKaloriOgleleri.filter { oge in
                oge.ad.lowercased().contains(arananKaloriOgesiMetni.lowercased())
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                // Arama Çubuğu
                TextField("Kalori öğesi ara. (örn: Tavuk, Peynir, Pirinç)", text: $arananKaloriOgesiMetni)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding([.horizontal, .top])
                
                List {
                    // Temel Gıda Maddeleri Bölümü
                    Section(header: Text("Temel Gıda Maddeleri")) {
                        ForEach(filteredKaloriOgleleri) { oge in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(oge.ad)
                                        .font(.headline)
                                    Text("\(String(format: "%.1f", oge.kaloriPer100g)) kcal / 100\(oge.birim)")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                
                                // Miktar Girişi ve Stepper
                                HStack {
                                    TextField("", value: Binding(
                                        get: { self.miktarGirisleri[oge.id] ?? oge.varsayilanMiktar },
                                        set: { newValue in
                                            self.miktarGirisleri[oge.id] = max(0.0, newValue)
                                        }
                                    ), formatter: NumberFormatter())
                                    .frame(width: 60)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .keyboardType(.decimalPad)
                                    .fixedSize(horizontal: true, vertical: false)
                                    
                                    Text(oge.birim)
                                    
                                    Stepper("", value: Binding(
                                        get: { self.miktarGirisleri[oge.id] ?? oge.varsayilanMiktar },
                                        set: { newValue in
                                            self.miktarGirisleri[oge.id] = max(0.0, newValue)
                                        }
                                    ), in: 0...100000, step: 10)
                                    .labelsHidden()
                                }
                                
                                // Ekle Butonu
                                Button(action: {
                                    addOgunKalemi(oge: oge)
                                }) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.green)
                                        .font(.title2)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    
                    // Tariflerin Kalorileri Bölümü
                    Section(header: Text("Tariflerin Kalorileri")) {
                        ForEach(databaseManager.veritabanindanTumTarifleriCek()) { tarif in
                            if let toplamKalori = tarif.toplamKalori {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(tarif.ad)
                                            .font(.headline)
                                        Text("\(String(format: "%.1f", toplamKalori)) kcal / tarif")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Button(action: {
                                        addTarifAsOgunKalemi(tarif: tarif)
                                    }) {
                                        Image(systemName: "plus.circle.fill")
                                            .foregroundColor(.green)
                                            .font(.title2)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    
                    // Öğün Özeti Bölümü
                    Section(header: Text("Öğün Özeti")) {
                        if databaseManager.mevcutOgunKalemleri.isEmpty {
                            Text("Öğününüze henüz bir şey eklemediniz.")
                                .foregroundColor(.gray)
                                .padding()
                        } else {
                            ForEach(databaseManager.mevcutOgunKalemleri) { kalem in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(kalem.ad)
                                            .font(.headline)
                                        Text("\(String(format: "%.0f", kalem.miktar)) \(kalem.birim) - \(String(format: "%.1f", kalem.hesaplananKalori)) kcal")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Button(action: {
                                        deleteOgunKalemi(kalemId: kalem.id)
                                    }) {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundColor(.red)
                                            .font(.title2)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                                .padding(.vertical, 4)
                            }
                            .onDelete(perform: deleteOgunKalemleriFromSwipe) // Swipe ile silme
                        }
                    }
                }
                
                // Toplam Kalori ve Öğünü Temizle Butonu
                VStack {
                    Text("Toplam Kalori: \(String(format: "%.1f", toplamKalori)) kcal")
                        .font(.title2)
                        .fontWeight(.bold)
                        .padding()
                    
                    Button("Öğünü Temizle") {
                        databaseManager.deleteAllOgunKalemleri()
                        databaseManager.mevcutOgunKalemleri = databaseManager.getOgunKalemleri()
                        updateToplamKalori()
                    }
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
            }
            .navigationTitle("Kalori Hesaplama")
            .navigationBarTitleDisplayMode(.large)
            .onAppear(perform: setupView)
            .onChange(of: databaseManager.mevcutOgunKalemleri) { oldVal, newVal in // Öğün kalemleri değiştiğinde toplam kaloriyi güncelle
                updateToplamKalori()
            }
            .onChange(of: arananKaloriOgesiMetni) { oldVal, newVal in 
                print("Arama metni değişti: \(newVal)")
            }
        }
    }
    
    //Helper Functions
    
    // Görünüm ilk yüklendiğinde çalışacak setup fonksiyonu
    private func setupView() {
        databaseManager.tumKaloriOgleleri = databaseManager.getAllKaloriOgleleri()
        databaseManager.mevcutOgunKalemleri = databaseManager.getOgunKalemleri()
        updateToplamKalori()
    }
    
    // Kalori öğesini öğün kalemlerine ekler
    private func addOgunKalemi(oge: KaloriOgesi) {
        let miktar = miktarGirisleri[oge.id] ?? oge.varsayilanMiktar
        let safeMiktar = max(0.0, miktar) // Negatif miktar olmamasını sağla
        let hesaplananKalori = (oge.kaloriPer100g / 100.0) * safeMiktar
        
        let yeniKalem = OgunKalemi(
            id: 0, // ID otomatik artırılacak
            kaloriOgesiId: oge.id,
            ad: oge.ad,
            miktar: safeMiktar,
            hesaplananKalori: hesaplananKalori,
            birim: oge.birim
        )
        databaseManager.addOgunKalemi(ogunKalemi: yeniKalem)
        databaseManager.mevcutOgunKalemleri = databaseManager.getOgunKalemleri() // Listeyi güncelle
    }
    
    // Bir tarifi öğün kalemi olarak ekler
    private func addTarifAsOgunKalemi(tarif: Tarif) {
        guard let toplamKalori = tarif.toplamKalori else { return }
        
        let yeniKalem = OgunKalemi(
            id: 0, // ID otomatik artırılacak
            kaloriOgesiId: tarif.id, 
            ad: tarif.ad + " (Tarif)", 
            miktar: 1, 
            hesaplananKalori: toplamKalori,
            birim: "tarif"
        )
        databaseManager.addOgunKalemi(ogunKalemi: yeniKalem)
        databaseManager.mevcutOgunKalemleri = databaseManager.getOgunKalemleri() 
    }
    
    // Öğün kalemini ID'sine göre siler
    private func deleteOgunKalemi(kalemId: Int) {
        databaseManager.deleteOgunKalemi(id: kalemId)
        databaseManager.mevcutOgunKalemleri = databaseManager.getOgunKalemleri() 
    }
    
    // Swipe ile öğün kalemlerini siler
    private func deleteOgunKalemleriFromSwipe(at offsets: IndexSet) {
        offsets.forEach { index in
            let kalem = databaseManager.mevcutOgunKalemleri[index]
            databaseManager.deleteOgunKalemi(id: kalem.id)
        }
        databaseManager.mevcutOgunKalemleri = databaseManager.getOgunKalemleri() 
    }
    
    // Toplam kaloriyi günceller
    private func updateToplamKalori() {
        toplamKalori = databaseManager.mevcutOgunKalemleri.reduce(0.0) { $0 + $1.hesaplananKalori }
    }
}

// Preview Provider
struct KaloriHesaplamaView_Previews: PreviewProvider {
    static var previews: some View {
        let dbManager = DatabaseManager()
        _ = dbManager.addKaloriOgesi(kaloriOgesi: KaloriOgesi(id: 1, ad: "Tavuk Göğsü (Haşlanmış)", kaloriPer100g: 165.0, varsayilanMiktar: 200.0, birim: "gr"))
        _ = dbManager.addKaloriOgesi(kaloriOgesi: KaloriOgesi(id: 2, ad: "Haşlanmış Pirinç", kaloriPer100g: 130.0, varsayilanMiktar: 150.0, birim: "gr"))
        _ = dbManager.addTarif(tarif: Tarif(id: 990, ad: "Örnek Tarif 1", vegan: false, vejetaryen: false, kategori: "Ana Yemek", fotografAdi: "placeholder", hazirlamaSuresi: "30 dk", pismeSuresi: "60 dk", porsiyonSayisi: 4, aciklama: "Deneme tarifi.", yapilisAdimlari: "Adım 1", toplamKalori: 500.0, favori: false))
        
        return KaloriHesaplamaView()
            .environmentObject(dbManager)
    }
}

