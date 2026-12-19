# PardusBackup

## Projenin Amacı

Pardus işletim sistemi için Bash kullanılarak
geliştirilen bir yedekleme ve geri yükleme aracıdır.

Planlanan temel özellikler tamamlanmıştır. Ubuntu WSL ve Pardus 25.1 XFCE ortamlarında otomatik testler başarıyla çalıştırılmıştır.

## Ders Bilgileri

- Ders: BLM0365 Linux Araçları ve Kabuk Programlama
- Dönem: 2026–2027 Güz
- Proje konusu: 3.3. Yedekleme ve Geri Yükleme Aracı
- Ad Soyad: Rima Farah Eleuch

## Proje Tanıtım Videosu

PardusBackup projesinin Pardus işletim sistemi üzerinde kurulumu ve kullanımı, CLI, GUI ve TUI arayüzleri ile birlikte aşağıdaki videoda tanıtılmaktadır.

[YouTube – PardusBackup Proje Tanıtım Videosu](https://youtu.be/2EZMplMgLTA)

## Özellikler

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

## Kurulum ve İlk Kullanım

Pardus veya Ubuntu üzerinde gerekli paketleri kurun:

```bash
sudo apt update
sudo apt install git bash coreutils findutils grep tar gzip gawk zenity whiptail cron shellcheck
```

Depoya erişim yetkiniz varsa:

```bash
git clone https://github.com/Rima2002/PardusBackup.git
cd PardusBackup
chmod +x yedek.sh test.sh
./yedek.sh --help
```

Grafik arayüzü için grafik oturumu, otomatik raporlama için çalışan Cron servisi gerekir.

```bash
sudo systemctl enable --now cron
```

### Yapılandırma

`config.conf` dosyasında aşağıdaki varsayılan ayarlar bulunur:

| Ayar | Varsayılan değer | Açıklama |
|---|---|---|
| `YEDEK_SAYISI` | `3` | Saklanacak yedek sayısı |
| `YEDEK_DIZINI` | `yedekler` | Arşiv dizini |
| `LOG_DIZINI` | `loglar` | İşlem ve hata kayıtları |
| `RAPOR_DIZINI` | `raporlar` | Rapor dizini |

Yedek saklama sınırı tüm kaynaklar için ortaktır. Ayar dosyası Bash tarafından okunur; yalnızca güvenilir ayar dosyaları ve arşivler kullanılmalıdır. Geri yükleme için üst dizini mevcut olan yeni bir hedef seçin. Örneğin `geri_yuklenen/deneme` hedefi için önce `mkdir -p geri_yuklenen` çalıştırın. Uygulama `deneme` dizinini kendisi oluşturur.

### Örnek kullanım

```bash
mkdir -p test_verileri/ornek
printf 'Deneme\n' > test_verileri/ornek/not.txt
./yedek.sh --yedek-al test_verileri/ornek
./yedek.sh --listele
```

Listelenen arşivlerden birinin yolunu kullanarak `--icerik` ve `--geri-yukle` işlemleri yapılabilir.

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
Geri yüklenen dosyalar `diff` komutuyla karşılaştırılmıştır.
Cron yönetimi testlerinde gerçek görevlerin korunması
amacıyla deneme crontab tablosu kullanılmıştır.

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

Betik yolunda yalnızca İngilizce harfler, rakamlar ve `_`, `.`, `/`, `-` karakterleri kullanılabilir. Boşluk veya Türkçe karakter içeren yolları Cron kaydı için kullanmayın.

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
- Otomatik oluşturulan raporlar `raporlar/` dizinine kaydedilir.
- İşlem sonuçları log dosyalarına yazılır.

Cron görevleri, `PardusBackup:rapor` işaretiyle diğer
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
değişmediği `diff` komutuyla doğrulanmıştır.

## Teknik Gereksinimler ve Kod Konumları

Satırlar, dosyaların ilk satırı 1 kabul edilerek boş satırlar dahil sayılmıştır.

| No | Teknik koşul | Dosya ve satırlar | Uygulama |
|---|---|---|---|
| 1 | Bash fonksiyonları | `yedek.sh` 104–166, 168–240, 288–323 | `yedek_al` arşivi oluşturur, `rapor_olustur` boyutları hesaplar, `geri_yukle` arşivi yeni bir dizine açar. |
| 2 | Koşul ve seçim | `yedek.sh` 129–135, 855–930, 933–958 | `if` kaynak ve hedef yollarını denetler. `case` komutu ve arayüzü seçer. |
| 3 | Döngüler | `yedek.sh` 195–211, 377–391, 598–622, 763–780 | `for` yedekleri tarar ve sınırı aşanları siler. `while` menüyü yeniden gösterir. |
| 4 | Bash dizileri | `yedek.sh` 242–260, 360–377 | `arsivler` dizisi dosya adlarını tutar. Eleman sayısı saklama sınırıyla karşılaştırılır. |
| 5 | Üç komutlu boru hattı | `yedek.sh` 345–354 | `find` dosyaları bulur, `grep -zE` yedek adlarını filtreler, `sort -z` sonuçları sıralar. |
| 6 | Düzenli ifadeler ve metin işleme | `yedek.sh` 350, 417–420, 445–450 | `grep` tarihli arşiv adlarını seçer. Bash betik yolunu doğrular. `awk` işaretli Cron görevini diğerlerinden ayırır. |
| 7 | Yapılandırma dosyası | `config.conf` 5, 8–10 ve `yedek.sh` 10–20, 325–331 | Betik saklama sınırını ve üç dizini ayar dosyasından okur, sınırı doğrular. |
| 8 | Tarihli günlükler ve yönlendirme | `yedek.sh` 39–93 | `2>` hata çıktısını geçici dosyaya alır. `>>` ve `2>>` tarihli kayıtları işlem ve hata günlüklerine ekler. |
| 9 | Cron yönetimi | `yedek.sh` 395–496 | `crontab -l` ile mevcut görevler okunur. `case` ile günlük rapor görevi eklenir, listelenir veya kaldırılır. |
| 10 | Hata yönetimi ve çıkış kodları | `yedek.sh` 13–16, 23–37, 62–68, 93, 264–272, 405–424, 521–525, 934–946 | Betik bağımlılıkları, izinleri, saat ve dakika değerlerini ve parametre sayısını kontrol eder. Çağırana işlemin çıkış kodunu döndürür. |

### Arayüzler ve ortak işlem akışı

| Arayüz | Başlatma | Kod konumu |
|---|---|---|
| Komut satırı (CLI) | `./yedek.sh --cli --listele` | `yedek.sh` 950–957 |
| Zenity (GUI) | `./yedek.sh --gui` | `yedek.sh` 563–697, 934–940 |
| Whiptail (TUI) | `./yedek.sh --tui` | `yedek.sh` 699–846, 942–948 |

Üç arayüz de işlemleri `loglu_calistir` üzerinden yürütür (`yedek.sh` 566, 704, 952). Bu fonksiyon 62. satırda `komutlari_calistir` fonksiyonunu çağırır. Böylece aynı yedekleme, geri yükleme ve raporlama kodu üç arayüzde de çalışır.

### Yedekleme ve geri yükleme işlevleri

| İşlev | `yedek.sh` satırları | Açıklama |
|---|---|---|
| Tarihli, sıkıştırılmış yedek | 140–155 | Betik zaman damgası ekler ve `tar -czf` ile arşiv oluşturur. |
| Otomatik temizleme | 155–158, 333–393 | Yeni yedekten sonra saklama sınırını aşan en eski arşivleri siler. |
| Listeleme ve içerik | 242–260, 274–286 | Arşivleri listeler ve `tar -tzf` ile seçilen arşivin içeriğini gösterir. |
| Geri yükleme | 288–323 | Arşivi kontrol eder ve mevcut bir hedefin üzerine yazmayı reddeder. |
| Raporlama | 168–240 | Dosya adlarını, boyutları, toplamları ve `df` ile ölçülen boş alanı raporlar. |

`test.sh` geçici bir çalışma dizini hazırlar (9–31). Testler yedekleme ve raporlamayı (47–164), günlükleri ve bağımlılıkları (165–228), geçici bir Cron tablosuyla görev yönetimini (229–335), CLI ve temizleme işlemlerini (336–407) kapsar.

## Otomatik Testler

Programın temel işlevlerini doğrulamak için
`test.sh` isimli otomatik test betiği geliştirilmiştir.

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

Ubuntu WSL ve Pardus 25.1 XFCE ortamlarında 20 testin tamamı başarılı olmuştur.

Testler geçici bir dizinde gerçekleştirilir.
Mevcut proje yedekleri testlerden etkilenmez.

## Pardus Uyumluluk Testleri

19 Aralık 2026 tarihinde Pardus 25.1 XFCE üzerinde yapılan doğrulamalarda:

- CLI ile yedek alma, listeleme, içerik görüntüleme ve geri yükleme başarılı oldu.
- CLI ve TUI ile geri yüklenen dosyaların kaynakla aynı olduğu `diff -r` ile doğrulandı.
- Dördüncü yedek oluşturulduğunda en eski yedek silindi ve toplam üç yedek korundu.
- Türkçe yerel ayarda Cron dosya yolu doğrulamasında karşılaşılan düzenli ifade uyumsuzluğu, ASCII karakterlerin açıkça belirtilmesiyle giderildi.
- Düzeltme sonrasında Cron görevi 16.46 için eklendi; rapor 16:46:01'de otomatik oluşturuldu ve test görevi kaldırıldı.

| Ortam | Otomatik test sonucu |
|---|---|
| Ubuntu WSL | 20/20 başarılı |
| Pardus 25.1 XFCE | 20/20 başarılı |

## Ekran Görüntüleri

### CLI yardım menüsü

![CLI yardım menüsü](ekran_goruntuleri/cli.png)

### Zenity grafik arayüzü

![Zenity grafik arayüzü](ekran_goruntuleri/gui.png)

### Whiptail terminal arayüzü

![Whiptail terminal arayüzü](ekran_goruntuleri/tui.png)

### Yedekleme ve listeleme

![Yedekleme ve listeleme](ekran_goruntuleri/yedekleme.png)

### Geri yükleme ve dosya karşılaştırma

![Geri yükleme ve dosya karşılaştırma](ekran_goruntuleri/geri_yukleme.png)

### Otomatik yedek temizleme

![Otomatik yedek temizleme](ekran_goruntuleri/temizleme.png)

### Yedekleme raporu

![Yedekleme raporu](ekran_goruntuleri/rapor.png)

### Kalan disk alanı ve yedek saklama sınırı

Pardus'ta `./yedek.sh --rapor` komutu üç yedeğin toplam boyutunu 681 bayt, kalan disk alanını 21G ve saklama sınırını 3 olarak gösterdi.

![Disk alanı ve yedek boyutları](ekran_goruntuleri/11_disk_raporu.png)

### Cron ile otomatik rapor

![Cron ile otomatik rapor](ekran_goruntuleri/cron.png)

### Tarihli işlem ve hata kayıtları

Saat 16:25:57'de Cron görevi eklenirken dosya yolu hatası kaydedildi (çıkış kodu 1). Düzeltmeden sonra görev 16:44:52'de eklendi, rapor 16:46:01'de oluşturuldu ve görev 16:48:37'de kaldırıldı. Bu üç işlem de 0 çıkış koduyla tamamlandı.

![Pardus üzerinde işlem ve hata günlükleri](ekran_goruntuleri/12_log_kayitlari.png)

### Pardus otomatik test sonuçları

![Pardus otomatik test sonuçları](ekran_goruntuleri/pardus_test.png)

### WSL otomatik test sonuçları

![WSL otomatik test sonuçları](ekran_goruntuleri/wsl_test.png)
