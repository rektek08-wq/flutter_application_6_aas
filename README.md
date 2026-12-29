# Klasik

Aplikasi jual beli **mobil & motor klasik** berbasis Flutter + Supabase untuk tugas AAS.
Tema Material 3 "Heritage Garage" (hijau tua, kuningan, gading hangat).

> **Status: Fase 3 selesai.** Semua fitur inti sudah berjalan: katalog publik
> dengan pencarian/filter/urutan, detail kendaraan, registrasi & login,
> lengkapi/edit profil, pasang & kelola iklan (1–3 foto), favorit, serta
> tombol hubungi penjual via WhatsApp.

## Fitur

**Fase 1**

- **Katalog publik** — daftar kendaraan terbaru (maks. 100), pull-to-refresh,
  state loading (skeleton), kosong, dan error dengan tombol coba lagi.
- **Detail kendaraan** — galeri foto, harga Rupiah, tahun/kota/tanggal pasang,
  spesifikasi (cc, transmisi, status surat, kondisi), deskripsi, dan kartu penjual.
- **Login** — email + password lewat Supabase Auth, error dalam Bahasa
  Indonesia, sesi otomatis dipulihkan saat aplikasi dibuka.
- **Panduan setup** — bila `env.json` belum diisi, aplikasi menampilkan layar
  panduan alih-alih error.

**Fase 2**

- **Registrasi** — nama lengkap, email, password + konfirmasi; nama dikirim
  lewat metadata sehingga trigger `handle_new_user` langsung membuat profil.
- **Lengkapi Profil** — `AuthGate` mengarahkan pengguna yang baru masuk dan
  profilnya belum lengkap (kota/WhatsApp kosong) ke layar ini sebelum bisa
  mengakses beranda. Nomor WhatsApp dinormalkan ke format `62...`.
- **Edit Profil & tab Profil** — menampilkan nama, email, kota, WhatsApp
  (format `+62 812-3456-7890`), tombol edit, pull-to-refresh, dan logout.
- **Pasang & Edit Iklan dengan 1–3 foto** — form yang sama dipakai untuk
  membuat dan mengubah iklan; foto lama bisa dihapus, foto baru bisa
  ditambahkan hingga total 3 foto. Foto pertama menjadi sampul.
- **Iklan Saya** — daftar iklan milik pengguna dengan aksi:
  - **Edit** (prefill data + kelola foto),
  - **Tandai Terjual / Tandai Tersedia**,
  - **Hapus** dengan konfirmasi (baris `vehicle_images`/`favorites` ikut
    terhapus cascade dan file foto dibersihkan dari Storage).
  Katalog otomatis disegarkan setelah aksi.

**Fase 3**

- **Pencarian katalog** — kata kunci dicari di judul, kota, dan deskripsi
  (case-insensitive, server-side). Permintaan ditunda 350 ms saat mengetik
  (debounce), respons lama yang datang terlambat diabaikan, dan tombol hapus
  pencarian tersedia di kolom cari.
- **Filter katalog** — kategori (mobil/motor), status (tersedia/terjual),
  kondisi (original/restorasi/bahan), rentang harga, dan rentang tahun dalam
  satu bottom sheet dengan validasi (harga/tahun minimum tidak boleh melebihi
  maksimum, tahun 1900–tahun berjalan). Filter aktif tampil sebagai chip yang
  bisa dihapus satu per satu atau sekaligus lewat "Hapus filter".
- **Urutan katalog** — Terbaru, Harga Terendah, Harga Tertinggi, Tahun
  Terbaru, Tahun Terlama; dikerjakan di server dan tetap akurat walau hasil
  melebihi batas 100 baris.
- **State kosong kontekstual** — "Kendaraan tidak ditemukan" + tombol Reset
  Pencarian saat filter/pencarian tidak menghasilkan apa-apa, berbeda dari
  "Belum ada kendaraan klasik" saat katalog memang kosong.
- **Favorit** — ikon hati di kartu katalog, halaman detail, dan tab Favorit.
  Tamu diarahkan masuk lebih dulu lewat layar login. Perubahan bersifat
  optimistis (ikon langsung berubah) dan dikembalikan bila gagal; daftar
  favorit bisa ditarik untuk dimuat ulang; badge jumlah favorit tampil di
  navigasi bawah. Favorit yang kendaraannya dihapus ikut hilang (cascade).
- **Hubungi via WhatsApp** — bilah bawah di halaman detail berisi tombol
  "Hubungi via WhatsApp" yang membuka `https://wa.me/<nomor>?text=...` dengan
  pesan pembuka berisi nama penjual, judul iklan, dan harga. Tombol tidak
  tampil untuk pemilik iklan atau bila nomor WhatsApp penjual belum valid;
  nomor penjual di kartu detail ditampilkan dalam format `+62 ...`. Kegagalan
  membuka tautan ditampilkan lewat snackbar.

