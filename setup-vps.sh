#!/bin/bash

SCRIPT_VERSION="v1.1"
# ==============================================================================
# Skrip Setup Awal VPS (Diadaptasi dari Tony Teaches Tech)
# ==============================================================================
# Skrip ini dirancang untuk menyiapkan VPS Ubuntu atau Debian yang masih baru
# agar lebih aman dan siap dipakai untuk kebutuhan self-hosting / deployment.
#
# APA SAJA YANG DILAKUKAN SKRIP INI:
# 0. Pemeriksaan Awal: Memastikan skrip dijalankan sebagai root serta mengecek
#    apakah sistem operasi mendukung apt-get (Ubuntu/Debian) dan systemd.
# 1. Pembuatan User Baru: Meminta Anda membuat user baru non-root, mengatur
#    password-nya, lalu memasukkannya ke grup sudo agar punya hak akses admin.
# 2. Pengamanan SSH: Mematikan login root menggunakan password, namun tetap
#    mengizinkan login pakai password dan SSH key untuk user biasa.
# 3. Update Sistem: Memperbarui daftar paket dan meng-upgrade seluruh paket
#    sistem ke versi terbaru.
# 4. Instalasi Paket Penting & Keamanan: Menginstal utilitas dasar (ufw, curl,
#    wget, git, ca-certificates, gnupg, htop) serta mengaktifkan Fail2Ban untuk
#    memblokir IP yang mencurigakan/melakukan brute-force.
# 5. Update Keamanan Otomatis: Menginstal dan mengatur 'unattended-upgrades'
#    agar tambalan keamanan (security patch) terpasang secara otomatis.
# 6. Pengaturan Firewall (UFW): Mengaktifkan firewall dengan aturan default
#    menolak semua koneksi masuk, mengizinkan semua koneksi keluar, dan hanya
#    membuka akses untuk SSH.
# 7. Ringkasan Akhir: Mendeteksi IP publik server secara otomatis, menampilkan
#    panduan login dengan user baru, dan mengecek apakah server perlu reboot.
#
# KEAMANAN & PENCATATAN LOG:
# Skrip ini bersifat idempoten (aman jika dijalankan lebih dari satu kali).
# Konfigurasi SSH asli akan di-backup terlebih dahulu sebelum diubah. Seluruh
# output instalasi yang panjang dialihkan ke /var/log/vps-setup.log agar
# tampilan terminal tetap bersih dan mudah dibaca.
# ==============================================================================

# Menghentikan perintah jika ada variabel yang belum didefinisikan (-u)
# atau jika ada perintah di dalam pipeline yang gagal (-o pipefail)
set -uo pipefail

# Kode warna ANSI untuk memperjelas tampilan pesan di terminal
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# File log untuk menyimpan seluruh detail proses instalasi
LOG_FILE="/var/log/vps-setup.log"
echo "Memulai Setup Awal VPS ($SCRIPT_VERSION)..." > "$LOG_FILE"

# Fungsi untuk menampilkan pesan error lalu menghentikan eksekusi skrip
die() {
    echo -e "\n${RED}❌ ERROR: $1${NC}"
    echo -e "${RED}Skrip dihentikan. Cek file log untuk detail lebih lanjut: cat $LOG_FILE${NC}"
    exit 1
}

# Fungsi untuk menampilkan judul setiap tahapan proses
step() {
    echo -e "\n${BLUE}====================================================${NC}"
    echo -e "${BLUE}[$1] $2${NC}"
    echo -e "${BLUE}====================================================${NC}"
}

# Fungsi untuk menandai bahwa sebuah tahapan telah selesai dengan sukses
ok() {
    echo -e "   ${GREEN}✔ Selesai${NC}"
}

# Fungsi untuk menampilkan pesan informasi tambahan berwarna kuning
info() {
    echo -e "   ${YELLOW}$1${NC}"
}

