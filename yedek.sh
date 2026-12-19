#!/bin/bash

# PardusBackup - Yedekleme ve Geri Yükleme Aracı
# BLM0365 Linux Araçları ve Kabuk Programlama

PROJE_ADI="PardusBackup"
SURUM="0.4"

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

# Gerekli sistem komutlarinin mevcut olup olmadigini kontrol eder.
bagimliliklari_kontrol_et() {
    local komut
    local eksik=0

    for komut in "$@"; do
        if ! command -v "$komut" >/dev/null 2>&1; then
            echo "Hata: Gerekli komut bulunamadı: $komut" >&2
            eksik=1
        fi
    done

    return "$eksik"
}


# Komutlari calistirir ve sonuclarini log dosyalarina kaydeder.
loglu_calistir() (
    local log_yolu="$ANA_DIZIN/${LOG_DIZINI:-loglar}"
    local islem_logu="$log_yolu/islemler.log"
    local hata_logu="$log_yolu/hatalar.log"
    local islem="${1:---help}"
    local tarih durum gecici

    bagimliliklari_kontrol_et mkdir mktemp date cat rm || return 1

    if ! mkdir -p -- "$log_yolu"; then
        echo "Hata: Log klasörü oluşturulamadı." >&2
        return 1
    fi

    if ! : >> "$islem_logu" || ! : 2>> "$hata_logu"; then
        echo "Hata: Log dosyaları açılamadı." >&2
        return 1
    fi

    gecici=$(mktemp) || return 1
    trap 'rm -f -- "$gecici"' EXIT

    # Komutu calistir ve cikis kodunu sakla.
    if (komutlari_calistir "$@") 2> "$gecici"; then
        durum=0
    else
        durum=$?
    fi

    tarih=$(date '+%Y-%m-%d %H:%M:%S') || return 1

    # Hata mesajlarini terminalde de goster.
    cat -- "$gecici" >&2 || return 1

    # Islem sonucunu log dosyasina ekle.
    if ! printf '[%s] İşlem: %s | Çıkış kodu: %s\n' \
        "$tarih" "$islem" "$durum" >> "$islem_logu"; then
        echo "Hata: İşlem kaydı yazılamadı." >&2
        return 1
    fi

    # Basarisiz islemleri ve hata mesajlarini kaydet.
    if [[ "$durum" -ne 0 || -s "$gecici" ]]; then
        if ! {
            printf '[%s] İşlem: %s | Çıkış kodu: %s\n' \
                "$tarih" "$islem" "$durum"
            cat -- "$gecici"
            printf '\n'
        } 2>> "$hata_logu" >&2; then
            echo "Hata: Hata kaydı yazılamadı." >&2
            return 1
        fi
    fi

    return "$durum"
)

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

    saklama_ayari_kontrol || return 1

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

        if ! eski_yedekleri_temizle "$hedef"; then
            echo "Yedek alindi ancak temizlik basarisiz." >&2
            return 1
        fi

    else
        rm -f -- "$gecici"
        echo "Hata: Yedekleme başarısız." >&2
        return 1
    fi
}

