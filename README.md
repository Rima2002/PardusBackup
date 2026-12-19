
# PardusBackup

## Projenin Amacı

Pardus işletim sistemi için Bash kullanılarak
geliştirilen bir yedekleme ve geri yükleme aracıdır.

## Ders Bilgileri

- Ders: BLM0365 Linux Araçları ve Kabuk Programlama
- Dönem: 2026-2027 Güz
- Proje konusu: 3.3. Yedekleme ve Geri Yükleme Aracı

## Planlanan Özellikler

- [x] Tarihli ve sıkıştırılmış yedek alma
- [x] Eski yedekleri otomatik temizleme
- [x] Yedek içeriğini listeleme
- [x] Yedekten geri yükleme
- [x] Rapor oluşturma ve kalan disk alanını gösterme
- [x] CLI komut satırı arayüzü
- [x] Zenity grafik arayüzü
- [x] Whiptail terminal arayüzü
- [x] Cron ile otomatik rapor zamanlama
- [x] Log ve hata kontrolü

## Geliştirme Ortamı

- Ubuntu WSL
- Visual Studio Code
- Bash
- Git ve GitHub

Hedef işletim sistemi: Pardus 25.1 XFCE.

## Proje Durumu

Geliştirme aşamasındadır.

## Yedekleme Raporu Oluşturma

Rapor oluşturmak için aşağıdaki komut kullanılır:

```bash
./yedek.sh --rapor
```

Rapor içeriğinde aşağıdaki bilgiler bulunur:

- Raporun oluşturulma tarihi ve saati
- Mevcut yedek dosyaları
- Yedek dosyalarının boyutları
- Toplam yedek sayısı
- Toplam yedek boyutu
- Kalan disk alanı
- Yedek saklama sınırı

Oluşturulan raporlar tarih ve saat bilgisiyle birlikte
`raporlar/` dizinine metin dosyası olarak kaydedilir.

Yedek klasörü boş olsa bile rapor oluşturulabilir.

## Log Kayıtları ve Hata Kontrolü

Program, gerçekleştirilen işlemleri tarih, saat,
işlem adı ve çıkış kodu bilgileriyle kaydeder.

Log dosyaları `loglar/` dizininde otomatik olarak oluşturulur.

- `islemler.log`: Başarılı ve başarısız işlem kayıtları.
- `hatalar.log`: Hatalı işlemler ve hata mesajları.

İşlem kayıtları `>>`, hata kayıtları ise `2>>`
yönlendirme operatörleri kullanılarak dosyalara eklenir.

İşlem kayıtlarını görüntülemek için:

```bash
cat loglar/islemler.log
```

Hata kayıtlarını görüntülemek için:

```bash
cat loglar/hatalar.log
```

### Bağımlılık Kontrolü

Program, gerekli temel sistem komutlarının mevcut olup
olmadığını `command -v` ile kontrol eder.

Eksik bağımlılık tespit edildiğinde kullanıcıya hata
mesajı gösterilir ve işlem başarısız çıkış koduyla sonlandırılır.

## Cron ile Otomatik Zamanlama

PardusBackup, Cron kullanarak belirlenen saat ve dakikada
otomatik yedekleme raporu oluşturabilir.

### Cron Görevi Ekleme

Her gün saat 09.00'da rapor oluşturmak için:

```bash
./yedek.sh --cron-ekle 0 9
```

İlk parametre dakikayı (0-59), ikinci parametre
saati (0-23) belirtir.

### Cron Görevlerini Listeleme

```bash
./yedek.sh --cron-listele
```

### Cron Görevini Kaldırma

```bash
./yedek.sh --cron-kaldir
```

### Zamanlama Özellikleri

- Saat ve dakika değerleri kontrol edilir.
- Tekrar eden PardusBackup görevleri önlenir.
- Mevcut görev yeniden eklenirse güncellenir.
- Kullanıcının diğer Cron görevleri korunur.
- Otomatik oluşturulan raporlar raporlar/ dizinine kaydedilir.
- İşlem sonuçları log dosyalarına yazılır.

Cron görevleri, PardusBackup:rapor işaretiyle diğer
görevlerden ayrılır.

Cron servisinin çalışıyor olması gerekmektedir.
WSL ortamı kapalıyken otomatik görevlerin çalışması
garanti edilmez.

### Gerçek Cron Testi

15 Aralık 2026 tarihinde Ubuntu WSL ortamında yapılan
testte saat 11.49 için zamanlanan rapor, 11:49:01'de
başarıyla oluşturulmuştur.

İşlem logunda çıkış kodu 0 olarak kaydedilmiş ve test
görevi kaldırıldıktan sonra mevcut Cron tablosunun
değişmediği diff komutuyla doğrulanmıştır.

## Komut Satırı Arayüzü (CLI)

CLI modu, grafiksel pencere açmadan terminal üzerinden
yedekleme işlemlerinin gerçekleştirilmesini sağlar.

| Komut | Açıklama |
|---|---|
| `./yedek.sh --help` | Yardım menüsünü gösterir. |
| `./yedek.sh --cli --yedek-al KLASOR` | Sıkıştırılmış yedek oluşturur. |
| `./yedek.sh --cli --listele` | Mevcut yedekleri listeler. |
| `./yedek.sh --cli --icerik ARSIV` | Arşiv içeriğini gösterir. |
| `./yedek.sh --cli --geri-yukle ARSIV HEDEF` | Yedeği geri yükler. |
| `./yedek.sh --cli --temizle` | Saklama sınırını aşan eski yedekleri temizler. |
| `./yedek.sh --cli --rapor` | Yedekleme raporu oluşturur. |
| `./yedek.sh --cli --cron-ekle 30 9` | Her gün 09.30'da rapor oluşturulmasını planlar. |
| `./yedek.sh --cli --cron-listele` | Zamanlanmış görevi gösterir. |
| `./yedek.sh --cli --cron-kaldir` | Zamanlanmış rapor görevini kaldırır. |

