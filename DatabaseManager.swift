import Foundation
import SQLite3
import SwiftUI

// Struct Definitions
// Bu struct'lar, veritabanı tablolarımızdaki verileri temsil edecek.

struct Tarif: Identifiable, Hashable {
    let id: Int
    let ad: String
    let vegan: Bool
    let vejetaryen: Bool
    let kategori: String
    let fotografAdi: String
    let hazirlamaSuresi: String?
    let pismeSuresi: String?
    let porsiyonSayisi: Int?
    let aciklama: String?
    let yapilisAdimlari: String
    let toplamKalori: Double?
    var favori: Bool
    
    
    init(id: Int, ad: String, vegan: Bool, vejetaryen: Bool, kategori: String, fotografAdi: String, hazirlamaSuresi: String?, pismeSuresi: String?, porsiyonSayisi: Int?, aciklama: String?, yapilisAdimlari: String, toplamKalori: Double?, favori: Bool) {
        self.id = id
        self.ad = ad
        self.vegan = vegan
        self.vejetaryen = vejetaryen
        self.kategori = kategori
        self.fotografAdi = fotografAdi
        self.hazirlamaSuresi = hazirlamaSuresi
        self.pismeSuresi = pismeSuresi
        self.porsiyonSayisi = porsiyonSayisi
        self.aciklama = aciklama
        self.yapilisAdimlari = yapilisAdimlari
        self.toplamKalori = toplamKalori
        self.favori = favori
    }
}

struct Malzeme: Identifiable {
    let id: Int
    let ad: String // Örneğin: "Tavuk", "Domates", "Soğan"
}

struct TarifMalzeme: Identifiable {
    let id: Int // Bu tablonun kendi ID'si
    let tarifId: Int // Hangi tarife ait
    let malzemeId: Int // Hangi malzemeye ait
    let miktar: String? // Örneğin: "2 adet", "Yarım kg", "1 su bardağı" 
}

struct KaloriOgesi: Identifiable, Hashable {
    let id: Int
    var ad: String         // Örneğin: "Tavuk Göğsü", "Haşlanmış Pirinç", "Zeytin"
    var kaloriPer100g: Double // 100 gram başına kalori miktarı (örn: 165.0 kcal)
    var varsayilanMiktar: Double // Örn: 100.0, 200.0 
    var birim: String      // Örn: "gr", "adet", "ml"
}

struct OgunKalemi: Identifiable, Hashable {
    let id: Int // Bu kalemin kendi ID'si
    let kaloriOgesiId: Int // Hangi KaloriOgesi'ne ait olduğu
    var ad: String         // Kalori öğesinin adı 
    var miktar: Double     // Kullanıcının girdiği miktar (örn: 250.0 gr)
    var hesaplananKalori: Double // Bu miktar için hesaplanan toplam kalori
    var birim: String      // Kalori öğesinin birimi
}

class DatabaseManager: ObservableObject {
    @Published var db: OpaquePointer? = nil
    @Published var bulunanTarifler: [Tarif] = [] // Malzeme araması sonuçları için
    
    @Published var tumKaloriOgleleri: [KaloriOgesi] = [] // Tüm temel kalori öğeleri için
    @Published var mevcutOgunKalemleri: [OgunKalemi] = [] // Kullanıcının o anda eklediği öğünün bilgileri
    let dbName = "TariflerDB.sqlite" // Veritabanı dosya adı
    
    init() {
        openDatabase() // Veritabanını aç veya oluştur
        createTariflerTable()
        createMalzemelerTable()
        createTarifMalzemeleriTable()
        alterTableForFavoriColumn() // Favori sütununu ekle (sadece bir kere)
        
        createKaloriOgleleriTable() // Kalori öğeleri tablosunu oluştur
        createOgunKalemleriTable()   // Öğün kalemleri tablosunu oluştur
        
        addInitialKaloriOgleleri() 
        addInitialRecipesAndIngredients() 
    }
    
    // Veritabanı bağlantısını açar veya yeni bir veritabanı dosyası oluşturur
    func openDatabase() {
        let fileManager = FileManager.default
        let documentsDirectory = try! fileManager.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let dbPath = documentsDirectory.appendingPathComponent(dbName).path
        
        print("Database path: \(dbPath)")
        
        
        if db != nil {
            sqlite3_close(db)
            db = nil
        }
        
        if sqlite3_open(dbPath, &db) == SQLITE_OK {
            print("Successfully opened connection to database at \(dbPath)")
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("Unable to open database. Error: \(errorMessage)")
            sqlite3_close(db) // Hata durumunda db'yi kapat
            db = nil // Hata durumunda db'yi nil yap
        }
    }
    
    //Table Creation Methods
    
    func createTariflerTable() {
        let createTableString = """
        CREATE TABLE IF NOT EXISTS Tarifler(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad TEXT NOT NULL UNIQUE,
            vegan INTEGER DEFAULT 0,
            vejetaryen INTEGER DEFAULT 0,
            kategori TEXT NOT NULL,
            fotografAdi TEXT NOT NULL,
            hazirlamaSuresi TEXT,
            pismeSuresi TEXT,
            porsiyonSayisi INTEGER,
            aciklama TEXT,
            yapilisAdimlari TEXT NOT NULL,
            toplamKalori REAL,
            favori INTEGER DEFAULT 0
        );
        """
        var createTableStatement: OpaquePointer?
        if sqlite3_prepare_v2(db, createTableString, -1, &createTableStatement, nil) == SQLITE_OK {
            if sqlite3_step(createTableStatement) == SQLITE_DONE {
                print("Tarifler table created/exists.")
            } else {
                let error = String(cString: sqlite3_errmsg(db)!)
                print("Tarifler table could not be created. Error: \(error)")
            }
        } else {
            let error = String(cString: sqlite3_errmsg(db)!)
            print("CREATE TABLE statement for Tarifler could not be prepared. Error: \(error)")
        }
        sqlite3_finalize(createTableStatement)
    }
    