# Yedekleme raporu oluşturur.
rapor_olustur() {
    local yedek_yolu="$ANA_DIZIN/$YEDEK_DIZINI"
    local rapor_yolu="$ANA_DIZIN/$RAPOR_DIZINI"
    local dosya boyut bos_alan tarih zaman_damgasi
    local rapor_dosyasi gecici
    local toplam_boyut=0
    local sayac=0
    local -a satirlar=()

    if ! mkdir -p -- "$yedek_yolu" "$rapor_yolu"; then
        echo "Hata: Rapor veya yedek klasörü oluşturulamadı." >&2
        return 1
    fi

    tarih=$(date '+%Y-%m-%d %H:%M:%S') || return 1
    zaman_damgasi=$(date '+%Y-%m-%d_%H%M%S_%N') || return 1

    rapor_dosyasi="$rapor_yolu/rapor_$zaman_damgasi.txt"

    satirlar+=("========================================")
    satirlar+=("     PARDUSBACKUP YEDEKLEME RAPORU")
    satirlar+=("========================================")
    satirlar+=("Rapor tarihi: $tarih")
    satirlar+=("Yedek dizini: $yedek_yolu")
    satirlar+=("----------------------------------------")
    satirlar+=("YEDEK DOSYALARI VE BOYUTLARI")

    for dosya in "$yedek_yolu"/yedek_*.tar.gz; do
        [[ -f "$dosya" && ! -L "$dosya" ]] || continue

        if ! boyut=$(stat -c %s -- "$dosya"); then
            echo "Hata: Dosya boyutu okunamadı." >&2
            return 1
        fi

        satirlar+=("$(basename -- "$dosya") : $boyut bayt")

        toplam_boyut=$((toplam_boyut + boyut))
        sayac=$((sayac + 1))
    done

    if [[ "$sayac" -eq 0 ]]; then
        satirlar+=("Henüz yedek bulunmuyor.")
    fi

    if ! bos_alan=$(df -h --output=avail -- "$yedek_yolu"); then
        echo "Hata: Disk alanı hesaplanamadı." >&2
        return 1
    fi

    read -r bos_alan <<< "${bos_alan##*$'\n'}"

    satirlar+=("----------------------------------------")
    satirlar+=("Toplam yedek sayısı: $sayac")
    satirlar+=("Toplam yedek boyutu: $toplam_boyut bayt")
    satirlar+=("Kalan disk alanı: $bos_alan")
    satirlar+=("Yedek saklama sınırı: $YEDEK_SAYISI")
    satirlar+=("========================================")

    gecici=$(mktemp -- "$rapor_yolu/.rapor.XXXXXXXX") || return 1

    if ! printf '%s\n' "${satirlar[@]}" > "$gecici" ||
       ! mv -- "$gecici" "$rapor_dosyasi"; then
        rm -f -- "$gecici"
        echo "Hata: Rapor kaydedilemedi." >&2
        return 1
    fi

    cat -- "$rapor_dosyasi" || return 1
    echo "Rapor başarıyla oluşturuldu."
    echo "Rapor dosyası: $rapor_dosyasi"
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

# Saklanacak yedek sayısını kontrol et
saklama_ayari_kontrol() {
    if [[ ! "${YEDEK_SAYISI:-}" =~ ^[1-9][0-9]{0,5}$ ]]; then
        echo "Hata: YEDEK_SAYISI pozitif bir tam sayi olmali." >&2
        return 1
    fi
}

# Eski yedekleri otomatik temizle
eski_yedekleri_temizle() {
    local hedef="$1"
    local liste
    local fazla
    local i
    local dosya
    local -a arsivler=()

    saklama_ayari_kontrol || return 1

    liste=$(mktemp) || return 1

    # Tarihli yedekleri bul, filtrele ve sırala
    if ! (
        set -o pipefail
        find "$hedef" -maxdepth 1 -type f -printf '%f\0' |
        {
            grep -zE '^yedek_[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{6}_[0-9]{9}\.tar\.gz$' ||
                [[ $? -eq 1 ]]
        } |
        LC_ALL=C sort -z
    ) > "$liste"; then
        rm -f -- "$liste"
        echo "Hata: Yedekler listelenemedi." >&2
        return 1
    fi

    # Dosya isimlerini diziye aktar
    if ! mapfile -d '' -t arsivler < "$liste"; then
        rm -f -- "$liste"
        return 1
    fi

    rm -f -- "$liste"

    # Silinmesi gereken yedek sayısını hesapla
    fazla=$((${#arsivler[@]} - YEDEK_SAYISI))

    if [ "$fazla" -le 0 ]; then
        echo "Eski yedek temizligi gerekmiyor."
        return 0
    fi

    # En eski yedekleri sırayla sil
    for ((i=0; i<fazla; i++)); do
        dosya="$hedef/${arsivler[i]}"

        if [[ -f "$dosya" && ! -L "$dosya" ]] &&
            rm -- "$dosya"; then
            echo "Eski yedek silindi: ${arsivler[i]}"
        else
            echo "Hata: Eski yedek silinemedi: $dosya" >&2
            return 1
        fi
    done

    echo "Otomatik temizlik tamamlandi."
}

# Komut satırı seçenekleri

# PardusBackup zamanlanmis rapor gorevini yonetir.
cron_yonet() (
    local islem="${1:-}"
    local dakika="${2:-}"
    local saat="${3:-}"
    local betik="$ANA_DIZIN/yedek.sh"
    local gecici durum

    bagimliliklari_kontrol_et crontab awk || return 1

    if [[ "$islem" == "ekle" ]]; then
        if [[ "$#" -ne 3 ||
              ! "$dakika" =~ ^[0-9]{1,2}$ ||
              ! "$saat" =~ ^[0-9]{1,2}$ ]]; then
            echo "Hata: Dakika ve saat girilmelidir." >&2
            return 1
        fi

        if (( 10#$dakika > 59 || 10#$saat > 23 )); then
            echo "Hata: Geçersiz saat veya dakika." >&2
            return 1
        fi

        if [[ ! "$betik" =~ ^/[abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./-]+$ ]]; then
            echo "Hata: Cron için desteklenmeyen dosya yolu." >&2
            return 1
        fi
    elif [[ "$#" -ne 1 ]]; then
        echo "Hata: Fazladan parametre girildi." >&2
        return 1
    fi

    gecici=$(mktemp -d) || return 1
    trap 'rm -rf -- "$gecici"' EXIT

    # Mevcut Cron tablosunu oku.
    if LC_ALL=C crontab -l > "$gecici/mevcut" \
        2> "$gecici/hata"; then
        :
    else
        durum=$?
        if [[ "$durum" -eq 1 &&
              $(cat "$gecici/hata") == "no crontab for "* ]]; then
            : > "$gecici/mevcut"
        else
            cat "$gecici/hata" >&2
            return 1
        fi
    fi

    # Projeye ait gorevleri ayir.
    awk '/ # PardusBackup:rapor$/' \
        "$gecici/mevcut" > "$gecici/proje" || return 1

    # Diger gorevleri koru.
    awk '!/ # PardusBackup:rapor$/' \
        "$gecici/mevcut" > "$gecici/yeni" || return 1

    case "$islem" in
        ekle)
            printf "%d %d * * * PATH=/usr/bin:/bin /bin/bash '%s' --rapor >/dev/null # PardusBackup:rapor\n" \
                "$((10#$dakika))" "$((10#$saat))" "$betik" \
                >> "$gecici/yeni" || return 1

            if crontab "$gecici/yeni"; then
                printf 'Cron görevi eklendi: Her gün %02d:%02d\n' \
                    "$((10#$saat))" "$((10#$dakika))"
            else
                echo "Hata: Cron görevi eklenemedi." >&2
                return 1
            fi
            ;;

        listele)
            if [[ -s "$gecici/proje" ]]; then
                echo "PardusBackup Cron görevleri:"
                cat "$gecici/proje"
            else
                echo "Zamanlanmış PardusBackup görevi bulunmuyor."
            fi
            ;;

        kaldir)
            if [[ ! -s "$gecici/proje" ]]; then
                echo "Kaldırılacak PardusBackup görevi bulunmuyor."
                return 0
            fi

            if crontab "$gecici/yeni"; then
                echo "PardusBackup Cron görevi kaldırıldı."
            else
                echo "Hata: Cron görevi kaldırılamadı." >&2
                return 1
            fi
            ;;

        *)
            echo "Hata: Geçersiz Cron işlemi." >&2
            return 1
            ;;
    esac
)

# Kullanıcının isteğiyle eski yedekleri temizler.
temizle_cli() {
    local hedef

    saklama_ayari_kontrol || return 1

    if [[ -z "${YEDEK_DIZINI:-}" ]]; then
        echo "Hata: Yedek dizini tanımlanmamış." >&2
        return 1
    fi

    hedef=$(realpath -m -- "$ANA_DIZIN/$YEDEK_DIZINI") ||
        return 1

    if [[ "$hedef" != "$ANA_DIZIN/"* ]]; then
        echo "Hata: Güvensiz yedek dizini." >&2
        return 1
    fi

    if [[ ! -e "$hedef" ]]; then
        echo "Temizlenecek yedek bulunmuyor."
        return 0
    fi

    if [[ ! -d "$hedef" || ! -r "$hedef" ||
          ! -w "$hedef" || ! -x "$hedef" ]]; then
        echo "Hata: Yedek dizinine erişilemiyor." >&2
        return 1
    fi

    eski_yedekleri_temizle "$hedef"
}

# Komut satırı kullanım bilgilerini gösterir.
yardim_goster() {
    baslik_goster

    cat <<'EOF'

KULLANIM:
    ./yedek.sh [--cli] KOMUT [PARAMETRELER]
    ./yedek.sh --gui
    ./yedek.sh --tui

YEDEKLEME İŞLEMLERİ:
  --yedek-al KLASOR...       Tarihli yedek oluştur
  --listele                  Mevcut yedekleri listele
  --icerik ARSIV             Arşiv içeriğini göster
  --geri-yukle ARSIV HEDEF   Dosyaları geri yükle
  --temizle                  Eski yedekleri temizle

RAPORLAMA:
  --rapor                    Yedekleme raporu oluştur

OTOMATİK ZAMANLAMA:
  --cron-ekle DAKIKA SAAT    Günlük rapor görevi ekle
  --cron-listele             Zamanlanmış görevi göster
  --cron-kaldir              Zamanlanmış görevi kaldır

YARDIM:
  --help, -h                 Kullanım bilgilerini göster

EOF
}

# Grafiksel arayüzde işlem sonucunu gösterir
gui_islem() {
    local cikti baslik

    if cikti=$(loglu_calistir "$@" 2>&1); then
        baslik="İşlem başarılı"
    else
        baslik="İşlem başarısız"
    fi

    printf '%s\n' "$cikti" |
        zenity --text-info \
            --title="$baslik" \
            --width=750 \
            --height=450 || true
}

# Yedek arşivi seçme penceresi
gui_arsiv_sec() {
    zenity --file-selection \
        --title="Yedek arşivini seçiniz" \
        --filename="$ANA_DIZIN/$YEDEK_DIZINI/" \
        --file-filter="Yedek arşivleri | *.tar.gz"
}

# Zenity ana menüsü
gui_baslat() {
    local secim klasor arsiv hedef saat dakika durum

    bagimliliklari_kontrol_et zenity || return 1

    if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
        echo "Hata: Grafiksel ekran bulunamadı." >&2
        return 1
    fi

    while true; do
        if secim=$(zenity --list \
            --title="PardusBackup - Ana Menü" \
            --text="Yapmak istediğiniz işlemi seçiniz." \
            --column="İşlemler" \
            --width=550 \
            --height=500 \
            "1. Yedek oluştur" \
            "2. Yedekleri listele" \
            "3. Arşiv içeriğini göster" \
            "4. Yedeği geri yükle" \
            "5. Eski yedekleri temizle" \
            "6. Rapor oluştur" \
            "7. Otomatik rapor planla" \
            "8. Zamanlanmış görevi göster" \
            "9. Zamanlanmış görevi kaldır" \
            "10. Çıkış"); then
            :
        else
            durum=$?
            [[ "$durum" -eq 1 ]] && return 0
            return 1
        fi

        case "$secim" in
            "1. Yedek oluştur")
                klasor=$(zenity --file-selection \
                    --directory \
                    --title="Yedeklenecek klasörü seçiniz") ||
                    continue

                gui_islem --yedek-al "$klasor"
                ;;

            "2. Yedekleri listele")
                gui_islem --listele
                ;;

            "3. Arşiv içeriğini göster")
                arsiv=$(gui_arsiv_sec) || continue
                gui_islem --icerik "$arsiv"
                ;;

            "4. Yedeği geri yükle")
                arsiv=$(gui_arsiv_sec) || continue

                hedef=$(zenity --entry \
                    --title="Geri yükleme" \
                    --text="Henüz mevcut olmayan hedef klasörün yolunu giriniz:" \
                    --entry-text="$HOME/PardusBackup_geri_yuklenen") ||
                    continue

                gui_islem --geri-yukle "$arsiv" "$hedef"
                ;;

            "5. Eski yedekleri temizle")
                if zenity --question \
                    --title="Temizleme onayı" \
                    --text="Saklama sınırını aşan eski yedekler silinecek. Devam edilsin mi?"; then
                    gui_islem --temizle
                fi
                ;;

            "6. Rapor oluştur")
                gui_islem --rapor
                ;;

            "7. Otomatik rapor planla")
                saat=$(zenity --entry \
                    --title="Rapor zamanlama" \
                    --text="Saat giriniz (0-23):" \
                    --entry-text="9") || continue

                dakika=$(zenity --entry \
                    --title="Rapor zamanlama" \
                    --text="Dakika giriniz (0-59):" \
                    --entry-text="0") || continue

                gui_islem --cron-ekle "$dakika" "$saat"
                ;;

            "8. Zamanlanmış görevi göster")
                gui_islem --cron-listele
                ;;

            "9. Zamanlanmış görevi kaldır")
                if zenity --question \
                    --title="Görev kaldırma" \
                    --text="PardusBackup rapor görevi kaldırılsın mı?"; then
                    gui_islem --cron-kaldir
                fi
                ;;

            "10. Çıkış")
                return 0
                ;;
        esac
    done
}