## Teknologi

| Kebutuhan | Paket |
| --- | --- |
| Backend | `supabase_flutter` (Auth, Postgres, Storage) |
| State management | `provider` (`ChangeNotifier`) |
| Format | `intl` (Rupiah & tanggal Indonesia) |
| Foto | `image_picker`, `cached_network_image` |
| Tautan eksternal | `url_launcher` (tombol WhatsApp) |

## Struktur Proyek

```
lib/
  main.dart                  # inisialisasi Supabase / layar setup
  app.dart                   # MultiProvider + MaterialApp
  config/                    # supabase_config.dart, app_theme.dart
  models/                    # profile, vehicle, vehicle_image, vehicle_enums, catalog_query
  services/                  # auth, profile, vehicle, storage, favorite, external_link
  providers/                 # auth, catalog, vehicle_detail, listing_form, my_listings, favorites
  screens/                   # auth_gate, main_shell, auth/ (login, register),
                             # catalog/, vehicle/, listing/ (form, flow, my_listings),
                             # favorites/ (favorites_screen, favorite_flow),
                             # profile/ (profile, complete, edit), setup_required_screen
  widgets/                   # vehicle_card, catalog_filter_sheet, contact_seller_bar,
                             # vehicle_gallery, profile_form, dll.
  utils/                     # formatters, validators, phone_utils, whatsapp_utils, error_mapper
supabase/
  schema.sql                 # tabel, trigger, RLS, bucket + policy Storage
test/                        # unit test utils & models + widget test
```

Widget/build tidak pernah memanggil Supabase langsung; semua akses data lewat
`services/` dan state dikelola `providers/`.

## Persiapan Supabase (wajib, sekali saja)