Başarılı işlemlerde 0, hatalı komut ve işlemlerde
sıfırdan farklı çıkış kodu döndürülür.

`--cli` parametresinin kullanılması isteğe bağlıdır.

## Grafiksel Kullanıcı Arayüzü (GUI)

PardusBackup, Zenity kullanarak grafiksel kullanıcı
arayüzü sunmaktadır.

Gerekli bağımlılık:

```bash
sudo apt install zenity
```

GUI modunu başlatmak için:

```bash
./yedek.sh --gui
```

Kullanıcı, ana menüden aşağıdaki işlemleri yapabilir:

- Tarihli ve sıkıştırılmış yedek oluşturma
- Mevcut yedekleri listeleme
- Arşiv içeriğini görüntüleme
- Yedeği geri yükleme
- Eski yedekleri temizleme
- Yedekleme raporu oluşturma
- Otomatik rapor görevini ekleme, listeleme ve kaldırma

GUI ve CLI aynı temel Bash fonksiyonlarını kullanır.
İşlem sonuçları ve hata mesajları grafiksel pencerelerde
görüntülenir.

### Manuel GUI Testleri

| Test | Sonuç |
|---|---|
| Ana menünün açılması | Başarılı |
| Yedek oluşturma | Başarılı |
| Yedek listeleme | Başarılı |
| Arşiv içeriğini görüntüleme | Başarılı |
| Geri yükleme ve dosya karşılaştırma | Başarılı |
| Eski yedekleri temizleme | Başarılı |
| Rapor oluşturma | Başarılı |
| Cron görevi ekleme | Başarılı |
| Cron görevi listeleme | Başarılı |
| Cron görevi kaldırma ve diğer görevi koruma | Başarılı |

GUI testleri Ubuntu WSL ortamında gerçekleştirilmiştir.
Cron arayüz testlerinde gerçek görevleri korumak amacıyla
deneme crontab tablosu kullanılmıştır.

## Terminal Kullanıcı Arayüzü (TUI)

PardusBackup, Whiptail kullanarak terminal içerisinde
menü tabanlı bir kullanıcı arayüzü sunmaktadır.

Gerekli bağımlılığın kurulumu:

```bash
sudo apt install whiptail
```

TUI modunu başlatmak için:

```bash
./yedek.sh --tui
```

### Klavye Kontrolleri

| Tuş | İşlev |
|---|---|
| Yukarı ve aşağı yön tuşları | Menüde gezinme |
| Enter | Seçimi onaylama |
| Tab | Düğmeler arasında geçiş |
| Esc | İptal etme |

TUI, GUI ve CLI arayüzleri aynı temel Bash
fonksiyonlarını kullanmaktadır.

### Manuel TUI Testleri

| Test | Sonuç |
|---|---|
| Ana menünün açılması | Başarılı |
| Yedek oluşturma | Başarılı |
| Yedek listeleme | Başarılı |
| Arşiv içeriğini görüntüleme | Başarılı |
| Geri yükleme ve dosya karşılaştırma | Başarılı |
| Otomatik yedek temizleme | Başarılı |
| Rapor oluşturma | Başarılı |
| Cron görevi ekleme | Başarılı |
| Cron görevi listeleme | Başarılı |
| Cron görevi kaldırma | Başarılı |
| Diğer Cron görevlerini koruma | Başarılı |

Testler Ubuntu WSL ortamında gerçekleştirilmiştir.
Geri yüklenen dosyalar diff komutuyla karşılaştırılmıştır.
Cron yönetimi testlerinde gerçek görevlerin korunması
amacıyla deneme crontab tablosu kullanılmıştır.

## Otomatik Testler

Programın temel işlevlerini doğrulamak için
test.sh isimli otomatik test betiği geliştirilmiştir.

Testleri çalıştırmak için:

```bash
chmod +x test.sh
./test.sh
```

### Test Sonuçları

| Test | Sonuç |
|---|---|
| Yedek alma | Başarılı |
| Yedek listeleme | Başarılı |
| Arşiv içeriğini gösterme | Başarılı |
| Geri yükleme | Başarılı |
| Dosya içeriklerini karşılaştırma | Başarılı |
| Otomatik temizleme | Başarılı |
| Hatalı kaynak kontrolü | Başarılı |
| Mevcut hedef klasörün korunması | Başarılı |
| Dolu yedek klasörünün raporlanması | Başarılı |
| Boş yedek klasörünün raporlanması | Başarılı |
| Başarılı işlem logu | Başarılı |
| Hatalı işlem logu | Başarılı |
| Eksik bağımlılık kontrolü | Başarılı |
| Cron görevi ekleme ve listeleme | Başarılı |
| Cron görevi güncelleme | Başarılı |
| Geçersiz Cron parametreleri | Başarılı |
| Cron kaldırma ve mevcut görevleri koruma | Başarılı |
| CLI modu ve yardım menüsü | Başarılı |
| Geçersiz CLI parametrelerinin kontrolü | Başarılı |
| Manuel yedek temizleme ve ilgisiz arşivlerin korunması | Başarılı |

Ubuntu WSL ortamında 20 testin tamamı başarılı olmuştur.

Testler geçici bir dizinde gerçekleştirilir.
Mevcut proje yedekleri testlerden etkilenmez.

Pardus uyumluluk testleri henüz yapılmamıştır.