# TUI işlem sonuçlarını gösterir
tui_islem() {
    local gecici baslik

    gecici=$(mktemp -d) || return 1

    if loglu_calistir "$@" > "$gecici/cikti.txt" 2>&1; then
        baslik="İşlem başarılı"
    else
        baslik="İşlem başarısız"
    fi

    fold -s -w 60 "$gecici/cikti.txt" > "$gecici/gorunum.txt"

    whiptail --title "$baslik" \
        --scrolltext \
        --textbox "$gecici/gorunum.txt" 18 68 || true

    rm -f -- "$gecici/cikti.txt" "$gecici/gorunum.txt"
    rmdir -- "$gecici"
}

# Kullanıcıdan metin alır
tui_girdi() {
    whiptail --title "$1" \
        --inputbox "$2" 11 68 "${3:-}" \
        3>&1 1>&2 2>&3
}

# Yedek arşivlerini seçim menüsünde gösterir
tui_arsiv_sec() {
    local arsiv secim
    local -a secenekler=()

    for arsiv in "$ANA_DIZIN/$YEDEK_DIZINI"/yedek_*.tar.gz; do
        [[ -f "$arsiv" && ! -L "$arsiv" ]] || continue
        secenekler+=("${arsiv##*/}" "Yedek")
    done

    if [[ "${#secenekler[@]}" -eq 0 ]]; then
        whiptail --msgbox "Gösterilecek yedek bulunamadı." \
            10 60 >&2 || true
        return 1
    fi

    secim=$(whiptail \
        --title "Arşiv seçimi" \
        --menu "Bir yedek seçiniz:" \
        18 68 10 "${secenekler[@]}" \
        3>&1 1>&2 2>&3) || return 1

    printf '%s\n' "$ANA_DIZIN/$YEDEK_DIZINI/$secim"
}

