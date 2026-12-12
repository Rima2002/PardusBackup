#!/bin/bash

# PardusBackup - Yedekleme ve Geri Yükleme Aracı
# BLM0365 Linux Araçları ve Kabuk Programlama

PROJE_ADI="PardusBackup"
SURUM="0.3"

# Programın bulunduğu dizini belirle
ANA_DIZIN=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1

# Ayar dosyasının varlığını kontrol et
if [ ! -r "$ANA_DIZIN/config.conf" ]; then
    echo "Hata: Ayar dosyası okunamadı." >&2
    exit 1
fi

# Ayar dosyasını oku
# shellcheck source=./config.conf
source "$ANA_DIZIN/config.conf" || exit 1

baslik_goster() {
    echo "================================"
    echo "       $PROJE_ADI v$SURUM"
    echo "================================"
    echo "Yedekleme ve Geri Yükleme Aracı"
}

# Tarihli ve sıkıştırılmış yedek oluştur
yedek_al() {
    local kaynak="$1"
    local hedef
    local tarih
    local arsiv
    local gecici

    # Kaynak klasörü kontrol et
    if [ ! -d "$kaynak" ]; then
        echo "Hata: Klasör bulunamadı: $kaynak" >&2
        return 1
    fi

    kaynak=$(realpath -e -- "$kaynak") || return 1

    if [ -z "${YEDEK_DIZINI:-}" ]; then
        echo "Hata: Yedek dizini tanımlanmamış." >&2
        return 1
    fi

    hedef=$(realpath -m -- "$ANA_DIZIN/$YEDEK_DIZINI") || return 1

    # Kaynak ve hedef klasörlerin çakışmasını önle
    if [[ "$kaynak" == "/" || "$hedef" == "/" ||
          "$kaynak" == "$hedef" ||
          "$hedef" == "$kaynak/"* ||
          "$kaynak" == "$hedef/"* ]]; then
        echo "Hata: Kaynak ve yedek dizinleri çakışıyor." >&2
        return 1
    fi

    mkdir -p -- "$hedef" || return 1

    # Tarihli dosya adı oluştur
    tarih=$(date +%Y-%m-%d_%H%M%S_%N) || return 1
    arsiv="$hedef/yedek_$tarih.tar.gz"

    # Önce geçici bir arşiv oluştur
    gecici=$(mktemp "$hedef/.gecici_XXXXXX") || return 1

    echo "Yedekleme başladı: $kaynak"

    if tar -czf "$gecici" -C "$(dirname "$kaynak")" \
        -- "$(basename "$kaynak")" &&
        mv -- "$gecici" "$arsiv"; then

        echo "Yedek başarıyla oluşturuldu."
        echo "Yedek dosyası: $arsiv"

    else
        rm -f -- "$gecici"
        echo "Hata: Yedekleme başarısız." >&2
        return 1
    fi
}


# Oluşturulan yedekleri listele
yedekleri_listele() {
    local hedef="$ANA_DIZIN/$YEDEK_DIZINI"
    local arsiv
    local -a arsivler=()

    for arsiv in "$hedef"/yedek_*.tar.gz; do
        if [[ -f "$arsiv" && ! -L "$arsiv" ]]; then
            arsivler+=("$arsiv")
        fi
    done

    if [ "${#arsivler[@]}" -eq 0 ]; then
        echo "Henüz yedek dosyası bulunmuyor."
        return 0
    fi

    echo "Mevcut yedekler:"
    printf '%s\n' "${arsivler[@]}"
    echo "Toplam yedek: ${#arsivler[@]}"
}

# Arşiv dosyasını kontrol et
arsiv_kontrol() {
    local arsiv="$1"

    if [[ ! -f "$arsiv" || ! -r "$arsiv" ]]; then
        echo "Hata: Yedek dosyası okunamadı: $arsiv" >&2
        return 1
    fi
}

# Yedek dosyasının içeriğini göster
icerik_goster() {
    local arsiv="$1"

    arsiv_kontrol "$arsiv" || return 1

    echo "Yedek içeriği:"

    if ! tar -tzf "$arsiv"; then
        echo "Hata: Arşiv içeriği okunamadı." >&2
        return 1
    fi
}

# Yedekten dosyaları geri yükle
geri_yukle() {
    local arsiv="$1"
    local hedef="$2"

    arsiv_kontrol "$arsiv" || return 1

    arsiv=$(realpath -e -- "$arsiv") || return 1

    # Arşivin okunabildiğini doğrula
    if ! tar -tzf "$arsiv" > /dev/null; then
        echo "Hata: Arşiv geçersiz veya bozuk." >&2
        return 1
    fi

    # Mevcut dosyaların üzerine yazmayı önle
    if [[ -e "$hedef" || -L "$hedef" ]]; then
        echo "Hata: Hedef klasör zaten mevcut." >&2
        return 1
    fi

    mkdir -- "$hedef" || return 1

    echo "Geri yükleme başladı..."

    if tar --no-same-owner --no-same-permissions \
        --keep-old-files -xzf "$arsiv" -C "$hedef"; then

        echo "Geri yükleme başarıyla tamamlandı."
        echo "Hedef klasör: $hedef"
    else
        echo "Hata: Geri yükleme başarısız." >&2
        echo "Hedefte kısmi dosyalar kalmış olabilir." >&2
        return 1
    fi
}


# Komut satırı seçenekleri
case "${1:-}" in
    --yedek-al)
        shift

        if [ "$#" -eq 0 ]; then
            echo "Kullanım: ./yedek.sh --yedek-al KLASOR" >&2
            exit 1
        fi

        sonuc=0

        for klasor in "$@"; do
            yedek_al "$klasor" || sonuc=1
        done

        exit "$sonuc"
        ;;


    --listele)
        yedekleri_listele
        ;;

    --icerik)
        if [ "$#" -ne 2 ]; then
            echo "Kullanım: ./yedek.sh --icerik ARSIV" >&2
            exit 1
        fi

        icerik_goster "$2"
        ;;

    --geri-yukle)
        if [ "$#" -ne 3 ]; then
            echo "Kullanım: ./yedek.sh --geri-yukle ARSIV HEDEF" >&2
            exit 1
        fi

        geri_yukle "$2" "$3"
        ;;

    --help|"")
        baslik_goster
        echo ""
        echo "Kullanım:"
        echo "  ./yedek.sh --yedek-al KLASOR"
        echo "  ./yedek.sh --help"
        echo "  ./yedek.sh --listele"
        echo "  ./yedek.sh --icerik ARSIV"
        echo "  ./yedek.sh --geri-yukle ARSIV HEDEF"
        ;;

    *)
        echo "Hata: Geçersiz komut." >&2
        exit 1
        ;;
esac
