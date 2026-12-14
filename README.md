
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
- [ ] CLI komut satırı arayüzü
- [ ] Zenity grafik arayüzü
- [ ] Whiptail terminal arayüzü
- [ ] Cron ile zamanlama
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


Ubuntu WSL ortamında 13 testin tamamı başarılı olmuştur.

Testler geçici bir dizinde gerçekleştirilir.
Mevcut proje yedekleri testlerden etkilenmez.

Pardus uyumluluk testleri henüz yapılmamıştır.

