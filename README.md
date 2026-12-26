# Panduan Penggunaan Script Setup VPS (`setup-vps.sh` & `setup-docker.sh`)

Dokumen ini menjelaskan persamaan dan perbedaan antara **`setup-vps.sh`** dan **`setup-docker.sh`**, panduan memilih script yang tepat, serta tutorial lengkap cara menjalankannya di VPS Ubuntu atau Debian (baik langsung dari **GitHub** maupun upload manual dari komputer).

🔗 **Repositori GitHub:** [https://github.com/nandanmuliawan/SETUP-VPS](https://github.com/nandanmuliawan/SETUP-VPS)  
👏 **Credit Pembuat Asli:** Diadaptasi dan diterjemahkan ke Bahasa Indonesia dari repositori asli [**Tony Teaches Tech (`tonyflo/ttt-vps-scripts`)**](https://github.com/tonyflo/ttt-vps-scripts).

---

## ⚡ Cara Cepat (Download & Jalankan Langsung dari GitHub)

Login ke VPS baru Anda sebagai `root` (`ssh root@IP_VPS_ANDA`), lalu jalankan **salah satu** perintah di bawah ini:

* **Opsi 1 — Setup Keamanan VPS + Docker (`setup-docker.sh`):**
  ```bash
  curl -fsSL https://raw.githubusercontent.com/nandanmuliawan/SETUP-VPS/main/setup-docker.sh -o setup-docker.sh && sed -i 's/\r$//' setup-docker.sh && sudo bash setup-docker.sh
  ```

* **Opsi 2 — Setup Keamanan VPS Saja Tanpa Docker (`setup-vps.sh`):**
  ```bash
  curl -fsSL https://raw.githubusercontent.com/nandanmuliawan/SETUP-VPS/main/setup-vps.sh -o setup-vps.sh && sed -i 's/\r$//' setup-vps.sh && sudo bash setup-vps.sh
  ```

*(Jika `curl` belum terpasang di VPS minimal Anda, ganti `curl -fsSL ... -o namafile.sh` dengan `wget -qO namafile.sh ...` seperti dijelaskan pada Bagian 3 di bawah).*

---

## 1. Harus Pakai Kedua Script atau Hanya Salah Satu?

> **Jawaban Singkat: CUKUP GUNAKAN SALAH SATU SAJA.** Anda **tidak perlu** menjalankan kedua script ini di VPS yang sama.

**Alasannya:**
Isi dari `setup-docker.sh` sebenarnya sudah mencakup **100% seluruh fitur keamanan dan pengaturan dasar** yang ada di dalam `setup-vps.sh`, hanya saja ditambah **1 langkah ekstra** di bagian akhir untuk menginstal **Docker Engine & Docker Compose**.

### Panduan Memilih Script:
* **Pilih `setup-vps.sh` saja** jika:
  * Anda hanya ingin mengamankan VPS baru tanpa menggunakan Docker.
  * Anda berencana menginstal web server/aplikasi secara langsung di OS (*bare-metal*), misalnya Nginx, Apache, PHP, Node.js, MySQL/PostgreSQL, atau ingin memasang control panel tertentu yang tidak membutuhkan Docker sebelumnya.
* **Pilih `setup-docker.sh` saja** jika:
  * Anda ingin mengamankan VPS baru **sekaligus** menyiapkan server untuk menjalankan aplikasi menggunakan **Docker / Docker Compose** (misalnya untuk deploy aplikasi web, Portainer, n8n, database di container, dll).

> **Catatan:** Bagaimana jika Anda sudah terlanjur menjalankan `setup-vps.sh`, lalu di kemudian hari berubah pikiran ingin memasang Docker dengan `setup-docker.sh`?
> **Tetap aman!** Kedua script ini bersifat *idempoten* (aman dijalankan berulang kali). Jika `setup-docker.sh` dijalankan menyusul, pengaturan yang sudah ada tidak akan rusak dan script akan otomatis menambahkan instalasi Docker untuk user Anda.

---

## 2. Persamaan & Perbedaan Kedua Script

Kedua script dirancang khusus untuk VPS baru berbasis **Ubuntu** atau **Debian** (yang menggunakan `apt-get` dan `systemd`).

### Tabel Perbandingan Fitur

| Tahap | Fitur / Pengaturan | `setup-vps.sh` (6 Langkah) | `setup-docker.sh` (7 Langkah) |
| :---: | :--- | :---: | :---: |
| **0** | Pemeriksaan akses `root`, dukungan OS Debian/Ubuntu (`apt-get`), & `systemd` | ✅ Ada | ✅ Ada |
| **1** | Membuat user baru (non-root), mengatur password, & menambahkan ke grup `sudo` | ✅ Ada | ✅ Ada |
| **2** | Mengamankan SSH (mematikan login `root` via password, backup konfigurasi SSH) | ✅ Ada | ✅ Ada |
| **3** | Update & upgrade seluruh paket sistem ke versi terbaru | ✅ Ada | ✅ Ada |
| **4** | Instalasi paket penting (`ufw`, `curl`, `wget`, `git`, `gnupg`, `htop`, dll) & `fail2ban` | ✅ Ada | ✅ Ada |
| **5** | Mengaktifkan update keamanan otomatis (`unattended-upgrades`) | ✅ Ada | ✅ Ada |
| **6** | Mengaktifkan Firewall UFW (blokir semua port masuk kecuali SSH) | ✅ Ada | ✅ Ada |
| **7** | Instalasi **Docker Engine + Buildx + Docker Compose** & akses grup `docker` tanpa `sudo` | ❌ **Tidak Ada** | ✅ **Ada** |
| **Akhir** | Deteksi IP VPS, panduan login ulang, & auto-reboot jika dibutuhkan sistem | ✅ Ada | ✅ Ada |

**Kesimpulan Persamaan:**
Langkah **0 sampai 6** pada kedua script adalah **sama persis**, termasuk lokasi penyimpanan catatan log instalasinya di `/var/log/vps-setup.log`.

---

## 3. Tutorial Cara Menggunakan Script di VPS

Sebelum memulai, pastikan Anda sudah memiliki:
1. **VPS dengan OS Ubuntu atau Debian** (disarankan VPS yang masih baru/*fresh install*).
2. **Alamat IP VPS** dan **password `root`** (atau akses SSH Key ke `root`) dari penyedia VPS Anda.

---

### Langkah 1: Masukkan / Download Script ke VPS

Pilih **salah satu** dari tiga cara berikut (sesuaikan nama file `setup-docker.sh` atau `setup-vps.sh` dengan kebutuhan Anda):

#### Cara A — Download Langsung dari GitHub di Terminal VPS (Paling Praktis & Direkomendasikan)
1. Login ke VPS Anda melalui PowerShell / CMD / Terminal:
   ```powershell
   ssh root@IP_VPS_ANDA
   ```
2. Unduh file script langsung dari repositori GitHub menggunakan **`curl`** atau **`wget`**:

   * **Menggunakan `curl`:**
     ```bash
     # Untuk Setup VPS + Docker:
     curl -fsSLO https://raw.githubusercontent.com/nandanmuliawan/SETUP-VPS/main/setup-docker.sh

     # ATAU untuk Setup VPS tanpa Docker:
     curl -fsSLO https://raw.githubusercontent.com/nandanmuliawan/SETUP-VPS/main/setup-vps.sh
     ```

   * **Alternatif menggunakan `wget`** *(jika `curl` belum terpasang di VPS)*:
     ```bash
     # Untuk Setup VPS + Docker:
     wget https://raw.githubusercontent.com/nandanmuliawan/SETUP-VPS/main/setup-docker.sh

     # ATAU untuk Setup VPS tanpa Docker:
     wget https://raw.githubusercontent.com/nandanmuliawan/SETUP-VPS/main/setup-vps.sh
     ```

   * **Alternatif mengunduh seluruh repositori dengan `git clone`** *(jika `git` sudah terpasang)*:
     ```bash
     git clone https://github.com/nandanmuliawan/SETUP-VPS.git
     cd SETUP-VPS
     ```

   > **Catatan:** Pastikan repositori GitHub berstatus **Public** agar URL `raw.githubusercontent.com` dapat diakses langsung tanpa autentikasi token.

#### Cara B — Upload File dari Komputer Windows menggunakan `scp`
1. Buka **PowerShell** atau **Command Prompt** di komputer Windows Anda.
2. Jalankan perintah `scp` berikut untuk mengirim file lokal ke VPS (ganti `IP_VPS_ANDA` dengan IP server Anda):

   * **Jika memilih `setup-docker.sh`:**
     ```powershell
     scp "D:\SETUP VPS\setup-docker.sh" root@IP_VPS_ANDA:/root/
     ```
   * **Jika memilih `setup-vps.sh`:**
     ```powershell
     scp "D:\SETUP VPS\setup-vps.sh" root@IP_VPS_ANDA:/root/
     ```
3. Ketik `yes` jika muncul konfirmasi *fingerprint* SSH pertama kali, lalu masukkan password `root` VPS Anda.
4. Setelah file terkirim, login ke VPS Anda:
   ```powershell
   ssh root@IP_VPS_ANDA
   ```

#### Cara C — Copy-Paste Langsung di Dalam Terminal VPS (`nano`)
1. Login ke VPS Anda melalui PowerShell / CMD / PuTTY:
   ```powershell
   ssh root@IP_VPS_ANDA
   ```
2. Buat file baru di VPS menggunakan editor `nano`:
   ```bash
   nano setup-docker.sh
   ```
   *(atau `nano setup-vps.sh` jika memilih script tanpa Docker)*
3. Buka file script di komputer Windows Anda, salin (**Copy / `Ctrl+C`**) seluruh isinya, lalu tempel (**Klik Kanan** di terminal) ke dalam `nano`.
4. Simpan dan keluar dari `nano`: tekan **`Ctrl + O`**, tekan **`Enter`**, lalu tekan **`Ctrl + X`**.

---

### Langkah 2: Rapikan Format File & Jalankan Script

Karena file dibuat/diedit di sistem operasi Windows, karakter baris baru (*line ending* `CRLF`) perlu dibersihkan terlebih dahulu di Linux agar tidak muncul error `\r: command not found`.

Di dalam terminal VPS Anda, jalankan perintah berikut secara berurutan:

* **Jika menggunakan `setup-docker.sh`:**
  ```bash
  sed -i 's/\r$//' setup-docker.sh
  chmod +x setup-docker.sh
  sudo bash setup-docker.sh
  ```

* **Jika menggunakan `setup-vps.sh`:**
  ```bash
  sed -i 's/\r$//' setup-vps.sh
  chmod +x setup-vps.sh
  sudo bash setup-vps.sh
  ```

---

### Langkah 3: Ikuti Pertanyaan Interaktif di Layar

Saat script mulai berjalan, Anda hanya perlu mengisi input pada **Tahap 1 (Membuat user baru)**:

1. **Masukkan nama user baru:**
   ```text
   Masukkan nama user baru (default: noname):
   ```
   Ketik nama username yang Anda inginkan (huruf kecil tanpa spasi, contoh: `muliawan`, dan jangan gunakan nama terlarang seperti `root`, `admin`, `ubuntu`, `daemon`), lalu tekan **`Enter`**.
2. **Buat password untuk user baru:**
   ```text
   New password:
   Retype new password:
   ```
   Ketik password yang kuat untuk user baru Anda lalu tekan **`Enter`**, kemudian ketik ulang password yang sama.
   > **Info:** Saat mengetik password di Linux, karakter/bintang (`*`) memang **tidak akan tampil di layar** demi keamanan. Tetap ketik password Anda lalu tekan `Enter`.
3. **Tunggu hingga seluruh tahapan selesai:**
   Setelah password dibuat, seluruh tahap berikutnya (`2` sampai selesai) akan berjalan **100% otomatis** tanpa perlu input lagi. Proses update sistem dan instalasi biasanya memakan waktu sekitar **1–5 menit** tergantung kecepatan VPS.

---

### Langkah 4: Login Ulang Menggunakan User Baru (Wajib!)

Setelah muncul pesan **`🎉 SETUP SELESAI`**:

1. Jika server membutuhkan *restart* (muncul pesan *Server memerlukan restart*), tunggu sekitar 30–60 detik hingga VPS selesai menyala kembali. Jika tidak butuh *restart*, ketik `exit` untuk keluar dari sesi `root`.
2. Login kembali ke VPS menggunakan **user baru** yang tadi Anda buat (ganti `namauser` dan `IP_VPS_ANDA`):
   ```powershell
   ssh namauser@IP_VPS_ANDA
   ```
   > ⚠️ **PENTING:** Setelah script selesai, **login langsung sebagai `root` menggunakan password sudah dinonaktifkan** demi keamanan server dari serangan peretas. Mulai sekarang, selalu login menggunakan **user baru** Anda, dan tambahkan `sudo` di depan perintah jika membutuhkan hak akses administrator.

---

## 4. Verifikasi & Tips Tambahan Setelah Setup

Setelah berhasil login dengan **user baru**, Anda dapat mengecek apakah semuanya berjalan normal:

1. **Cek akses `sudo` dan status Firewall UFW:**
   ```bash
   sudo ufw status
   ```
   *(Masukkan password user baru Anda. Pastikan statusnya `active` dan `OpenSSH` berstatus `ALLOW`).*

2. **Cek Docker & Docker Compose (Khusus `setup-docker.sh`):**
   ```bash
   docker --version
   docker compose version
   docker ps
   ```
   *(Perintah di atas sudah bisa dijalankan langsung oleh user baru tanpa perlu mengetik `sudo`).*

3. **Cara Membuka Port Web Server di Firewall (HTTP & HTTPS):**
   Secara bawaan, script menutup semua port masuk kecuali SSH (`22`). Jika nantinya Anda menjalankan website atau reverse proxy (Nginx / Caddy / Traefik), buka port `80` dan `443` dengan perintah:
   ```bash
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   sudo ufw reload
   ```

4. **Melihat Detail Log Instalasi (Jika Terjadi Error):**
   Seluruh riwayat proses instalasi tersimpan rapi di file log dan dapat dilihat kapan saja dengan perintah:
   ```bash
   cat /var/log/vps-setup.log
   ```

---

## 5. Credit & Penghargaan

Kedua script di dalam repositori ini (`setup-vps.sh` dan `setup-docker.sh`) aslinya dibuat oleh **Tony Teaches Tech**, kemudian komentar penjelasan serta pesan output-nya diterjemahkan ke dalam Bahasa Indonesia agar lebih mudah dipahami.

* **Repositori GitHub Asli:** [tonyflo/ttt-vps-scripts](https://github.com/tonyflo/ttt-vps-scripts)
* **Pembuat Asli (Original Author):** [Tony Teaches Tech (`@tonyflo`)](https://github.com/tonyflo)
* **Panduan Resmi & Langkah Lanjutan (Swap, SSH Keys, dll):** [https://ttt.do/vps-setup](https://ttt.do/vps-setup)
* **YouTube Channel:** [Tony Teaches Tech](https://www.youtube.com/@TonyTeachesTech)