    func createMalzemelerTable() {
        let createTableString = """
        CREATE TABLE IF NOT EXISTS Malzemeler (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad TEXT NOT NULL UNIQUE
        );
        """
        if sqlite3_exec(db, createTableString, nil, nil, nil) != SQLITE_OK {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("Malzemeler tablosu oluşturulurken hata: \(errmsg)")
        } else {
            print("Malzemeler tablosu oluşturuldu/mevcut.")
        }
    }
    
    func createTarifMalzemeleriTable() {
        let createTableString = """
        CREATE TABLE IF NOT EXISTS TarifMalzemeleri (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tarifId INTEGER NOT NULL,
            malzemeId INTEGER NOT NULL,
            miktar TEXT,
            FOREIGN KEY (tarifId) REFERENCES Tarifler(id) ON DELETE CASCADE,
            FOREIGN KEY (malzemeId) REFERENCES Malzemeler(id) ON DELETE CASCADE,
            UNIQUE (tarifId, malzemeId)
        );
        """
        if sqlite3_exec(db, createTableString, nil, nil, nil) != SQLITE_OK {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("TarifMalzemeleri tablosu oluşturulurken hata: \(errmsg)")
        } else {
            print("TarifMalzemeleri tablosu oluşturuldu/mevcut.")
        }
    }
    
    // Favori sütununu Tarifler tablosuna ekler, zaten varsa hata vermez
    func alterTableForFavoriColumn() {
        guard let db = db else { return }
        
        let alterTableQuery = """
    ALTER TABLE Tarifler
    ADD COLUMN favori INTEGER DEFAULT 0;
    """
        if sqlite3_exec(db, alterTableQuery, nil, nil, nil) != SQLITE_OK {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            if errmsg.contains("duplicate column name") {
                print("'favori' sütunu zaten mevcut. Sorun yok.")
            } else {
                print("Tarifler tablosuna 'favori' sütununu eklerken hata: \(errmsg)")
            }
        } else {
            print("Tarifler tablosuna 'favori' sütunu eklendi (eğer yoksa).")
        }
    }
    
    func createKaloriOgleleriTable() {
        let createTableString = """
        CREATE TABLE IF NOT EXISTS KaloriOgleleri (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad TEXT NOT NULL UNIQUE,
            kaloriPer100g REAL NOT NULL,
            varsayilanMiktar REAL NOT NULL,
            birim TEXT NOT NULL
        );
        """
        if sqlite3_exec(db, createTableString, nil, nil, nil) != SQLITE_OK {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("KaloriOgleleri tablosu oluşturulurken hata: \(errmsg)")
        } else {
            print("KaloriOgleleri tablosu oluşturuldu/mevcut.")
        }
    }
    
    func createOgunKalemleriTable() {
        let createTableString = """
        CREATE TABLE IF NOT EXISTS OgunKalemleri (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kaloriOgesiId INTEGER NOT NULL,
            ad TEXT NOT NULL,
            miktar REAL NOT NULL,
            hesaplananKalori REAL NOT NULL,
            birim TEXT NOT NULL,
            FOREIGN KEY (kaloriOgesiId) REFERENCES KaloriOgleleri(id) ON DELETE CASCADE
        );
        """
        if sqlite3_exec(db, createTableString, nil, nil, nil) != SQLITE_OK {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("OgunKalemleri tablosu oluşturulurken hata: \(errmsg)")
        } else {
            print("OgunKalemleri tablosu oluşturuldu/mevcut.")
        }
    }
    
    //Add Data Methods
    
