import AppKit
import PDFKit
import WebKit

// UDF to PDF: UYAP .udf evrakını biçimiyle, sayfa sınırı olmadan PDF'e çevirir.
// PDF, evrakın yanına aynı adla kaydedilir. Dosyalar yalnızca bu Mac'te işlenir.
// Kullanım: uygulamayı açıp dosya seçmek, .udf'leri simgenin üzerine bırakmak,
// Finder'da sağ tık → Hizmetler → "UDF'yi PDF'e Çevir" ya da komut satırından:
//   "/Applications/UDF to PDF.app/Contents/MacOS/udftopdf" <dosya.udf> [--cikti <dosya.pdf>]

let SURUM = Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1") ?? 1
let GITHUB_DEPO = "fthmrl/udf-to-pdf"
let UYGULAMA_ADI = "UDF to PDF"

/// Her sürümün yenilikleri; güncellemeden sonraki ilk açılışta bir kez gösterilir.
let YENILIKLER: [Int: [String]] = [
    1: ["UYAP .udf evrakını biçimiyle, sayfa sınırı olmadan PDF'e çevirir.",
        "Finder'da sağ tık → Hizmetler → \"UDF'yi PDF'e Çevir\" ile de kullanılabilir."],
    2: ["Hizalama düzeltildi: sekmeyle hizalanan satırlar (DOSYA NO : ..., DAVACI : ... gibi) evraktaki durak noktalarıyla, durak tanımı yoksa UYAP'taki gibi 72 puntoluk adımlarla hizalanır; sağa ve ortaya hizalı duraklar da desteklenir.",
        "Asılı girinti (Hanging) ve satır aralığı uygulanır; satır yüksekliği paragraftaki yazı puntosuna göre hesaplanır, sayfa kırılımı UYAP'a yaklaşır.",
        "İlk sayfadaki antet (logo) PDF'e eklenir ve resimler evraktaki boyutuyla çıkar."],
]

let uygulamaYolu = Bundle.main.bundleURL

// MARK: - Ortak yardımcılar

struct SurumBilgisi: Decodable { let surum: Int; let dosya: String; let notlar: [String]? }

func uyari(_ baslik: String, _ metin: String, _ dugmeler: [String] = ["Tamam"]) -> Int {
    let a = NSAlert()
    a.messageText = baslik
    a.informativeText = metin
    a.icon = NSApp.applicationIconImage
    for d in dugmeler { a.addButton(withTitle: d) }
    NSApp.activate(ignoringOtherApps: true)
    return a.runModal().rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
}

func calistir(_ yol: String, _ arg: [String]) -> Bool {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: yol)
    p.arguments = arg
    do { try p.run(); p.waitUntilExit() } catch { return false }
    return p.terminationStatus == 0
}

/// İnternetten tek bir küçük dosya okur (yalnızca GET; hiçbir veri gönderilmez).
func indir(_ url: URL, zamanAsimi: TimeInterval) -> Data? {
    var sonuc: Data?
    let s = DispatchSemaphore(value: 0)
    var istek = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: zamanAsimi)
    istek.httpMethod = "GET"
    URLSession.shared.dataTask(with: istek) { d, r, _ in
        if (r as? HTTPURLResponse)?.statusCode == 200 { sonuc = d }
        s.signal()
    }.resume()
    s.wait()
    return sonuc
}

// MARK: - Güncelleme (UDF Viewer / TIFF Viewer ile aynı düzen)

func enYeniSurum() -> (SurumBilgisi, URL)? {
    let gh = URL(string: "https://github.com/\(GITHUB_DEPO)/releases/latest/download/surum.json")!
    guard let d = indir(gh, zamanAsimi: 4), let b = try? JSONDecoder().decode(SurumBilgisi.self, from: d), b.surum > SURUM
    else { return nil }
    return (b, URL(string: "https://github.com/\(GITHUB_DEPO)/releases/download/v\(b.surum)/\(b.dosya)")!)
}