# Menunggu proses apt lain di latar belakang selesai agar tidak bentrok (dpkg lock)
wait_for_apt() {
    if command -v fuser >/dev/null 2>&1; then
        while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 || fuser /var/lib/dpkg/lock >/dev/null 2>&1; do
            info "Menunggu proses apt lain di latar belakang selesai..."
            sleep 5
        done
    fi
}

# ============================================================
# 0. PEMERIKSAAN AWAL
# ============================================================

# Pastikan skrip dijalankan dengan hak akses root (EUID 0)
[ "$EUID" -ne 0 ] && die "Jalankan skrip ini dengan perintah: sudo bash setup-vps.sh"

# Pastikan sistem menggunakan apt-get (Debian/Ubuntu) dan systemd
command -v apt-get >/dev/null 2>&1 || die "Sistem operasi tidak didukung (Wajib Debian/Ubuntu)"
command -v systemctl >/dev/null 2>&1 || die "Sistem ini membutuhkan systemd"

# ============================================================
# TAMPILAN PEMBUKA (HEADER)
# ============================================================

echo -e "${BLUE}====================================================${NC}"
echo -e "${GREEN}   Skrip Setup Awal VPS ${SCRIPT_VERSION} (Tony Teaches Tech)${NC}"
echo -e "${BLUE}====================================================${NC}"
echo
echo "Pada VPS yang masih baru, skrip ini akan:"
echo "- Membuat user baru (non-root)"
echo "- Mengamankan akses login SSH"
echo "- Memperbarui seluruh paket sistem"
echo "- Menginstal paket-paket penting yang direkomendasikan"
echo "- Mengaktifkan update keamanan otomatis"
echo "- Memblokir semua koneksi masuk kecuali SSH (Firewall)"

# ============================================================
# 1. PEMBUATAN USER BARU
# ============================================================

step "1/6" "Membuat user baru"

# Meminta input nama user baru dan memvalidasi formatnya
while true; do
    read -r -p "Masukkan nama user baru (default: noname): " NEW_USER </dev/tty

    # Jika kosong, gunakan nama default 'noname'
    if [ -z "${NEW_USER:-}" ]; then
        NEW_USER="noname"
        info "Menggunakan nama user default: noname"
    fi

    # Ubah semua huruf menjadi huruf kecil (lowercase)
    NEW_USER=$(echo "$NEW_USER" | tr '[:upper:]' '[:lower:]')

    # Tolak nama-nama bawaan sistem yang tidak boleh dipakai
    if [[ "$NEW_USER" =~ ^(root|admin|ubuntu|daemon)$ ]]; then
        info "Error: '$NEW_USER' adalah nama sistem yang tidak boleh dipakai. Silakan coba lagi."
        continue
    fi

    # Validasi format: harus diawali huruf kecil, tanpa spasi, maks 32 karakter
    if [[ ! "$NEW_USER" =~ ^[a-z][a-z0-9_-]{0,31}$ ]]; then
        info "Error: Format tidak valid. Harus diawali huruf dan tidak boleh mengandung spasi."
        continue
    fi

    break
done

# Cek apakah user sudah ada; jika belum, buat user baru beserta password-nya
if id "$NEW_USER" &>/dev/null; then
    info "User '$NEW_USER' sudah ada"
else
    adduser --gecos "" "$NEW_USER" </dev/tty \
        || die "Gagal membuat user '$NEW_USER'"
    info "Berhasil membuat user '$NEW_USER'"
fi

# Masukkan user baru ke grup sudo agar bisa menjalankan perintah administrator
usermod -aG sudo "$NEW_USER" \
    || die "Gagal menambahkan '$NEW_USER' ke grup sudo"

info "Berhasil menambahkan user '$NEW_USER' ke grup sudo"

ok

# ============================================================
# 2. PENGAMANAN AKSES SSH
# ============================================================

step "2/6" "Mengamankan akses SSH"

SSH_CONFIG="/etc/ssh/sshd_config"
SSH_BACKUP="/etc/ssh/sshd_config.bak"
SSH_DROP_IN="/etc/ssh/sshd_config.d/10-ttt.conf"

