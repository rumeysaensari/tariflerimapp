import SwiftUI

struct MalzemeAramaView: View {
    @EnvironmentObject var databaseManager: DatabaseManager 
    @State private var arananMalzemeMetni: String = ""
    @State private var veganSecili: Bool = false
    @State private var vejetaryenSecili: Bool = false
    
    var body: some View {
        NavigationView {
            VStack { 
                TextField("Malzeme giriniz. (örn: Pirinç, Biber)", text: $arananMalzemeMetni)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                
                Toggle(isOn: $veganSecili) {
                    Text("Vegan Tarifler")
                }
                .padding(.horizontal)
                
                Toggle(isOn: $vejetaryenSecili) {
                    Text("Vejetaryen Tarifler")
                }
                .padding(.horizontal)
                
                Button("Tarifleri Ara") {
                    databaseManager.araTarifleri(arananMalzemeler: arananMalzemeMetni, veganMi: veganSecili, vejetaryenMi: vejetaryenSecili)
                }
                .padding()
                .background(Color.pink)
                .foregroundColor(.white)
                .cornerRadius(10)
                
                List(databaseManager.bulunanTarifler) { tarif in
                    NavigationLink(destination: TarifDetayView(tarif: tarif)) {
                        HStack {
                            if !tarif.fotografAdi.isEmpty {
                                Image(tarif.fotografAdi)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 80, height: 80)
                                    .clipped()
                                    .cornerRadius(8)
                            } else {
                                Image(systemName: "photo")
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
                                    .lineLimit(2)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 5)
                    }
                }
            }
            .navigationTitle("Tarif Arama") 
            .navigationBarTitleDisplayMode(.large) 
        }
    }
}

struct MalzemeAramaView_Previews: PreviewProvider {
    static var previews: some View {
        MalzemeAramaView()
            .environmentObject(DatabaseManager()) 
    }
}