/// Yeni sürüm varsa sorar; kabul edilirse kurar, yeni sürümü açar ve true döner.
func guncellemeVarsaSor() -> Bool {
    guard let (b, kaynak) = enYeniSurum() else { return false }
    var metin = "\(UYGULAMA_ADI) v\(b.surum) yayımlandı (yüklü olan: v\(SURUM))."
    if let n = b.notlar, !n.isEmpty { metin += "\n\n" + n.map { "• " + $0 }.joined(separator: "\n") }
    metin += "\n\nYeni sürüm yüklensin mi?"
    if uyari("Yeni sürüm var", metin, ["Yükle", "Sonra"]) != 0 { return false }

    let fm = FileManager.default
    let gecici = fm.temporaryDirectory.appendingPathComponent("udftopdf-guncelleme-\(UUID().uuidString)")
    try? fm.createDirectory(at: gecici, withIntermediateDirectories: true)
    let zip = gecici.appendingPathComponent(b.dosya)
    guard let d = indir(kaynak, zamanAsimi: 120), (try? d.write(to: zip)) != nil else {
        _ = uyari("Güncelleme indirilemedi", "İnternet bağlantınızı kontrol edin.")
        return false
    }
    let acilan = gecici.appendingPathComponent("acilan")
    guard calistir("/usr/bin/ditto", ["-x", "-k", zip.path, acilan.path]),
          let yeni = (try? fm.contentsOfDirectory(at: acilan, includingPropertiesForKeys: nil))?
              .first(where: { $0.pathExtension == "app" }),
          (try? fm.replaceItemAt(uygulamaYolu, withItemAt: yeni)) != nil else {
        _ = uyari("Güncelleme yüklenemedi", "Daha sonra yeniden deneyin.")
        return false
    }
    _ = calistir("/usr/bin/xattr", ["-dr", "com.apple.quarantine", uygulamaYolu.path])
    let cfg = NSWorkspace.OpenConfiguration()
    cfg.createsNewApplicationInstance = true
    NSWorkspace.shared.openApplication(at: uygulamaYolu, configuration: cfg) { _, _ in
        DispatchQueue.main.async { NSApp.terminate(nil) }
    }
    return true
}

// MARK: - Çeviri

enum CeviriHatasi: Error { case yazdirilamadi(String) }

/// HTML'i görünmez bir web görünümünde çizip A4 sayfalara bölerek PDF olarak kaydeder.
/// (Sayfa sınırı yoktur; metin seçilebilir ve aranabilir kalır.)
@MainActor
final class Cevirici: NSObject, WKNavigationDelegate {
    private let pencere = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 600, height: 800),
                                   styleMask: [.borderless], backing: .buffered, defer: false)
    private var yuklendi: CheckedContinuation<Void, Error>?
    private var basildi: CheckedContinuation<Bool, Never>?

    func cevir(_ udf: URL, _ pdf: URL) async throws -> Int {
        let (html, k) = try udfBaskiHTML(try Data(contentsOf: udf), baslik: udf.deletingPathExtension().lastPathComponent)
        let a4 = NSSize(width: 595.28, height: 841.89)
        let genislik = a4.width - k[1] - k[3]

        let web = WKWebView(frame: NSRect(x: 0, y: 0, width: genislik, height: a4.height - k[0] - k[2]))
        web.navigationDelegate = self
        pencere.contentView = web
        pencere.orderBack(nil)
        defer { pencere.orderOut(nil); pencere.contentView = nil }

        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            yuklendi = c
            web.loadHTMLString(html, baseURL: nil)
        }

        let gecici = FileManager.default.temporaryDirectory.appendingPathComponent("udftopdf-\(UUID().uuidString).pdf")
        let bilgi = NSPrintInfo(dictionary: [
            .jobDisposition: NSPrintInfo.JobDisposition.save,
            .jobSavingURL: gecici,
            NSPrintInfo.AttributeKey("NSPrintHeaderAndFooter"): false,
        ])
        bilgi.paperSize = a4
        bilgi.orientation = .portrait
        (bilgi.topMargin, bilgi.rightMargin, bilgi.bottomMargin, bilgi.leftMargin) = (k[0], k[1], k[2], k[3])
        bilgi.horizontalPagination = .fit
        bilgi.verticalPagination = .automatic
        bilgi.isHorizontallyCentered = false
        bilgi.isVerticallyCentered = false

        let islem = web.printOperation(with: bilgi)
        islem.showsPrintPanel = false
        islem.showsProgressPanel = false
        islem.jobTitle = udf.deletingPathExtension().lastPathComponent
        islem.view?.frame = web.bounds
        let tamam = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            basildi = c
            islem.runModal(for: pencere, delegate: self,
                         didRun: #selector(basimBitti(_:basarili:bilgi:)), contextInfo: nil)
        }
        guard tamam, let belge = PDFDocument(url: gecici), belge.pageCount > 0 else {
            try? FileManager.default.removeItem(at: gecici)
            throw CeviriHatasi.yazdirilamadi("PDF oluşturulamadı.")
        }
        belge.documentAttributes = [PDFDocumentAttribute.titleAttribute: udf.deletingPathExtension().lastPathComponent,
                                    PDFDocumentAttribute.creatorAttribute: "\(UYGULAMA_ADI) v\(SURUM)"]
        _ = try? FileManager.default.removeItem(at: pdf)
        guard belge.write(to: pdf) else {
            try? FileManager.default.removeItem(at: gecici)
            throw CeviriHatasi.yazdirilamadi("PDF şuraya kaydedilemedi: \(pdf.deletingLastPathComponent().path)")
        }
        try? FileManager.default.removeItem(at: gecici)
        return belge.pageCount
    }

    @objc func basimBitti(_ op: NSPrintOperation, basarili: Bool, bilgi: UnsafeMutableRawPointer?) {
        // Basım oturumu tamamen kapansın; yoksa ardından açılan pencere de kapanıyor
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [self] in basildi?.resume(returning: basarili); basildi = nil }
    }

    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        // Resimler ve yazı tipleri yerleşsin
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [self] in yuklendi?.resume(); yuklendi = nil }
    }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { yuklendi?.resume(throwing: e); yuklendi = nil }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) {
        yuklendi?.resume(throwing: e); yuklendi = nil
    }
}

