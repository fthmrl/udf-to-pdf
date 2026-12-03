<p align="center"><img src="simge.png" width="128" alt="UDF to PDF simgesi"></p>

<h1 align="center">UDF to PDF</h1>

<p align="center"><b>Avukatlar için macOS'te UYAP .udf evrakını biçimiyle, sayfa sınırı olmadan PDF'e çeviren, ücretsiz ve açık kaynak uygulama.</b></p>

---

## Neden?

UYAP Doküman Editörü'nde yazılan dilekçeyi ya da UYAP'tan indirilen kararı e-postayla göndermek, müvekkile iletmek ya da arşivlemek için çoğu zaman PDF gerekir. Mac'te bunun için kullanılan "PDF yazıcısı" programlarının ücretsiz sürümleri **10 sayfadan sonrasını kesiyor**; tamamı için ücretli üyelik istiyor.

**UDF to PDF** bunu düzeltir: evrakı seçersiniz, aynı klasörde aynı adla PDF'i oluşur. Sayfa sınırı, filigran, üyelik yoktur.

## Özellikler

- **Sayfa sınırı yok** — 50 sayfalık dilekçe de 50 sayfa PDF olur.
- **Biçimiyle** — antet, kalın, italik, altı çizili, yazı boyutu, hizalama, girintiler, sekmeler, tablolar ve evrakın kendi kenar boşlukları korunur; sayfa A4'tür.
- **UYAP şablonlu evraklar** — takip, haciz, tebligat talebi gibi formlarda alan adları yerine asıl bilgiler basılır.
- **Metni seçilebilir PDF** — PDF'te arama yapabilir, metni kopyalayabilirsiniz.
- **Üç kolay yol**
  - Uygulamayı açın, evrakı (birden çok da olabilir) seçin.
  - `.udf` dosyalarını Dock'taki ya da Programlar'daki simgenin üzerine bırakın.
  - Finder'da evraka **sağ tıklayın → Hizmetler → UDF'yi PDF'e Çevir**.
- **PDF evrakın yanına kaydedilir** — `Dilekçe.udf` → `Dilekçe.pdf`. Aynı adla PDF varsa üzerine yazmadan önce sorar.
- **Çift tıklama değişmez** — evrak yine UYAP Doküman Editörü'nde açılır.
- **UYAP Editörü kurulu olmasa da çalışır.**
- **Kendiliğinden güncellenir** — yeni sürüm çıkınca açılışta sorar, "Yükle" derseniz kendini günceller; yenilikleri bir kez gösterir.

## Gizlilik ve güvenlik

- **Açık kaynaktır.** Programın bütün kodu bu sayfadadır; herkes inceleyebilir.
- **Belgeleriniz bilgisayarınızdan çıkmaz.** Çeviri tamamen bu Mac'te yapılır; hiçbir belge, içerik ya da kişisel bilgi başka bir yere gönderilmez.
- **İnternete tek bir amaçla bağlanır:** açılışta bu sayfadaki son sürüm numarasını okumak. Bu sırada hiçbir veri gönderilmez; internet yoksa program normal şekilde çalışır.
- Asıl `.udf` dosyasına dokunmaz; yalnızca okur.
- Kayıt, hesap, reklam, kullanım istatistiği yoktur.

## Kurulum

> Gereksinim: **Apple Silicon (M1, M2, M3, M4…) işlemcili Mac**, macOS 12 veya üzeri.

Üç yoldan birini seçin. Kutuların sağ üstündeki kopyala düğmesiyle tek tıkla kopyalayabilirsiniz.

### 1. Terminal ile (en hızlısı)

