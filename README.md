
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
- [ ] Rapor oluşturma
- [ ] CLI komut satırı arayüzü
- [ ] Zenity grafik arayüzü
- [ ] Whiptail terminal arayüzü
- [ ] Cron ile zamanlama
- [ ] Log ve hata kontrolü

## Geliştirme Ortamı

- Ubuntu WSL
- Visual Studio Code
- Bash
- Git ve GitHub

Hedef işletim sistemi: Pardus 25.1 XFCE.

## Proje Durumu

Geliştirme aşamasındadır.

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

Ubuntu WSL ortamında 8 testin tamamı başarılı olmuştur.

Testler geçici bir dizinde gerçekleştirilir.
Mevcut proje yedekleri testlerden etkilenmez.

Pardus uyumluluk testleri henüz yapılmamıştır.