func hataAciklamasi(_ e: Error) -> String {
    if case CeviriHatasi.yazdirilamadi(let m) = e { return m }
    return hataMetni(e)
}

/// "Dilekçe.udf" → "Dilekçe.pdf" (aynı klasör). Klasöre yazılamıyorsa İndirilenler.
func varsayilanCikti(_ udf: URL) -> URL {
    let ad = udf.deletingPathExtension().lastPathComponent + ".pdf"
    let klasor = udf.deletingLastPathComponent()
    if FileManager.default.isWritableFile(atPath: klasor.path) { return klasor.appendingPathComponent(ad) }
    return FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0].appendingPathComponent(ad)
}

/// Aynı adlı PDF varsa sorar: değiştir / yeni adla kaydet / atla.
func ciktiYolu(_ udf: URL) -> URL? {
    let hedef = varsayilanCikti(udf)
    guard FileManager.default.fileExists(atPath: hedef.path) else { return hedef }
    switch uyari("\"\(hedef.lastPathComponent)\" zaten var",
                 "Aynı klasörde bu adla bir PDF bulunuyor. Ne yapılsın?",
                 ["Değiştir", "Yeni adla kaydet", "Atla"]) {
    case 0: return hedef
    case 1:
        let kok = hedef.deletingPathExtension().lastPathComponent
        var n = 2, yeni = hedef
        repeat { yeni = hedef.deletingLastPathComponent().appendingPathComponent("\(kok) \(n).pdf"); n += 1 }
        while FileManager.default.fileExists(atPath: yeni.path)
        return yeni
    default: return nil
    }
}

func sayfaYazisi(_ n: Int) -> String { "\(n) sayfa" }

// MARK: - Uygulama

@MainActor
final class Delegate: NSObject, NSApplicationDelegate {
    let cevirici = Cevirici()
    var bekleyen: [URL] = []
    var calisiyor = false
    var dosyaGeldi = false

