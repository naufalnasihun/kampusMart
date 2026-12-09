# Nongkrongin Univ

Aplikasi pemesanan kantin kampus (Flutter) + REST API Node.js/Express + MySQL.
Mendukung tiga role: **admin**, **kasir**, dan **customer**.

## Struktur

- `lib/` — aplikasi Flutter.
- `server/` — backend Node.js, REST API, Socket.IO, migrasi & seed MySQL.
- `test/` — unit/widget test Flutter.
- `server/test/` — unit test backend (`node:test`).

Folder `backend_laravel/`, `server/models/`, dan aset yang tidak terpakai sudah dihapus.

## Splash screen

- `lib/main.dart` — entry point, memasang `SplashScreen` sebagai halaman awal.
- `lib/splash_screen.dart` — animasi opening (background, logo bounce, dekorasi
  berputar, judul/tagline fade-slide, loading bar kuning).
- `assets/Nongkrongin Univ Campus Hangout.png` — logo utama splash (ditampilkan
  utuh di dalam kartu putih).
- Durasi animasi ±4,2 detik. Validasi sesi berjalan paralel (maks. 3 detik),
  lalu aplikasi otomatis masuk ke halaman sesuai role atau halaman login.
- Animasi memakai `AnimationController`, `TickerProviderStateMixin`,
  `FadeTransition`, `ScaleTransition`, `SlideTransition`, dan `LayoutBuilder`.
  Ukuran logo/loading bar mengikuti lebar layar.

Logo juga dipakai sebagai ikon aplikasi lewat `flutter_launcher_icons`
(konfigurasi di `pubspec.yaml`).

## Foto menu lokal di build

Foto hasil upload admin pada mode demo hanya tersimpan di perangkat/browser.
Agar foto ikut terbawa di APK/web hasil build:

1. Simpan foto ke `assets/menu/` (JPG/PNG/WEBP, sebaiknya < 1 MB).
2. Path asset otomatis terbaca karena `assets/menu/` sudah terdaftar di
   `pubspec.yaml`.
3. Isi foto menu dengan path asset, misalnya `assets/menu/ayam-geprek.jpg`.
   Bisa lewat kolom URL di form admin, atau default di `lib/app_store.dart`.
4. Build ulang aplikasi.

Loader `lib/widgets/menu_picture.dart` mendukung gambar asset, data URL hasil
upload lokal, dan URL jaringan. Foto asset bersifat statis: mengubahnya perlu
build ulang.

## Mode aplikasi

Default aplikasi berjalan **online** memakai backend produksi
(`https://kampusmart-api-production.up.railway.app/api`) agar data sinkron
antar perangkat (HP customer ↔ laptop kasir).

Override saat development:

```bash
# Backend lokal
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api

# Mode demo offline (tanpa backend, data hanya di perangkat ini)
flutter run --dart-define=USE_MOCK=true
```

- Emulator Android: `http://10.0.2.2:3000/api`
- Web/desktop: `http://localhost:3000/api`
- Perangkat fisik (server lokal): ganti dengan IP LAN komputer server.

## Menjalankan backend

1. Buat database MySQL (mis. `nongkrongin`). Tabel, kolom baru, index, dan seed
   dibuat otomatis saat server pertama kali dijalankan.
2. Salin `server/.env.example` menjadi `server/.env`, lalu isi kredensial DB.
3. Jalankan:

```bash
cd server
npm install
npm start
```

Health check: `GET http://localhost:3000/api/health`.

### Variabel penting

| Variabel | Keterangan |
| --- | --- |
| `AUTH_SECRET` | **Wajib di production.** String acak panjang untuk menandatangani token. Server menolak start jika `NODE_ENV=production` dan nilai ini kosong. |
| `NODE_ENV` | Set `production` saat deploy. |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | Membuat admin pertama saat tabel `users` masih kosong. |
| `SEED_DEMO_DATA` | Seed akun demo hanya jika `true`. Default `true` di luar production. |
| `MYSQL_URL` / `DATABASE_URL` | Alternatif kredensial DB (Railway menyediakan otomatis). |
| `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME` | Konfigurasi DB terpisah. |
| `CORS_ORIGIN` | Origin frontend yang diizinkan (opsional). |

**Jangan memakai akun demo di production.** Buat admin dari env, lalu ganti
password bila perlu. Kode reset password tidak pernah dikembalikan ke client;
di development kode dicetak di log server. Untuk production, integrasikan
pengiriman email pada titik yang sudah disediakan.

### Deploy Railway

1. Set **Root Directory** service ke `server/` (bukan root repo Flutter).
2. Tambahkan MySQL service dan hubungkan `MYSQL_URL`.
3. Set `NODE_ENV=production`, `AUTH_SECRET`, dan kredensial admin.
4. Start command: `npm start`.

## Keamanan & konsistensi data

- Semua endpoint data memakai token Bearer. Socket.IO diautentikasi lewat
  handshake token; room ditentukan server.
- Token disimpan di secure storage platform (Android Keystore / iOS Keychain /
  Windows Credential Manager), bukan di `SharedPreferences`. Token lama dari
  versi sebelumnya dimigrasikan otomatis lalu dihapus dari plaintext.
  Auto-backup Android dimatikan agar kunci secure storage tidak rusak saat
  restore perangkat lain.
- Role diperiksa di server. Registrasi publik selalu menjadi `customer`;
  admin membuat user lain melalui endpoint admin.
- Harga, stok, voucher, dan poin dihitung ulang server saat order dibuat.
- Stok dikurangi dalam transaksi. Pembatalan mengembalikan stok, poin, dan
  penggunaan voucher.
- Poin hanya diberikan sekali saat status menjadi `selesai` (idempoten).
- Voucher dicatat di `voucher_usages`; satu customer tidak bisa memakai
  voucher yang sama berulang kali.
- Bukti bayar dan gambar menu disimpan sebagai BLOB di tabel
  `uploaded_files`, lalu disajikan lewat `/api/uploads/:id`, sehingga tetap
  tersedia setelah redeploy (tanpa disk ephemeral).
- Pagination tersedia lewat query `limit` dan `offset`.

## Test

Flutter:

```bash
flutter analyze
flutter test
```

Backend:

```bash
cd server
npm test
```

Test backend mencakup token auth, kedaluwarsa token, aturan voucher, poin,
dan transisi status.
