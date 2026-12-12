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

echo "================================"
echo "Basarili test: $basarili / 8"
echo "Tum testler basarili."
echo "================================"