    func applicationWillFinishLaunching(_ n: Notification) {
        NSApp.servicesProvider = self
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        NSUpdateDynamicServices()
        // Dosya (sürükle-bırak, Birlikte Aç, Hizmetler) gelmediyse dosya seçtir
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [self] in
            guard !dosyaGeldi else { return }
            if guncellemeVarsaSor() { return }
            yenilikleriGoster()
            dosyaSec()
        }
    }

    func application(_ app: NSApplication, open urls: [URL]) { ekle(urls) }

    /// Finder → Hizmetler → "UDF'yi PDF'e Çevir"
    @objc func pdfeCevir(_ pano: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        let urls = pano.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        ekle(urls)
    }

    func yenilikleriGoster() {
        let ud = UserDefaults.standard
        defer { ud.set(SURUM, forKey: "gorulenSurum") }
        let gorulen = ud.integer(forKey: "gorulenSurum")
        guard gorulen > 0, gorulen < SURUM, let y = YENILIKLER[SURUM] else { return }
        _ = uyari("Yenilikler — v\(SURUM)", y.map { "• " + $0 }.joined(separator: "\n"))
    }

    func dosyaSec() {
        let p = NSOpenPanel()
        p.title = "PDF'e çevrilecek UDF evrakını seçin"
        p.message = "Birden çok evrak seçebilirsiniz. PDF'ler evrakın yanına aynı adla kaydedilir."
        p.prompt = "PDF'e Çevir"
        p.allowsMultipleSelection = true
        p.canChooseDirectories = false
        p.allowedContentTypes = [.init(filenameExtension: "udf") ?? .data]
        NSApp.activate(ignoringOtherApps: true)
        guard p.runModal() == .OK, !p.urls.isEmpty else { NSApp.terminate(nil); return }
        ekle(p.urls)
    }

    func ekle(_ urls: [URL]) {
        let udfler = urls.filter { $0.pathExtension.lowercased() == "udf" }
        dosyaGeldi = true
        if udfler.isEmpty {
            if !urls.isEmpty { _ = uyari("UDF dosyası değil", "Yalnızca UYAP .udf evrakı PDF'e çevrilebilir.") }
            if !calisiyor { NSApp.terminate(nil) }
            return
        }
        bekleyen += udfler
        if !calisiyor { calisiyor = true; Task { await isle() } }
    }

    func isle() async {
        var olanlar: [(URL, Int)] = [], hatalar: [String] = []
        while !bekleyen.isEmpty {
            let udf = bekleyen.removeFirst()
            guard let hedef = ciktiYolu(udf) else { continue }
            do { olanlar.append((hedef, try await cevirici.cevir(udf, hedef))) }
            catch { hatalar.append("\(udf.lastPathComponent): \(hataAciklamasi(error))") }
        }
        calisiyor = false
        sonucuGoster(olanlar, hatalar)
        NSApp.terminate(nil)
    }

    func sonucuGoster(_ olanlar: [(URL, Int)], _ hatalar: [String]) {
        var metin = ""
        if !hatalar.isEmpty { metin = "Çevrilemeyenler:\n" + hatalar.map { "• " + $0 }.joined(separator: "\n") }
        if olanlar.isEmpty {
            if !hatalar.isEmpty { _ = uyari("PDF oluşturulamadı", metin) }
            return
        }
        if olanlar.count == 1, let (pdf, n) = olanlar.first {
            let ust = "\(pdf.lastPathComponent) hazır (\(sayfaYazisi(n)))"
            metin = "Kaydedildiği yer: \(pdf.deletingLastPathComponent().path)" + (metin.isEmpty ? "" : "\n\n" + metin)
            switch uyari(ust, metin, ["Aç", "Finder'da Göster", "Tamam"]) {
            case 0: NSWorkspace.shared.open(pdf)
            case 1: NSWorkspace.shared.activateFileViewerSelecting([pdf])
            default: break
            }
            return
        }
        let liste = olanlar.map { "• \($0.0.lastPathComponent) (\(sayfaYazisi($0.1)))" }.joined(separator: "\n")
        metin = liste + (metin.isEmpty ? "" : "\n\n" + metin)
        if uyari("\(olanlar.count) PDF hazır", metin, ["Finder'da Göster", "Tamam"]) == 0 {
            NSWorkspace.shared.activateFileViewerSelecting(olanlar.map { $0.0 })
        }
    }
}

// MARK: - Komut satırı:  udftopdf <dosya.udf>... [--cikti <dosya.pdf>]

@MainActor
func komutSatiri(_ arg: [String]) async -> Int32 {
    var dosyalar: [URL] = [], cikti: URL?
    var i = 0
    while i < arg.count {
        if arg[i] == "--cikti", i + 1 < arg.count { cikti = URL(fileURLWithPath: arg[i + 1]); i += 2; continue }
        dosyalar.append(URL(fileURLWithPath: arg[i])); i += 1
    }
    if cikti != nil, dosyalar.count != 1 { fputs("--cikti yalnızca tek dosyayla kullanılır\n", stderr); return 2 }
    let c = Cevirici()
    var kod: Int32 = 0
    for udf in dosyalar {
        let hedef = cikti ?? varsayilanCikti(udf)
        do { print("\(hedef.path)\t\(try await c.cevir(udf, hedef)) sayfa") }
        catch { fputs("\(udf.path): \(hataAciklamasi(error))\n", stderr); kod = 1 }
    }
    return kod
}

let argumanlar = CommandLine.arguments.dropFirst().filter { !$0.hasPrefix("-psn_") && !$0.hasPrefix("-NS") && !$0.hasPrefix("-Apple") }
let app = NSApplication.shared
if !argumanlar.isEmpty {
    app.setActivationPolicy(.prohibited)
    Task { @MainActor in exit(await komutSatiri(Array(argumanlar))) }
    app.run()
} else {
    let delegate = MainActor.assumeIsolated { Delegate() }
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