    // Yeni tarif ekleme veya mevcut tarifi güncelleme 
    func addTarif(tarif: Tarif) {
        guard let db = db else { return }
        
        let insertStatementString = """
        INSERT OR REPLACE INTO Tarifler (id, ad, vegan, vejetaryen, kategori, fotografAdi, hazirlamaSuresi, pismeSuresi, porsiyonSayisi, aciklama, yapilisAdimlari, toplamKalori, favori)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var insertStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(insertStatement, 1, Int32(tarif.id))
            sqlite3_bind_text(insertStatement, 2, tarif.ad, -1, nil)
            sqlite3_bind_int(insertStatement, 3, tarif.vegan ? 1 : 0)
            sqlite3_bind_int(insertStatement, 4, tarif.vejetaryen ? 1 : 0)
            sqlite3_bind_text(insertStatement, 5, tarif.kategori, -1, nil)
            sqlite3_bind_text(insertStatement, 6, tarif.fotografAdi, -1, nil)
            
            if let sure = tarif.hazirlamaSuresi { sqlite3_bind_text(insertStatement, 7, sure, -1, nil) } else { sqlite3_bind_null(insertStatement, 7) }
            if let sure = tarif.pismeSuresi { sqlite3_bind_text(insertStatement, 8, sure, -1, nil) } else { sqlite3_bind_null(insertStatement, 8) }
            if let porsiyon = tarif.porsiyonSayisi { sqlite3_bind_int(insertStatement, 9, Int32(porsiyon)) } else { sqlite3_bind_null(insertStatement, 9) }
            if let aciklama = tarif.aciklama { sqlite3_bind_text(insertStatement, 10, aciklama, -1, nil) } else { sqlite3_bind_null(insertStatement, 10) }
            sqlite3_bind_text(insertStatement, 11, tarif.yapilisAdimlari, -1, nil)
            if let kalori = tarif.toplamKalori { sqlite3_bind_double(insertStatement, 12, kalori) } else { sqlite3_bind_null(insertStatement, 12) }
            sqlite3_bind_int(insertStatement, 13, tarif.favori ? 1 : 0)
            
            if sqlite3_step(insertStatement) == SQLITE_DONE {
                print("Successfully inserted/replaced row for tarif: \(tarif.ad)")
            } else {
                let errorMessage = String(cString: sqlite3_errmsg(db)!)
                print("Could not insert/replace row for tarif: \(tarif.ad). Error: \(errorMessage)")
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("INSERT OR REPLACE statement for tarif could not be prepared. Error: \(errorMessage)")
        }
        sqlite3_finalize(insertStatement)
    }
    
    
    func addMalzeme(ad: String) -> Int? {
        var stmt: OpaquePointer?

        let insertStatementString = "INSERT OR IGNORE INTO Malzemeler (ad) VALUES (?);"
        
        if sqlite3_prepare_v2(db, insertStatementString, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, ad, -1, nil)
            
            if sqlite3_step(stmt) == SQLITE_DONE {
                let newRowId = sqlite3_last_insert_rowid(db)
                if newRowId != 0 { 
                    print("Malzeme başarıyla eklendi: \(ad), ID: \(newRowId)")
                    return Int(newRowId)
                } else { 
                    print("Malzeme '\(ad)' zaten mevcut. Mevcut ID'si çekiliyor.")
                    return getMalzemeId(byName: ad) // Mevcut malzemenin ID'sini döndür
                }
            } else {
                let errmsg = String(cString: sqlite3_errmsg(db)!)
                print("Malzeme eklenirken hata: \(errmsg)")
            }
        } else {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("INSERT statement (Malzemeler) hazırlanamadı: \(errmsg)")
        }
        sqlite3_finalize(stmt)
        return nil
    }
    
    // Tarif ve malzeme arasındaki ilişkiyi ekler 
    func addTarifMalzeme(tarifId: Int, malzemeId: Int, miktar: String?) {
        var stmt: OpaquePointer?
        
        let insertStatementString = "INSERT OR IGNORE INTO TarifMalzemeleri (tarifId, malzemeId, miktar) VALUES (?, ?, ?);"
        
        if sqlite3_prepare_v2(db, insertStatementString, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(tarifId))
            sqlite3_bind_int(stmt, 2, Int32(malzemeId))
            sqlite3_bind_text(stmt, 3, miktar, -1, nil)
            
            if sqlite3_step(stmt) == SQLITE_DONE {
                if sqlite3_changes(db) > 0 { 
                    print("Tarif-Malzeme ilişkisi başarıyla eklendi: Tarif ID \(tarifId), Malzeme ID \(malzemeId)")
                } else {
                    print("Tarif-Malzeme ilişkisi zaten mevcut veya IGNORE edildi: Tarif ID \(tarifId), Malzeme ID \(malzemeId)")
                }
            } else {
                let errmsg = String(cString: sqlite3_errmsg(db)!)
                print("Tarif-Malzeme ilişkisi eklenirken hata: \(errmsg)")
            }
        } else {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("INSERT statement (TarifMalzemeleri) hazırlanamadı: \(errmsg)")
        }
        sqlite3_finalize(stmt)
    }
    
    // Yeni kalori öğesi ekleme
    func addKaloriOgesi(kaloriOgesi: KaloriOgesi) {
        guard let db = db else { return }
        
        let insertStatementString = """
        INSERT OR REPLACE INTO KaloriOgleleri (id, ad, kaloriPer100g, varsayilanMiktar, birim)
        VALUES (?, ?, ?, ?, ?);
        """
        var insertStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(insertStatement, 1, Int32(kaloriOgesi.id))
            sqlite3_bind_text(insertStatement, 2, kaloriOgesi.ad, -1, nil)
            sqlite3_bind_double(insertStatement, 3, kaloriOgesi.kaloriPer100g)
            sqlite3_bind_double(insertStatement, 4, kaloriOgesi.varsayilanMiktar)
            sqlite3_bind_text(insertStatement, 5, kaloriOgesi.birim, -1, nil)
            
            if sqlite3_step(insertStatement) == SQLITE_DONE {
                print("Successfully inserted/replaced kalori ogesi: \(kaloriOgesi.ad)")
            } else {
                let errorMessage = String(cString: sqlite3_errmsg(db)!)
                print("Could not insert/replace kalori ogesi: \(kaloriOgesi.ad). Error: \(errorMessage)")
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("INSERT OR REPLACE statement for kalori ogesi could not be prepared. Error: \(errorMessage)")
        }
        sqlite3_finalize(insertStatement)
    }
    
    // Yeni öğün kalemi ekleme
    func addOgunKalemi(ogunKalemi: OgunKalemi) {
        guard let db = db else { return }
        
        let insertStatementString = """
        INSERT INTO OgunKalemleri (kaloriOgesiId, ad, miktar, hesaplananKalori, birim)
        VALUES (?, ?, ?, ?, ?);
        """
        var insertStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(insertStatement, 1, Int32(ogunKalemi.kaloriOgesiId))
            sqlite3_bind_text(insertStatement, 2, ogunKalemi.ad, -1, nil)
            sqlite3_bind_double(insertStatement, 3, ogunKalemi.miktar)
            sqlite3_bind_double(insertStatement, 4, ogunKalemi.hesaplananKalori)
            sqlite3_bind_text(insertStatement, 5, ogunKalemi.birim, -1, nil)
            
            if sqlite3_step(insertStatement) == SQLITE_DONE {
                print("Successfully inserted ogun kalemi: \(ogunKalemi.ad)")
            } else {
                let errorMessage = String(cString: sqlite3_errmsg(db)!)
                print("Could not insert ogun kalemi: \(ogunKalemi.ad). Error: \(errorMessage)")
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("INSERT statement for ogun kalemi could not be prepared. Error: \(errorMessage)")
        }
        sqlite3_finalize(insertStatement)
    }
    
    //Get Data Methods
    
    // Tüm tarifleri veritabanından çek
    func veritabanindanTumTarifleriCek() -> [Tarif] {
        var tarifler: [Tarif] = []
        guard let db = db else {
            print("Database connection is nil in veritabanindanTumTarifleriCek")
            return []
        }
        
        let selectStatementString = "SELECT id, ad, vegan, vejetaryen, kategori, fotografAdi, hazirlamaSuresi, pismeSuresi, porsiyonSayisi, aciklama, yapilisAdimlari, toplamKalori, favori FROM Tarifler ORDER BY ad ASC;"
        var selectStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, selectStatementString, -1, &selectStatement, nil) == SQLITE_OK {
            while sqlite3_step(selectStatement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(selectStatement, 0))
                let ad = String(cString: sqlite3_column_text(selectStatement, 1))
                let vegan = sqlite3_column_int(selectStatement, 2) == 1
                let vejetaryen = sqlite3_column_int(selectStatement, 3) == 1
                let kategori = String(cString: sqlite3_column_text(selectStatement, 4))
                let fotografAdi = String(cString: sqlite3_column_text(selectStatement, 5))
                
                let hazirlamaSuresi = sqlite3_column_text(selectStatement, 6) != nil ? String(cString: sqlite3_column_text(selectStatement, 6)!) : nil
                let pismeSuresi = sqlite3_column_text(selectStatement, 7) != nil ? String(cString: sqlite3_column_text(selectStatement, 7)!) : nil
                let porsiyonSayisi = sqlite3_column_type(selectStatement, 8) != SQLITE_NULL ? Int(sqlite3_column_int(selectStatement, 8)) : nil
                let aciklama = sqlite3_column_text(selectStatement, 9) != nil ? String(cString: sqlite3_column_text(selectStatement, 9)!) : nil
                let yapilisAdimlari = String(cString: sqlite3_column_text(selectStatement, 10))
                let toplamKalori = sqlite3_column_type(selectStatement, 11) != SQLITE_NULL ? sqlite3_column_double(selectStatement, 11) : nil
                let favori = sqlite3_column_int(selectStatement, 12) == 1
                
                let tarif = Tarif(id: id, ad: ad, vegan: vegan, vejetaryen: vejetaryen, kategori: kategori, fotografAdi: fotografAdi, hazirlamaSuresi: hazirlamaSuresi, pismeSuresi: pismeSuresi, porsiyonSayisi: porsiyonSayisi, aciklama: aciklama, yapilisAdimlari: yapilisAdimlari, toplamKalori: toplamKalori, favori: favori)
                tarifler.append(tarif)
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("SELECT all recipes statement could not be prepared: \(errorMessage)")
        }
        sqlite3_finalize(selectStatement)
        return tarifler
    }
    
    // Malzeme adına göre malzeme ID'sini çeker
    func getMalzemeId(byName ad: String) -> Int? {
        var malzemeId: Int?
        var stmt: OpaquePointer?
        let queryString = "SELECT id FROM Malzemeler WHERE ad = ? LIMIT 1;"
        
        if sqlite3_prepare_v2(db, queryString, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, ad, -1, nil)
            
            if sqlite3_step(stmt) == SQLITE_ROW {
                malzemeId = Int(sqlite3_column_int(stmt, 0))
            }
        } else {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("SELECT statement (getMalzemeId) hazırlanamadı: \(errmsg)")
        }
        sqlite3_finalize(stmt)
        return malzemeId
    }
    
    // Tüm kalori öğelerini çeker
    func getAllKaloriOgleleri() -> [KaloriOgesi] {
        var kaloriOgleleri: [KaloriOgesi] = []
        guard let db = db else {
            print("Database connection is nil in getAllKaloriOgleleri")
            return []
        }
        
        let selectStatementString = "SELECT id, ad, kaloriPer100g, varsayilanMiktar, birim FROM KaloriOgleleri ORDER BY ad ASC;"
        var selectStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, selectStatementString, -1, &selectStatement, nil) == SQLITE_OK {
            while sqlite3_step(selectStatement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(selectStatement, 0))
                let ad = String(cString: sqlite3_column_text(selectStatement, 1))
                let kaloriPer100g = sqlite3_column_double(selectStatement, 2)
                let varsayilanMiktar = sqlite3_column_double(selectStatement, 3)
                let birim = String(cString: sqlite3_column_text(selectStatement, 4))
                
                let oge = KaloriOgesi(id: id, ad: ad, kaloriPer100g: kaloriPer100g, varsayilanMiktar: varsayilanMiktar, birim: birim)
                kaloriOgleleri.append(oge)
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("SELECT all KaloriOgleleri statement could not be prepared: \(errorMessage)")
        }
        sqlite3_finalize(selectStatement)
        return kaloriOgleleri
    }
    
    // Tüm öğün kalemlerini çeker
    func getOgunKalemleri() -> [OgunKalemi] {
        var ogunKalemleri: [OgunKalemi] = []
        guard let db = db else {
            print("Database connection is nil in getOgunKalemleri")
            return []
        }
        
        let selectStatementString = "SELECT id, kaloriOgesiId, ad, miktar, hesaplananKalori, birim FROM OgunKalemleri;"
        var selectStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, selectStatementString, -1, &selectStatement, nil) == SQLITE_OK {
            while sqlite3_step(selectStatement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(selectStatement, 0))
                let kaloriOgesiId = Int(sqlite3_column_int(selectStatement, 1))
                let ad = String(cString: sqlite3_column_text(selectStatement, 2))
                let miktar = sqlite3_column_double(selectStatement, 3)
                let hesaplananKalori = sqlite3_column_double(selectStatement, 4)
                let birim = String(cString: sqlite3_column_text(selectStatement, 5))
                
                let kalem = OgunKalemi(id: id, kaloriOgesiId: kaloriOgesiId, ad: ad, miktar: miktar, hesaplananKalori: hesaplananKalori, birim: birim)
                ogunKalemleri.append(kalem)
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("SELECT all OgunKalemleri statement could not be prepared: \(errorMessage)")
        }
        sqlite3_finalize(selectStatement)
        return ogunKalemleri
    }
    
   
    // Malzeme tabanlı arama fonksiyonu
    func araTarifleri(arananMalzemeler: String, veganMi: Bool, vejetaryenMi: Bool) {
        self.bulunanTarifler.removeAll()
        
        let malzemeAdlari = arananMalzemeler.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }.filter { !$0.isEmpty }
        
        // Eğer aranan malzeme yoksa ve filtreler kapalıysa, tüm tarifleri göster
        if malzemeAdlari.isEmpty && !veganMi && !vejetaryenMi {
            self.bulunanTarifler = veritabanindanTumTarifleriCek()
            print("Malzeme araması boş ve filtreler kapalı, tüm tarifler çekildi.")
            return
        }
        
        var queryString = """
        SELECT DISTINCT
            T.id, T.ad, T.vegan, T.vejetaryen, T.kategori, T.fotografAdi,
            T.hazirlamaSuresi, T.pismeSuresi, T.porsiyonSayisi, T.aciklama,
            T.yapilisAdimlari, T.toplamKalori, T.favori
        FROM
            Tarifler AS T
        """
        
        var joinClauses: [String] = []
        var whereClauses: [String] = []
        
        if !malzemeAdlari.isEmpty {
            joinClauses.append("JOIN TarifMalzemeleri AS TM ON T.id = TM.tarifId")
            joinClauses.append("JOIN Malzemeler AS M ON TM.malzemeId = M.id")
            
            let malzemeConditions = malzemeAdlari.map { "LOWER(M.ad) = '\($0.replacingOccurrences(of: "'", with: "''"))'" }
            whereClauses.append("(\(malzemeConditions.joined(separator: " OR ")))")
        }
        
        if veganMi {
            whereClauses.append("T.vegan = 1")
        }
        if vejetaryenMi {
            whereClauses.append("T.vejetaryen = 1")
        }
        
        if !joinClauses.isEmpty {
            queryString += " " + joinClauses.joined(separator: " ")
        }
  
        if !whereClauses.isEmpty {
            queryString += " WHERE " + whereClauses.joined(separator: " AND ")
        }
        
        queryString += " GROUP BY T.id"
        
        if !malzemeAdlari.isEmpty {
            queryString += " HAVING COUNT(DISTINCT M.id) = \(malzemeAdlari.count)"
        }
        
        queryString += " ORDER BY T.ad ASC;"
        
        print("Oluşturulan SQL Sorgusu (Arama): \(queryString)")
        
        var stmt: OpaquePointer?
        
        guard let db = db else {
            print("Database connection is nil when preparing SELECT statement for araTarifleri.")
            self.bulunanTarifler.removeAll()
            return
        }
        
        if sqlite3_prepare_v2(db, queryString, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(stmt, 0))
                let ad = String(cString: sqlite3_column_text(stmt, 1))
                let vegan = sqlite3_column_int(stmt, 2) == 1
                let vejetaryen = sqlite3_column_int(stmt, 3) == 1
                let kategori = String(cString: sqlite3_column_text(stmt, 4))
                let fotografAdi = String(cString: sqlite3_column_text(stmt, 5))
                let hazirlamaSuresi = sqlite3_column_text(stmt, 6) != nil ? String(cString: sqlite3_column_text(stmt, 6)!) : nil
                let pismeSuresi = sqlite3_column_text(stmt, 7) != nil ? String(cString: sqlite3_column_text(stmt, 7)!) : nil
                let porsiyonSayisi = sqlite3_column_type(stmt, 8) != SQLITE_NULL ? Int(sqlite3_column_int(stmt, 8)) : nil
                let aciklama = sqlite3_column_text(stmt, 9) != nil ? String(cString: sqlite3_column_text(stmt, 9)!) : nil
                let yapilisAdimlari = String(cString: sqlite3_column_text(stmt, 10))
                let toplamKalori = sqlite3_column_type(stmt, 11) != SQLITE_NULL ? sqlite3_column_double(stmt, 11) : nil
                let favori = sqlite3_column_int(stmt, 12) == 1
                
                let tarif = Tarif(
                    id: id,
                    ad: ad,
                    vegan: vegan,
                    vejetaryen: vejetaryen,
                    kategori: kategori,
                    fotografAdi: fotografAdi,
                    hazirlamaSuresi: hazirlamaSuresi,
                    pismeSuresi: pismeSuresi,
                    porsiyonSayisi: porsiyonSayisi,
                    aciklama: aciklama,
                    yapilisAdimlari: yapilisAdimlari,
                    toplamKalori: toplamKalori,
                    favori: favori
                )
                self.bulunanTarifler.append(tarif)
            }
        } else {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("SELECT statement (araTarifleri) hazırlanamadı: \(errmsg)")
            self.bulunanTarifler.removeAll()
        }
        sqlite3_finalize(stmt)
    }
    

}

//Update Operations
extension DatabaseManager {
    func updateTarifFavoriStatus(tarifId: Int, isFavori: Bool) {
        guard let db = db else {
            print("Database connection is nil in updateTarifFavoriStatus.")
            return
        }
        
        let updateStatementString = "UPDATE Tarifler SET favori = ? WHERE id = ?;"
        var updateStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, updateStatementString, -1, &updateStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(updateStatement, 1, isFavori ? 1 : 0)
            sqlite3_bind_int(updateStatement, 2, Int32(tarifId))
            
            if sqlite3_step(updateStatement) == SQLITE_DONE {
                print("Tarif ID \(tarifId) favori durumu başarıyla güncellendi: \(isFavori)")
            } else {
                let errorMessage = String(cString: sqlite3_errmsg(db)!)
                print("Tarif ID \(tarifId) favori durumu güncellenirken hata: \(errorMessage)")
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("UPDATE statement for favori status could not be prepared: \(errorMessage)")
        }
        sqlite3_finalize(updateStatement)
    }
    
    func veritabanindanFavoriTarifleriCek() -> [Tarif] {
        var tarifler: [Tarif] = []
        guard let db = db else {
            print("Database connection is nil in veritabanindanFavoriTarifleriCek")
            return []
        }
        
        let selectStatementString = "SELECT id, ad, vegan, vejetaryen, kategori, fotografAdi, hazirlamaSuresi, pismeSuresi, porsiyonSayisi, aciklama, yapilisAdimlari, toplamKalori, favori FROM Tarifler WHERE favori = 1 ORDER BY ad ASC;"
        var selectStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, selectStatementString, -1, &selectStatement, nil) == SQLITE_OK {
            while sqlite3_step(selectStatement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(selectStatement, 0))
                let ad = String(cString: sqlite3_column_text(selectStatement, 1))
                let vegan = sqlite3_column_int(selectStatement, 2) == 1
                let vejetaryen = sqlite3_column_int(selectStatement, 3) == 1
                let kategori = String(cString: sqlite3_column_text(selectStatement, 4))
                let fotografAdi = String(cString: sqlite3_column_text(selectStatement, 5))
                
                let hazirlamaSuresi = sqlite3_column_text(selectStatement, 6) != nil ? String(cString: sqlite3_column_text(selectStatement, 6)!) : nil
                let pismeSuresi = sqlite3_column_text(selectStatement, 7) != nil ? String(cString: sqlite3_column_text(selectStatement, 7)!) : nil
                let porsiyonSayisi = sqlite3_column_type(selectStatement, 8) != SQLITE_NULL ? Int(sqlite3_column_int(selectStatement, 8)) : nil
                let aciklama = sqlite3_column_text(selectStatement, 9) != nil ? String(cString: sqlite3_column_text(selectStatement, 9)!) : nil
                let yapilisAdimlari = String(cString: sqlite3_column_text(selectStatement, 10))
                let toplamKalori = sqlite3_column_type(selectStatement, 11) != SQLITE_NULL ? sqlite3_column_double(selectStatement, 11) : nil
                let favori = sqlite3_column_int(selectStatement, 12) == 1
                
                let tarif = Tarif(id: id, ad: ad, vegan: vegan, vejetaryen: vejetaryen, kategori: kategori, fotografAdi: fotografAdi, hazirlamaSuresi: hazirlamaSuresi, pismeSuresi: pismeSuresi, porsiyonSayisi: porsiyonSayisi, aciklama: aciklama, yapilisAdimlari: yapilisAdimlari, toplamKalori: toplamKalori, favori: favori)
                tarifler.append(tarif)
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("SELECT favorite recipes statement could not be prepared: \(errorMessage)")
        }
        sqlite3_finalize(selectStatement)
        return tarifler
    }
    
    //Delete Operations
  
    func deleteTarif(id: Int) {
        guard let db = db else { return }
        
        let deleteStatementString = "DELETE FROM Tarifler WHERE id = ?;"
        var deleteStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, deleteStatementString, -1, &deleteStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(deleteStatement, 1, Int32(id))
            
            if sqlite3_step(deleteStatement) == SQLITE_DONE {
                print("Tarif ID \(id) başarıyla silindi.")
            } else {
                let errorMessage = String(cString: sqlite3_errmsg(db)!)
                print("Tarif ID \(id) silinirken hata: \(errorMessage)")
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("DELETE statement for tarif could not be prepared. Error: \(errorMessage)")
        }
        sqlite3_finalize(deleteStatement)
    }
    
    //deleteOgunKalemi fonksiyonu
    func deleteOgunKalemi(id: Int) {
        guard let db = db else { return }
        
        let deleteStatementString = "DELETE FROM OgunKalemleri WHERE id = ?;"
        var deleteStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, deleteStatementString, -1, &deleteStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(deleteStatement, 1, Int32(id))
            
            if sqlite3_step(deleteStatement) == SQLITE_DONE {
                print("Öğün Kalemi ID \(id) başarıyla silindi.")
            } else {
                let errorMessage = String(cString: sqlite3_errmsg(db)!)
                print("Öğün Kalemi ID \(id) silinirken hata: \(errorMessage)")
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("DELETE statement for ogun kalemi could not be prepared. Error: \(errorMessage)")
        }
        sqlite3_finalize(deleteStatement)
    }
    
    //deleteAllOgunKalemleri fonksiyonu
    func deleteAllOgunKalemleri() {
        guard let db = db else { return }
        
        let deleteStatementString = "DELETE FROM OgunKalemleri;"
        var deleteStatement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, deleteStatementString, -1, &deleteStatement, nil) == SQLITE_OK {
            if sqlite3_step(deleteStatement) == SQLITE_DONE {
                print("Tüm öğün kalemleri başarıyla silindi.")
            } else {
                let errorMessage = String(cString: sqlite3_errmsg(db)!)
                print("Tüm öğün kalemleri silinirken hata: \(errorMessage)")
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("DELETE ALL statement for ogun kalemleri could not be prepared. Error: \(errorMessage)")
        }
        sqlite3_finalize(deleteStatement)
    }
    
    //Initial Data Population Methods
    //addInitialKaloriOgleleri fonksiyonu
    func addInitialKaloriOgleleri() {
        guard let db = db else { return }
        
        // Tabloda veri olup olmadığını kontrol et
        var count: Int32 = 0
        let queryString = "SELECT COUNT(*) FROM KaloriOgleleri;"
        var stmt: OpaquePointer?
        
        if sqlite3_prepare_v2(db, queryString, -1, &stmt, nil) == SQLITE_OK {
            if sqlite3_step(stmt) == SQLITE_ROW {
                count = sqlite3_column_int(stmt, 0)
            }
        }
        sqlite3_finalize(stmt)
        
        guard count == 0 else {
            print("KaloriOgleleri tablosu zaten dolu. Başlangıç verileri eklenmedi.")
            return
        }
        
        print("KaloriOgleleri tablosu boş. Başlangıç verileri ekleniyor...")
        
        let initialItems: [KaloriOgesi] = [
            KaloriOgesi(id: 1, ad: "Tavuk Göğsü (Haşlanmış)", kaloriPer100g: 165.0, varsayilanMiktar: 200.0, birim: "gr"),
            KaloriOgesi(id: 2, ad: "Haşlanmış Pirinç", kaloriPer100g: 130.0, varsayilanMiktar: 150.0, birim: "gr"),
            KaloriOgesi(id: 3, ad: "Kaşar Peyniri", kaloriPer100g: 350.0, varsayilanMiktar: 50.0, birim: "gr"),
            KaloriOgesi(id: 4, ad: "Yumurta (Büyük)", kaloriPer100g: 155.0, varsayilanMiktar: 1.0, birim: "adet"), // 1 adet ortalama 50gr, 100gr: 155kcal
            KaloriOgesi(id: 5, ad: "Zeytinyağı", kaloriPer100g: 884.0, varsayilanMiktar: 10.0, birim: "ml"), // 10ml yaklaşık 9.2gr
            KaloriOgesi(id: 6, ad: "Tam Buğday Ekmeği", kaloriPer100g: 250.0, varsayilanMiktar: 50.0, birim: "gr"),
            KaloriOgesi(id: 7, ad: "Elma", kaloriPer100g: 52.0, varsayilanMiktar: 150.0, birim: "gr"),
            KaloriOgesi(id: 8, ad: "Muz", kaloriPer100g: 89.0, varsayilanMiktar: 120.0, birim: "gr"),
            KaloriOgesi(id: 9, ad: "Brokoli (Haşlanmış)", kaloriPer100g: 34.0, varsayilanMiktar: 100.0, birim: "gr"),
            KaloriOgesi(id: 10, ad: "Süt (Yarım Yağlı)", kaloriPer100g: 47.0, varsayilanMiktar: 200.0, birim: "ml"),
            KaloriOgesi(id: 11, ad: "Yoğurt (Az Yağlı)", kaloriPer100g: 59.0, varsayilanMiktar: 150.0, birim: "gr"),
            KaloriOgesi(id: 12, ad: "Badem", kaloriPer100g: 576.0, varsayilanMiktar: 20.0, birim: "gr"),
            KaloriOgesi(id: 13, ad: "Somon Balığı (Pişmiş)", kaloriPer100g: 208.0, varsayilanMiktar: 100.0, birim: "gr"),
            KaloriOgesi(id: 14, ad: "Patates (Haşlanmış)", kaloriPer100g: 87.0, varsayilanMiktar: 150.0, birim: "gr"),
            KaloriOgesi(id: 15, ad: "Mercimek (Pişmiş)", kaloriPer100g: 116.0, varsayilanMiktar: 100.0, birim: "gr")
        ]
        
        for item in initialItems {
            addKaloriOgesi(kaloriOgesi: item)
        }
    }
    
    func addInitialRecipesAndIngredients() {
        guard let db = db else { return }
        
        // Tarifler tablosunda veri olup olmadığını kontrol et
        var count: Int32 = 0
        let queryString = "SELECT COUNT(*) FROM Tarifler;"
        var stmt: OpaquePointer?
        
        if sqlite3_prepare_v2(db, queryString, -1, &stmt, nil) == SQLITE_OK {
            if sqlite3_step(stmt) == SQLITE_ROW {
                count = sqlite3_column_int(stmt, 0)
            }
        }
        sqlite3_finalize(stmt)
        
        guard count == 0 else {
            print("Tarifler tablosu zaten dolu. Başlangıç tarifleri eklenmedi.")
            return
        }
        
        print("Tarifler tablosu boş. Başlangıç tarifleri ve malzemeleri ekleniyor...")
        
        // Örnek Tarifler
        let tarifler: [Tarif] = [
            Tarif(id: 1, ad: "Mercimek Çorbası", vegan: false, vejetaryen: true, kategori: "Çorba", fotografAdi: "mercimek_corbasi", hazirlamaSuresi: "15 dk", pismeSuresi: "30 dk", porsiyonSayisi: 4, aciklama: "Türk mutfağının vazgeçilmezi, besleyici ve doyurucu bir çorba.", yapilisAdimlari: "1. Mercimekleri yıkayın. 2. Soğanları doğrayıp kavurun. 3. Salça ve nane ekleyip kokusu çıkana kadar kavurun. 4. Mercimekleri ekleyip karıştırın. 5. Üzerine sıcak su ekleyip kaynatın. 6. Tuz, karabiber ekleyip pişmeye bırakın. 7. Blenderdan geçirip servis yapın.", toplamKalori: 250.0, favori: false),
            Tarif(id: 2, ad: "Tavuk Sote", vegan: false, vejetaryen: false, kategori: "Ana Yemek", fotografAdi: "tavuk_sote", hazirlamaSuresi: "10 dk", pismeSuresi: "20 dk", porsiyonSayisi: 2, aciklama: "Pratik ve lezzetli bir ana yemek.", yapilisAdimlari: "1. Tavukları kuşbaşı doğrayın. 2. Biber ve soğanları julien kesin. 3. Tavukları tencerede soteleyin. 4. Biber ve soğanları ekleyip kavurun. 5. Baharatları ekleyip pişmeye bırakın.", toplamKalori: 450.0, favori: false),
            Tarif(id: 3, ad: "Zeytinyağlı Enginar", vegan: true, vejetaryen: true, kategori: "Zeytinyağlılar", fotografAdi: "zeytinyagli_enginar", hazirlamaSuresi: "20 dk", pismeSuresi: "40 dk", porsiyonSayisi: 4, aciklama: "Sağlıklı ve hafif bir zeytinyağlı.", yapilisAdimlari: "1. Enginarları temizleyin. 2. Havuç ve bezelyeyi hazırlayın. 3. Tencereye enginar, havuç, bezelye, zeytinyağı ve su ekleyin. 4. Kısık ateşte pişirin. 5. Soğuk servis yapın.", toplamKalori: 280.0, favori: false),
            Tarif(id: 4, ad: "Domates Çorbası", vegan: false, vejetaryen: true, kategori: "Çorba", fotografAdi: "domates_corbasi", hazirlamaSuresi: "10 dk", pismeSuresi: "25 dk", porsiyonSayisi: 3, aciklama: "Kremalı ve lezzetli ev yapımı domates çorbası.", yapilisAdimlari: "1. Domatesleri rendeleyin. 2. Tereyağında unu kavurun. 3. Rende domatesi ekleyip karıştırın. 4. Suyu ve sütü yavaş yavaş ekleyerek karıştırın. 5. Tuz, karabiber ekleyip kaynatın.", toplamKalori: 220.0, favori: false),
            Tarif(id: 5, ad: "Ispanak Yemeği", vegan: false, vejetaryen: true, kategori: "Sebze Yemekleri", fotografAdi: "ispanak_yemegi", hazirlamaSuresi: "15 dk", pismeSuresi: "30 dk", porsiyonSayisi: 4, aciklama: "Sağlıklı ve doyurucu bir sebze yemeği.", yapilisAdimlari: "1. Ispanakları temizleyip doğrayın. 2. Soğanları kavurun. 3. Kıyma ekleyip kavurun (isteğe bağlı). 4. Ispanakları ekleyip suyunu çekmesini bekleyin. 5. Tuz, karabiber ekleyip pişirin.", toplamKalori: 280.0, favori: false)
        ]
        
        for tarif in tarifler {
            addTarif(tarif: tarif)
        }
        
        // Örnek Malzemeler (Tariflerle İlişkili)
        let tarifMalzemeler: [(tarifAd: String, malzemeAd: String, miktar: String?)] = [
            ("Mercimek Çorbası", "Mercimek", "1 su bardağı"),
            ("Mercimek Çorbası", "Soğan", "1 adet"),
            ("Mercimek Çorbası", "Nane", "1 yemek kaşığı"),
            ("Tavuk Sote", "Tavuk Göğsü", "500 gr"),
            ("Tavuk Sote", "Biber", "2 adet"),
            ("Tavuk Sote", "Soğan", "1 adet"),
            ("Zeytinyağlı Enginar", "Enginar", "4 adet"),
            ("Zeytinyağlı Enginar", "Havuç", "1 adet"),
            ("Zeytinyağlı Enginar", "Bezelye", "Yarım su bardağı"),
            ("Domates Çorbası", "Domates", "3 adet"),
            ("Domates Çorbası", "Tereyağı", "1 yemek kaşığı"),
            ("Domates Çorbası", "Un", "1 yemek kaşığı"),
            ("Domates Çorbası", "Süt", "1 su bardağı"),
            ("Ispanak Yemeği", "Ispanak", "500 gr"),
            ("Ispanak Yemeği", "Soğan", "1 adet")
        ]
        
        for (tarifAd, malzemeAd, miktar) in tarifMalzemeler {
            if let tarif = veritabanindanTarifCek(ad: tarifAd),
               let malzemeId = addMalzeme(ad: malzemeAd) { // Malzemeyi ekler veya ID'sini alır
                addTarifMalzeme(tarifId: tarif.id, malzemeId: malzemeId, miktar: miktar)
            }
        }
    }
    
    func veritabanindanTarifCek(ad: String) -> Tarif? {
        var tarif: Tarif?
        guard let db = db else { return nil }
        
        let queryString = "SELECT id, ad, vegan, vejetaryen, kategori, fotografAdi, hazirlamaSuresi, pismeSuresi, porsiyonSayisi, aciklama, yapilisAdimlari, toplamKalori, favori FROM Tarifler WHERE ad = ? LIMIT 1;"
        var stmt: OpaquePointer?
        
        if sqlite3_prepare_v2(db, queryString, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, ad, -1, nil)
            
            if sqlite3_step(stmt) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(stmt, 0))
                let ad = String(cString: sqlite3_column_text(stmt, 1))
                let vegan = sqlite3_column_int(stmt, 2) == 1
                let vejetaryen = sqlite3_column_int(stmt, 3) == 1
                let kategori = String(cString: sqlite3_column_text(stmt, 4))
                let fotografAdi = String(cString: sqlite3_column_text(stmt, 5))
                let hazirlamaSuresi = sqlite3_column_text(stmt, 6) != nil ? String(cString: sqlite3_column_text(stmt, 6)!) : nil
                let pismeSuresi = sqlite3_column_text(stmt, 7) != nil ? String(cString: sqlite3_column_text(stmt, 7)!) : nil
                let porsiyonSayisi = sqlite3_column_type(stmt, 8) != SQLITE_NULL ? Int(sqlite3_column_int(stmt, 8)) : nil
                let aciklama = sqlite3_column_text(stmt, 9) != nil ? String(cString: sqlite3_column_text(stmt, 9)!) : nil
                let yapilisAdimlari = String(cString: sqlite3_column_text(stmt, 10))
                let toplamKalori = sqlite3_column_type(stmt, 11) != SQLITE_NULL ? sqlite3_column_double(stmt, 11) : nil
                let favori = sqlite3_column_int(stmt, 12) == 1
                
                tarif = Tarif(id: id, ad: ad, vegan: vegan, vejetaryen: vejetaryen, kategori: kategori, fotografAdi: fotografAdi, hazirlamaSuresi: hazirlamaSuresi, pismeSuresi: pismeSuresi, porsiyonSayisi: porsiyonSayisi, aciklama: aciklama, yapilisAdimlari: yapilisAdimlari, toplamKalori: toplamKalori, favori: favori)
            }
        } else {
            let errorMessage = String(cString: sqlite3_errmsg(db)!)
            print("SELECT tarif by name statement could not be prepared: \(errorMessage)")
        }
        sqlite3_finalize(stmt)
        return tarif
    }
}