# Whiptail ana menüsü
tui_baslat() {
    local secim klasor arsiv hedef saat dakika

    bagimliliklari_kontrol_et whiptail fold || return 1

    if [[ ! -t 0 || ! -t 1 || ! -t 2 ]]; then
        echo "Hata: TUI için etkileşimli terminal gereklidir." >&2
        return 1
    fi

    while true; do
        secim=$(whiptail \
            --title "PardusBackup - Ana Menü" \
            --menu "Yapmak istediğiniz işlemi seçiniz:" \
            20 68 10 \
            "1" "Yedek oluştur" \
            "2" "Yedekleri listele" \
            "3" "Arşiv içeriğini göster" \
            "4" "Yedeği geri yükle" \
            "5" "Eski yedekleri temizle" \
            "6" "Rapor oluştur" \
            "7" "Otomatik rapor planla" \
            "8" "Zamanlanmış görevi göster" \
            "9" "Zamanlanmış görevi kaldır" \
            "10" "Çıkış" \
            3>&1 1>&2 2>&3) || return 0

        case "$secim" in
            1)
                klasor=$(tui_girdi "Yedekleme" \
                    "Yedeklenecek klasörün tam yolunu giriniz:") ||
                    continue
                tui_islem --yedek-al "$klasor"
                ;;

            2)
                tui_islem --listele
                ;;

            3)
                arsiv=$(tui_arsiv_sec) || continue
                tui_islem --icerik "$arsiv"
                ;;

            4)
                arsiv=$(tui_arsiv_sec) || continue

                hedef=$(tui_girdi "Geri yükleme" \
                    "Henüz mevcut olmayan hedef klasörün yolunu giriniz:") ||
                    continue

                tui_islem --geri-yukle "$arsiv" "$hedef"
                ;;

            5)
                if whiptail --title "Temizleme onayı" \
                    --yesno "Saklama sınırını aşan eski yedekler silinecek. Devam edilsin mi?" \
                    12 68; then
                    tui_islem --temizle
                fi
                ;;

            6)
                tui_islem --rapor
                ;;

            7)
                saat=$(tui_girdi "Rapor zamanlama" \
                    "Saat giriniz (0-23):" "9") || continue

                dakika=$(tui_girdi "Rapor zamanlama" \
                    "Dakika giriniz (0-59):" "0") || continue

                tui_islem --cron-ekle "$dakika" "$saat"
                ;;

            8)
                tui_islem --cron-listele
                ;;

            9)
                if whiptail --title "Görev kaldırma" \
                    --yesno "PardusBackup rapor görevi kaldırılsın mı?" \
                    12 68; then
                    tui_islem --cron-kaldir
                fi
                ;;

            10)
                return 0
                ;;
        esac
    done
}