**Terminal** uygulamasını açın (Spotlight'ta "Terminal" yazın), aşağıdaki satırı yapıştırıp Enter'a basın:

```bash
curl -fsSL https://github.com/fthmrl/udf-to-pdf/releases/latest/download/UdfToPdf.zip -o /tmp/UdfToPdf.zip && ditto -x -k /tmp/UdfToPdf.zip /Applications && xattr -dr com.apple.quarantine "/Applications/UDF to PDF.app" && /System/Library/CoreServices/pbs -update && echo "UDF to PDF kuruldu."
```

Bu satır son sürümü indirir, **Programlar** klasörüne koyar, macOS'in "geliştirici doğrulanamadı" uyarısını baştan kaldırır ve sağ tık menüsündeki hizmeti tanıtır.

### 2. Claude ile

Mac'inizde [Claude](https://claude.ai/download) (Claude Code) varsa, aşağıdaki metni kopyalayıp Claude'a yapıştırın:

```text
GitHub'daki fthmrl/udf-to-pdf uygulamasını bu Mac'e kur: https://github.com/fthmrl/udf-to-pdf/releases/latest/download/UdfToPdf.zip dosyasını indir, /Applications klasörüne aç, "UDF to PDF.app" üzerindeki karantina işaretini kaldır ve Finder'ın Hizmetler menüsünü yenilemek için /System/Library/CoreServices/pbs -update komutunu çalıştır.
```

### 3. Elle

1. Sağdaki **Releases** bölümünden son sürümün `UdfToPdf-vN.zip` dosyasını indirin.
2. Zip'e çift tıklayın, çıkan **UDF to PDF** uygulamasını **Programlar** klasörüne sürükleyin.
3. İlk açılışta macOS "geliştiricisi doğrulanamadı" uyarısı verir (program App Store'dan gelmediği için). Uyarıyı kapatın, **Sistem Ayarları → Gizlilik ve Güvenlik**'te en altta **Yine de Aç**'a basın. Bu yalnızca bir kez gerekir.

### Sağ tık menüsünde görünmüyorsa

Uygulamayı bir kez açıp kapatın. Hâlâ görünmüyorsa **Sistem Ayarları → Klavye → Klavye Kestirmeleri → Hizmetler → Dosyalar ve Klasörler** altında **UDF'yi PDF'e Çevir**'in işaretli olduğundan emin olun.

## Bilinen sınırlar

- UYAP Doküman Editörü'nün her sayfada tekrarladığı üst bilgi ve sayfa numarası basılmaz; sayfa sonları Editör'dekinden biraz farklı düşebilir.
- E-imzalı paketlerin içi açılamazsa kısa bir açıklama görünür; bu evrakları UYAP Doküman Editörü ile açıp oradan yazdırın.
- Intel işlemcili Mac'ler desteklenmiyor.

## Nasıl çalışır?

`.udf` aslında bir zip paketidir; içindeki `content.xml` evrakın metnini ve biçimini tutar. Uygulama bu dosyayı okuyup evrakı bir web sayfası olarak çizer, macOS'in kendi baskı altyapısıyla A4 sayfalara bölerek PDF'e kaydeder. Kaynak kod: [`udf.swift`](udf.swift) (dönüştürücü; [UDF Viewer](https://github.com/fthmrl/udf-viewer) ile aynı kurallar), [`main.swift`](main.swift) (uygulama, PDF'e çevirme ve güncelleme).

Komut satırından da kullanılabilir:

```bash
"/Applications/UDF to PDF.app/Contents/MacOS/udftopdf" "Dilekçe.udf" --cikti "Dilekçe.pdf"
```

Kendiniz derlemek isterseniz Xcode gerekmez, Komut Satırı Araçları yeterlidir: `YALNIZ_KUR=1 ./yayimla.sh 1`

Kardeş projeler: [UDF Viewer](https://github.com/fthmrl/udf-viewer) — `.udf` evrakını boşluk tuşuyla (Hızlı Bakış) gösterir · [TIFF Viewer](https://github.com/fthmrl/tiff-viewer) — UYAP/EBYS'nin eski tip TIFF belgelerini Önizleme'de açar.

## Görüş, öneri ve hata bildirimi

Programın gelişmesine katkınız çok değerli. Bir isteğiniz, öneriniz ya da karşılaştığınız bir sorun varsa:

👉 **[Öneri / istek gönderin ya da hata bildirin](https://github.com/fthmrl/udf-to-pdf/issues/new/choose)**

Gönderilenleri **[Issues](https://github.com/fthmrl/udf-to-pdf/issues)** sekmesinde görebilir, başkalarının isteklerine 👍 ile destek verebilirsiniz. Bildirim göndermek için ücretsiz bir GitHub hesabı gerekir.

> ⚠️ Bu sayfa herkese açıktır; lütfen müvekkil belgesi, dosya numarası ya da kişisel bilgi paylaşmayın.

## Lisans

MIT — özgürce kullanabilir, paylaşabilir ve değiştirebilirsiniz. Ayrıntılar [`LICENSE`](LICENSE) dosyasında.

---

<p align="center">Av. Fatih MERAL · Meral Avukatlık Bürosu</p>