1. Buat project di [supabase.com](https://supabase.com).
2. Buka **SQL Editor**, tempel seluruh isi `supabase/schema.sql`, lalu **Run**.
   Script ini membuat tabel `profiles`, `vehicles`, `vehicle_images`, `favorites`,
   trigger `handle_new_user` & `updated_at`, RLS + policy, serta bucket Storage
   `vehicle-photos` (public, maks. 5 MB, JPG/PNG/WebP).
3. Buka **Authentication → Providers → Email**:
   - Bila **Confirm email** dimatikan (disarankan untuk demo/tugas), pengguna
     yang mendaftar lewat aplikasi langsung masuk dan diarahkan ke layar
     "Lengkapi Profil".
   - Bila **Confirm email** dinyalakan, pendaftaran berhasil tetapi pengguna
     harus memverifikasi email lebih dulu sebelum bisa masuk; aplikasi
     menampilkan pesan untuk mengecek kotak masuk.
4. Registrasi akun bisa langsung dari aplikasi (tombol **Daftar** di layar
   Masuk). Akun uji tambahan tetap bisa dibuat manual lewat
   **Authentication → Users → Add user → Create new user** (centang *Auto
   Confirm User*).
5. Ambil kredensial di **Project Settings → API**:
   - `SUPABASE_URL` = Project URL
   - `SUPABASE_PUBLISHABLE_KEY` = Publishable key (boleh memakai anon key lama)

> Jangan pernah menaruh `service_role` / secret key di aplikasi Flutter maupun
> di `env.json`. Aplikasi hanya membutuhkan URL + publishable key.

## Konfigurasi `env.json`

Salin template lalu isi nilainya (file `env.json` sudah masuk `.gitignore`):

```powershell
Copy-Item env.example.json env.json
```

```json
{
  "SUPABASE_URL": "https://xxxxxxxx.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
}
```

## Menjalankan

```powershell
flutter pub get
flutter run --dart-define-from-file=env.json
```

Contoh target lain:

```powershell
flutter run -d chrome --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json
```

Tanpa `--dart-define-from-file=env.json`, aplikasi akan menampilkan layar panduan
"Konfigurasi Supabase belum lengkap".

## Pengujian & Analisis

```powershell
flutter analyze
flutter test
```

Test mencakup validator form (termasuk konfirmasi password), normalisasi &
format tampilan nomor WhatsApp, format Rupiah/tanggal/cc, pemetaan error,
parsing `Vehicle.fromJson`, `VehicleDraft.toUpdateJson`, `Vehicle.copyWith`,
model `Profile`, model `CatalogQuery` (sanitasi kata kunci, filter aktif,
rentang harga/tahun), pembentuk tautan & pesan WhatsApp, provider
`ListingFormProvider`, `CatalogProvider` (debounce pencarian, error, reset),
`FavoritesProvider` (muat, toggle optimistis, rollback, ganti pengguna), serta
widget `StatusBadge`, `VehicleCard` (termasuk tombol hati), bottom sheet
filter/urutan, `ContactSellerBar`, `ProfileForm`, `ErrorView`, `EmptyView`,
dan layar panduan setup.

## Catatan Implementasi

- Query iklan memakai FK hint `profiles!vehicles_seller_id_fkey(...)` karena
  embed `profiles` ambigu (ada relasi langsung `seller_id` dan relasi
  many-to-many lewat `favorites`); tanpa hint PostgREST membalas HTTP 300.
- Saat edit iklan, baris foto lama yang dihapus diproses **sebelum** baris
  foto baru di-insert agar trigger batas 3 foto tidak menolak penggantian
  foto ketika slot sudah penuh.
- Jika unggah foto baru atau sinkronisasi `vehicle_images` gagal saat edit,
  file baru yang sempat terunggah langsung dihapus kembali. Perubahan teks
  yang sudah terlanjur tersimpan tidak di-rollback (pengguna bisa mencoba
  simpan lagi). Kegagalan menghapus file lama setelah DB tersimpan tidak
  membatalkan penyimpanan; file yatim bisa dibersihkan dari dashboard Storage.
- Pencarian memakai `or=(title.ilike.*kata*,city.ilike.*kata*,description.ilike.*kata*)`.
  Kata kunci dibersihkan lebih dulu (hanya huruf, angka, dan spasi) agar
  karakter seperti koma, kurung, kutip, atau wildcard tidak merusak atau
  menyalahgunakan sintaks filter PostgREST.
- Daftar favorit diambil lewat embed `favorites` → `vehicles` dengan FK hint
  yang sama, diurutkan dari `favorites.created_at` terbaru. Simpan favorit
  memakai `upsert` dengan `ignoreDuplicates: true` pada konflik
  `(user_id, vehicle_id)` sehingga menekan hati dua kali tidak error.
- `FavoritesProvider` menyimpan `Future` pemuatan yang sedang berjalan agar
  alur "login lalu simpan favorit" menunggu data favorit selesai dimuat dan
  tidak salah menghapus favorit yang sudah ada.
- Tombol WhatsApp memakai `launchUrl(uri, mode: LaunchMode.externalApplication)`
  tanpa `canLaunchUrl` (peluncuran `https` tidak memerlukan deklarasi
  `<queries>` di Android); nilai `false` atau exception ditangani dengan
  snackbar. `ExternalLinkService` dibungkus lewat Provider agar bisa diganti
  palsu saat pengujian, dan `ContactSellerBar` menerima fungsi peluncur dari
  layar sehingga widget tidak memanggil plugin secara langsung.
- Di web, `LaunchMode.externalApplication` membuka WhatsApp di tab baru.

## Catatan Keamanan

- RLS aktif untuk keempat tabel:
  - `profiles`: dibaca publik (nama, kota, WhatsApp penjual), diubah hanya pemilik.
  - `vehicles` & `vehicle_images`: dibaca publik, ditulis/dihapus hanya pemilik.
  - `favorites`: hanya pemilik yang bisa melihat dan mengubah.
- Storage `vehicle-photos`: objek diunggah ke path `{auth.uid()}/{vehicleId}/...`;
  policy insert/update/delete mensyaratkan folder pertama = UID pengguna.
  Bucket bersifat public untuk unduhan, tetapi objek tidak bisa di-list orang lain.
- Saat membuat iklan, kegagalan di tengah proses akan membersihkan foto dan baris
  `vehicles` yang sempat dibuat (compensating action).
- Kolom `profiles` sengaja tidak memuat email/data sensitif karena dapat dibaca publik.

## Batasan Saat Ini

- Katalog mengambil maksimal 100 hasil per permintaan (belum ada paginasi /
  infinite scroll).
- Pencarian bersifat potongan kata persis (`ilike`), belum mendukung typo
  tolerance atau pencarian lintas sinonim.
- Jumlah foto dibatasi 3 per kendaraan oleh trigger database; urutan foto belum
  bisa diubah manual (foto pertama yang dipertahankan menjadi sampul; hapus
  lalu tambahkan lagi untuk mengganti sampul).
- Edit profil belum mencakup ganti email/password/reset password.
- Validasi tahun di aplikasi (form iklan, filter, dan database) memakai tahun
  berjalan untuk input pengguna; CHECK database mengizinkan hingga 2100.
- Tombol WhatsApp mengandalkan nomor penjual yang tersimpan di profil; bila
  penjual belum mengisi nomor valid, tombol tidak ditampilkan.

## Roadmap

- Paginasi / muat lebih banyak untuk katalog besar.
- Ubah urutan foto iklan dan kelola banyak foto.
- Notifikasi atau pesan internal (di luar WhatsApp).
- Ganti email/password dan reset password dari dalam aplikasi.