# Buat salinan cadangan (backup) konfigurasi SSH asli jika belum pernah dibuat
if [ ! -f "$SSH_BACKUP" ]; then
    cp "$SSH_CONFIG" "$SSH_BACKUP" \
        || die "Gagal membuat backup konfigurasi SSH"

    info "Backup konfigurasi SSH berhasil dibuat"
fi

# Buat file konfigurasi tambahan (drop-in) untuk memperketat keamanan SSH:
# - PermitRootLogin prohibit-password : Root tidak bisa login pakai password (hanya SSH key)
# - PasswordAuthentication yes        : User biasa masih bisa login pakai password
# - PubkeyAuthentication yes          : Mengizinkan login menggunakan SSH key
cat > "$SSH_DROP_IN" <<EOF || die "Gagal menulis file konfigurasi SSH"
PermitRootLogin prohibit-password
PasswordAuthentication yes
PubkeyAuthentication yes
EOF

# Uji konfigurasi SSH; jika tidak valid, hapus file drop-in agar akses tidak terkunci
if ! sshd -t; then
    rm -f "$SSH_DROP_IN"
    die "Konfigurasi SSH tidak valid"
fi

# Pastikan pengaturan PasswordAuthentication tidak tertimpa oleh file konfigurasi lain
if [ "$(sshd -T | awk '$1 == "passwordauthentication" {print $2}')" != "yes" ]; then
    rm -f "$SSH_DROP_IN"
    die "Pengaturan login password tertimpa oleh file konfigurasi SSH lain"
fi

# Restart layanan SSH agar konfigurasi baru langsung berlaku
systemctl restart ssh 2>/dev/null \
    || systemctl restart sshd \
    || die "Gagal me-restart layanan SSH"

info "Akses SSH berhasil diamankan dan di-restart"

ok

# ============================================================
# 3. PEMBARUAN SISTEM (SYSTEM UPDATE)
# ============================================================

step "3/6" "Memperbarui paket sistem"

# Perbarui daftar paket dari repositori
wait_for_apt
apt-get update -qq >> "$LOG_FILE" 2>&1 || die "Gagal memperbarui daftar paket (apt update)"
info "Daftar paket berhasil diperbarui"

# Upgrade seluruh paket terpasang secara otomatis tanpa prompt interaktif
# (opsi force-confdef & force-confold menjaga file konfigurasi lama agar tidak tertimpa)
wait_for_apt
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq \
    -o Dpkg::Options::="--force-confdef" \
    -o Dpkg::Options::="--force-confold" \
    </dev/null >> "$LOG_FILE" 2>&1 || die "Gagal meng-upgrade paket sistem"
info "Seluruh paket sistem berhasil diperbarui"

ok

# ============================================================
# 4. INSTALASI PAKET REKOMENDASI
# ============================================================

step "4/6" "Menginstal paket-paket penting yang direkomendasikan"

# Daftar paket penting: firewall (ufw), utilitas download/git, sertifikat SSL,
# perlindungan brute-force (fail2ban), dan monitor resource (htop)
PACKAGES="ufw curl wget git ca-certificates gnupg fail2ban htop"

wait_for_apt
DEBIAN_FRONTEND=noninteractive apt-get install -y $PACKAGES \
>> "$LOG_FILE" 2>&1 || die "Gagal menginstal paket rekomendasi"

# Aktifkan Fail2Ban agar langsung berjalan sekarang dan otomatis aktif saat booting
systemctl enable --now fail2ban >> "$LOG_FILE" 2>&1 \
    || die "Gagal mengaktifkan atau menjalankan Fail2Ban"

info "Berhasil menginstal paket-paket berikut:"
for pkg in $PACKAGES; do
    echo -e "   ${YELLOW}- $pkg${NC}"
done

ok

# ============================================================
# 5. PEMBARUAN KEAMANAN OTOMATIS
# ============================================================

step "5/6" "Mengaktifkan update keamanan otomatis"