komutlari_calistir() {
    local klasor
    local sonuc=0

    bagimliliklari_kontrol_et tar gzip realpath basename \
        stat df find grep sort mv || return 1

    case "${1:-}" in

        --yedek-al)
            shift

            if [[ "$#" -eq 0 ]]; then
                echo "Kullanım: ./yedek.sh --yedek-al KLASOR..." >&2
                return 1
            fi

            for klasor in "$@"; do
                yedek_al "$klasor" || sonuc=1
            done

            return "$sonuc"
            ;;

        --listele|--rapor|--temizle)
            if [[ "$#" -ne 1 ]]; then
                echo "Hata: Fazladan parametre girildi." >&2
                return 1
            fi

            case "$1" in
                --listele) yedekleri_listele ;;
                --rapor) rapor_olustur ;;
                --temizle) temizle_cli ;;
            esac
            ;;

        --icerik)
            if [[ "$#" -ne 2 ]]; then
                echo "Kullanım: ./yedek.sh --icerik ARSIV" >&2
                return 1
            fi

            icerik_goster "$2"
            ;;

        --geri-yukle)
            if [[ "$#" -ne 3 ]]; then
                echo "Kullanım: ./yedek.sh --geri-yukle ARSIV HEDEF" >&2
                return 1
            fi

            geri_yukle "$2" "$3"
            ;;

        --cron-ekle)
            cron_yonet ekle "${@:2}"
            ;;

        --cron-listele)
            cron_yonet listele "${@:2}"
            ;;

        --cron-kaldir)
            cron_yonet kaldir "${@:2}"
            ;;

        --help|-h|"")
            if [[ "$#" -gt 1 ]]; then
                echo "Hata: Fazladan parametre girildi." >&2
                return 1
            fi

            yardim_goster
            ;;

        *)
            echo "Hata: Geçersiz komut: $1" >&2
            echo "Yardım için: ./yedek.sh --help" >&2
            return 1
            ;;
    esac
}

# Açık CLI kipi seçilmişse ilk parametreyi kaldır.
case "${1:-}" in
    --gui)
        if [[ "$#" -ne 1 ]]; then
            echo "Kullanım: ./yedek.sh --gui" >&2
            exit 1
        fi
        gui_baslat
        ;;

    --tui)
        if [[ "$#" -ne 1 ]]; then
            echo "Kullanım: ./yedek.sh --tui" >&2
            exit 1
        fi
        tui_baslat
        ;;

    --cli)
        shift
        loglu_calistir "$@"
        ;;

    *)
        loglu_calistir "$@"
        ;;
esac