#!/bin/bash

# PardusBackup otomatik test betiği

set -euo pipefail

ANA_DIZIN=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Gerçek yedekleri etkilememek için
# geçici bir test ortamı oluştur.
gecici=$(mktemp -d)

trap 'rm -rf -- "$gecici"' EXIT

cp "$ANA_DIZIN/yedek.sh" "$gecici/"

cd "$gecici"

cat > config.conf <<'EOF'
YEDEK_SAYISI=3
YEDEK_DIZINI="yedekler"
LOG_DIZINI="loglar"
RAPOR_DIZINI="raporlar"
EOF

mkdir -p test_verileri yedekler

echo "Linux test dosyasi" > test_verileri/notlar.txt
echo "PardusBackup testi" > test_verileri/odev.txt

basarili=0

basari() {
    echo "[OK] $1"
    basarili=$((basarili + 1))
}

hata() {
    echo "[HATA] $1" >&2
    exit 1
}

echo "================================"
echo "    PardusBackup Testleri"
echo "================================"

# Test 1: Yedek alma
./yedek.sh --yedek-al test_verileri
basari "Yedek alma"

# İlk yedeği belirle
shopt -s nullglob
arsivler=(yedekler/yedek_*.tar.gz)

[[ ${#arsivler[@]} -eq 1 ]] ||
    hata "Yedek sayisi yanlis"

arsiv="${arsivler[0]}"

# Test 2: Yedek listeleme
./yedek.sh --listele
basari "Yedek listeleme"

# Test 3: Arşiv içeriği
./yedek.sh --icerik "$arsiv"
basari "Arsiv icerigini gosterme"

# Test 4: Geri yükleme
./yedek.sh --geri-yukle "$arsiv" geri_yuklenen
basari "Geri yukleme"

# Test 5: Dosya karşılaştırması
diff -r test_verileri geri_yuklenen/test_verileri
basari "Dosya icerikleri ayni"

# Test 6: Otomatik temizleme
tar -czf yedekler/deneme.tar.gz test_verileri/

for i in 1 2 3; do
    echo "Deneme yedegi $i / 3"
    ./yedek.sh --yedek-al test_verileri
    sleep 1
done

arsivler=(yedekler/yedek_*.tar.gz)

[[ ${#arsivler[@]} -eq 3 ]] ||
    hata "Saklama siniri calismiyor"

[[ ! -e "$arsiv" ]] ||
    hata "En eski yedek silinmedi"

[[ -f yedekler/deneme.tar.gz ]] ||
    hata "Manuel yedek silindi"

basari "Otomatik temizleme"

# Test 7: Olmayan klasör kontrolü
if ./yedek.sh --yedek-al olmayan_klasor; then
    hata "Olmayan klasor kabul edildi"
fi

basari "Hatali kaynak kontrolu"

# Test 8: Mevcut hedefi koruma
if ./yedek.sh --geri-yukle "${arsivler[0]}" geri_yuklenen; then
    hata "Mevcut hedefin uzerine yazildi"
fi

basari "Mevcut hedef korundu"

# Test 9: Dolu yedek klasorunun raporlanmasi
./yedek.sh --rapor || hata "Rapor olusturulamadi"

rapor_dosyalari=(raporlar/rapor_*.txt)
rapor="${rapor_dosyalari[0]}"

[[ -f "$rapor" ]] || hata "Rapor dosyasi bulunamadi"

beklenen_boyut=0

for dosya in yedekler/yedek_*.tar.gz; do
    boyut=$(stat -c %s -- "$dosya") || hata "Boyut okunamadi"
    beklenen_boyut=$((beklenen_boyut + boyut))

    grep -Fxq -- "${dosya##*/} : $boyut bayt" "$rapor" ||
        hata "Yedek bilgisi raporda bulunamadi"
done

grep -Fxq "Toplam yedek sayısı: 3" "$rapor" ||
    hata "Rapordaki yedek sayisi hatali"

grep -Fxq "Toplam yedek boyutu: $beklenen_boyut bayt" "$rapor" ||
    hata "Rapordaki toplam boyut hatali"

grep -Eq '^Kalan disk alanı: [^[:space:]]+$' "$rapor" ||
    hata "Disk alani bilgisi bulunamadi"

basari "Dolu yedek klasoru raporu"


# Test 10: Bos yedek klasorunun raporlanmasi
mkdir -p bos_rapor_testi
cp yedek.sh config.conf bos_rapor_testi/

bash bos_rapor_testi/yedek.sh --rapor ||
    hata "Bos klasor raporu olusturulamadi"

bos_raporlar=(bos_rapor_testi/raporlar/rapor_*.txt)
bos_rapor="${bos_raporlar[0]}"

[[ -f "$bos_rapor" ]] || hata "Bos rapor dosyasi bulunamadi"

grep -Fxq "Henüz yedek bulunmuyor." "$bos_rapor" ||
    hata "Bos klasor mesaji bulunamadi"

grep -Fxq "Toplam yedek sayısı: 0" "$bos_rapor" ||
    hata "Bos klasor yedek sayisi hatali"

grep -Fxq "Toplam yedek boyutu: 0 bayt" "$bos_rapor" ||
    hata "Bos klasor toplam boyutu hatali"

basari "Bos yedek klasoru raporu"

# Test 11: Basarili islem logu
./yedek.sh --rapor || hata "Rapor islemi basarisiz"

[[ -f loglar/islemler.log ]] ||
    hata "Islem logu bulunamadi"

tail -n 1 loglar/islemler.log |
    grep -Eq '^\[[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\] İşlem: --rapor \| Çıkış kodu: 0$' ||
    hata "Basarili islem kaydi hatali"

basari "Basarili islem logu"


# Test 12: Hatali islem logu
if ./yedek.sh --yedek-al olmayan_log_testi_klasoru; then
    hata "Hatali islem basarili kabul edildi"
else
    [[ "$?" -eq 1 ]] || hata "Cikis kodu hatali"
fi

[[ -f loglar/hatalar.log ]] ||
    hata "Hata logu bulunamadi"

grep -Fq "İşlem: --yedek-al | Çıkış kodu: 1" \
    loglar/hatalar.log ||
    hata "Hatali islem kaydi bulunamadi"

grep -Fq "Hata: Klasör bulunamadı: olmayan_log_testi_klasoru" \
    loglar/hatalar.log ||
    hata "Hata mesaji log dosyasinda bulunamadi"

basari "Hatali islem logu"


# Test 13: Eksik bagimlilik kontrolu
mkdir -p eksik_komut_testi

for komut in dirname mkdir mktemp date cat rm gzip \
    realpath basename stat df find grep sort mv; do

    komut_yolu=$(command -v "$komut") ||
        hata "Test bagimliligi bulunamadi: $komut"

    ln -s -- "$komut_yolu" "eksik_komut_testi/$komut"
done

if PATH="$PWD/eksik_komut_testi" /bin/bash ./yedek.sh --rapor \
    > eksik_komut_sonucu.txt 2>&1; then

    hata "Eksik bagimlilik algilanamadi"
else
    [[ "$?" -eq 1 ]] || hata "Bagimlilik cikis kodu hatali"
fi

grep -Fq "Hata: Gerekli komut bulunamadı: tar" \
    eksik_komut_sonucu.txt ||
    hata "Eksik bagimlilik mesaji bulunamadi"

grep -Fq "Hata: Gerekli komut bulunamadı: tar" \
    loglar/hatalar.log ||
    hata "Eksik bagimlilik loglanmadi"

basari "Eksik bagimlilik kontrolu"

# Cron testleri icin gecici ve izole ortam
cron_test_bin="$PWD/cron_test_bin"
cron_test_tablosu="$PWD/cron_test_tablosu.txt"

mkdir -p "$cron_test_bin"

cat > "$cron_test_tablosu" <<'EOF'
# Mevcut laboratuvar gorevleri
YEDEK_DIZINI=/home/test/lab/yedekler
* * * * * echo "Lab testi"
0 18 * * * echo "Gunluk gorev"
EOF

cp "$cron_test_tablosu" cron_test_orijinal.txt

# Gercek crontab yerine test dosyasini kullanan komut
cat > "$cron_test_bin/crontab" <<'EOF'
#!/bin/bash
set -e
: "${CRON_TEST_TABLO:?Test tablosu belirtilmedi}"

if [[ "$#" -ne 1 ]]; then
    exit 1
fi

if [[ "$1" == "-l" ]]; then
    cat "$CRON_TEST_TABLO"
else
    cp -- "$1" "$CRON_TEST_TABLO"
fi
EOF

chmod +x "$cron_test_bin/crontab"

cron_test_calistir() {
    PATH="$cron_test_bin:$PATH" \
        CRON_TEST_TABLO="$cron_test_tablosu" \
        ./yedek.sh "$@"
}

# Taklit crontab komutunun kullanildigini dogrula
[[ "$(PATH="$cron_test_bin:$PATH" command -v crontab)" == \
    "$cron_test_bin/crontab" ]] ||
    hata "Izole Cron ortami hazirlanamadi"


# Test 14: Cron ekleme ve listeleme
cron_test_calistir --cron-ekle 0 9 ||
    hata "Cron gorevi eklenemedi"

cron_test_calistir --cron-listele > cron_liste.txt ||
    hata "Cron gorevi listelenemedi"

grep -Eq '^0 9 \* \* \* .* # PardusBackup:rapor$' \
    cron_liste.txt ||
    hata "Cron gorevi listede bulunamadi"

awk '!/ # PardusBackup:rapor$/' "$cron_test_tablosu" \
    > cron_korunan.txt

cmp -s cron_test_orijinal.txt cron_korunan.txt ||
    hata "Mevcut Cron gorevleri degisti"

basari "Cron ekleme ve listeleme"


# Test 15: Cron gorevini guncelleme
cron_test_calistir --cron-ekle 30 10 ||
    hata "Cron gorevi guncellenemedi"

[[ "$(grep -c ' # PardusBackup:rapor$' \
    "$cron_test_tablosu")" -eq 1 ]] ||
    hata "Tekrar eden Cron gorevi olusturuldu"

grep -Eq '^30 10 \* \* \* .* # PardusBackup:rapor$' \
    "$cron_test_tablosu" ||
    hata "Cron saati guncellenemedi"

basari "Cron gorevi guncelleme"


# Test 16: Gecersiz saat ve dakika
cp "$cron_test_tablosu" cron_gecerli.txt

if cron_test_calistir --cron-ekle 60 9; then
    hata "Gecersiz dakika kabul edildi"
fi

if cron_test_calistir --cron-ekle 0 24; then
    hata "Gecersiz saat kabul edildi"
fi

cmp -s cron_gecerli.txt "$cron_test_tablosu" ||
    hata "Gecersiz giris Cron tablosunu degistirdi"

basari "Gecersiz Cron parametreleri"


# Test 17: Cron kaldirma ve eski gorevleri koruma
cron_test_calistir --cron-kaldir ||
    hata "Cron gorevi kaldirilamadi"

cmp -s cron_test_orijinal.txt "$cron_test_tablosu" ||
    hata "Mevcut Cron gorevleri korunamadi"

basari "Cron kaldirma ve gorevleri koruma"

# Test 18: CLI modu ve yardim menusu
cli_normal=$(./yedek.sh --listele)
cli_acik=$(./yedek.sh --cli --listele)

[[ "$cli_normal" == "$cli_acik" ]] ||
    hata "CLI listeleme"

./yedek.sh --cli --help > cli_yardim.txt

grep -Fq -- "--temizle" cli_yardim.txt ||
    hata "CLI yardim menusu"

basari "CLI modu ve yardim menusu"

# Test 19: Gecersiz CLI parametreleri
cli_hata_bekle() {
    if ./yedek.sh --cli "$@" > cli_hata.txt 2>&1; then
        hata "Gecersiz CLI komutu kabul edildi"
    else
        [[ "$?" -eq 1 ]] ||
            hata "Yanlis CLI cikis kodu"
    fi
}

cli_hata_bekle --rapor fazladan
cli_hata_bekle --geri-yukle
cli_hata_bekle --yedek-al
cli_hata_bekle --bilinmeyen

basari "Gecersiz CLI parametreleri"

# Test 20: Manuel yedek temizleme
mkdir -p cli_temizlik_testi/yedekler
cp yedek.sh cli_temizlik_testi/

cat > cli_temizlik_testi/config.conf <<'EOF'
YEDEK_SAYISI=2
YEDEK_DIZINI="yedekler"
LOG_DIZINI="loglar"
RAPOR_DIZINI="raporlar"
EOF

printf 'Test dosyasi\n' > cli_temizlik_testi/ornek.txt

for gun in 01 02 03; do
    tar -czf "cli_temizlik_testi/yedekler/yedek_2026-01-${gun}_000000_000000001.tar.gz" \
        -C cli_temizlik_testi ornek.txt
done

cp cli_temizlik_testi/yedekler/yedek_2026-01-01_000000_000000001.tar.gz \
    cli_temizlik_testi/yedekler/deneme.tar.gz

bash cli_temizlik_testi/yedek.sh --cli --temizle

[[ ! -e cli_temizlik_testi/yedekler/yedek_2026-01-01_000000_000000001.tar.gz ]] ||
    hata "En eski yedek silinmedi"

[[ -f cli_temizlik_testi/yedekler/yedek_2026-01-02_000000_000000001.tar.gz ]] ||
    hata "Yeni yedek silindi"

[[ -f cli_temizlik_testi/yedekler/yedek_2026-01-03_000000_000000001.tar.gz ]] ||
    hata "En yeni yedek silindi"

[[ -f cli_temizlik_testi/yedekler/deneme.tar.gz ]] ||
    hata "Ilgisiz arsiv silindi"

basari "CLI manuel yedek temizleme"

echo "================================"
echo "Basarili test: $basarili / 20"
echo "Tum testler basarili."
echo "================================"