# Instal paket unattended-upgrades untuk update keamanan otomatis di latar belakang
wait_for_apt
DEBIAN_FRONTEND=noninteractive apt-get install -y unattended-upgrades \
>> "$LOG_FILE" 2>&1 || die "Gagal menginstal unattended-upgrades"

# Atur opsi agar update otomatis langsung aktif tanpa perlu konfirmasi manual
echo unattended-upgrades unattended-upgrades/enable_auto_updates boolean true | debconf-set-selections \
    >> "$LOG_FILE" 2>&1 || die "Gagal mengatur konfigurasi unattended-upgrades"

# Terapkan konfigurasi unattended-upgrades secara non-interaktif
DEBIAN_FRONTEND=noninteractive dpkg-reconfigure -f noninteractive unattended-upgrades \
    >> "$LOG_FILE" 2>&1 \
    || die "Gagal mengaktifkan unattended-upgrades"

info "Update keamanan otomatis berhasil diaktifkan"

ok

# ============================================================
# 6. PENGATURAN FIREWALL (UFW)
# ============================================================

step "6/6" "Mengatur firewall UFW"

# Blokir semua koneksi masuk secara default demi keamanan
ufw default deny incoming >> "$LOG_FILE" 2>&1 || die "Gagal mengatur aturan blokir koneksi masuk pada UFW"
info "Aturan default diatur: Blokir semua koneksi masuk"

# Izinkan semua koneksi keluar dari server (misalnya untuk download/update)
ufw default allow outgoing >> "$LOG_FILE" 2>&1 || die "Gagal mengatur aturan izinkan koneksi keluar pada UFW"
info "Aturan default diatur: Izinkan semua koneksi keluar"

# Buka akses khusus untuk SSH agar Anda tetap bisa meremote server
ufw allow OpenSSH >> "$LOG_FILE" 2>&1 || die "Gagal menambahkan aturan SSH pada UFW"
info "Hanya mengizinkan koneksi masuk melalui SSH"

# Aktifkan firewall UFW tanpa meminta konfirmasi ulang (--force)
ufw --force enable >> "$LOG_FILE" 2>&1 || die "Gagal mengaktifkan firewall UFW"
info "Firewall UFW berhasil diaktifkan"

ok

# ============================================================
# RINGKASAN AKHIR & LANGKAH SELANJUTNYA
# ============================================================

echo -e "\n${BLUE}====================================================${NC}"
echo -e "${GREEN}            🎉 SETUP SELESAI                        ${NC}"
echo -e "${BLUE}====================================================${NC}\n"

# Ambil alamat IP server secara otomatis untuk panduan perintah login SSH
IP=$(ip route get 1.1.1.1 2>/dev/null | awk '{print $7; exit}')
[ -z "$IP" ] && IP=$(hostname -I | awk '{print $1}')
[ -z "$IP" ] && IP="IP_SERVER_ANDA"

echo "Panduan keamanan & pengaturan tambahan (swap, SSH key):"
echo -e "${GREEN}https://ttt.do/vps-setup${NC}\n"

echo "🚨 LANGKAH PENTING SELANJUTNYA:"
echo -e "⚠ Silakan keluar (logout) lalu login kembali menggunakan user baru.\n"

# Cek apakah update sistem mengharuskan server untuk restart (reboot)
if [ -f /var/run/reboot-required ]; then
    echo -e "${YELLOW}Server memerlukan restart (reboot) dan akan segera dimulai ulang...${NC}"
    echo -e "Setelah server menyala kembali, silakan login menggunakan: ${GREEN}ssh $NEW_USER@$IP${NC}\n"

    # Coba reboot server; jika masih ada proses yang menahan, ulangi setiap 5 detik
    until systemctl --check-inhibitors=yes reboot >> "$LOG_FILE" 2>&1; do
        info "Proses reboot masih tertahan. Mencoba lagi dalam 5 detik..."
        sleep 5
    done
else
    echo "1. Ketik 'exit' untuk keluar dari sesi root ini."
    echo -e "2. Login kembali menggunakan perintah: ${GREEN}ssh $NEW_USER@$IP${NC}\n"
fi