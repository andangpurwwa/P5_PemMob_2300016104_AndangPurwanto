# PemrogramanMobile-P5-Starter: KulinerHunt

Starter project **Praktikum 5: Peta Interaktif dan REST API**. KulinerHunt adalah aplikasi tempat mahasiswa berbagi rekomendasi tempat makan di peta.

Kode Langkah 1–6 dari modul **sudah ditulis** di repo ini. Tugasmu adalah mengerjakan **Tugas Praktikum 5**. Setiap bagian yang harus diubah ditandai komentar `// TODO(...)` di dalam kode.

| Teknologi | Package | Fungsi |
|---|---|---|
| OpenStreetMap | `flutter_map` ^8.3.2 | Widget peta |
| Koordinat | `latlong2` ^0.10.1 | Tipe data `LatLng` |
| GPS | `geolocator` ^14.1.1 | Membaca lokasi perangkat |
| REST API (MockAPI) | `http` ^1.6.0 | GET dan POST data lokasi |

---

## 1. Persiapan

| Kebutuhan | Keterangan |
|---|---|
| Flutter SDK | versi stable terbaru, cek dengan `flutter doctor` |
| Editor | VS Code (ekstensi Flutter + Dart) atau Android Studio |
| Perangkat uji | **HP Android dengan USB debugging** (sangat disarankan karena memakai GPS). Bisa juga emulator (atur lokasi lewat *Extended controls → Location*) atau Chrome (izinkan akses lokasi di browser). |
| URL MockAPI kelas | dari dosen/asisten |
| Git + akun GitHub | untuk mengumpulkan hasil |

## 2. Cara Memulai

```bash
# 1. Clone starter ini
git clone https://github.com/MuhammadIbnuA/PemrogramanMobile-P5-Starter.git
cd PemrogramanMobile-P5-Starter

# 2. Ambil package
flutter pub get

# 3. Jalankan di HP Android (atau: flutter run -d chrome)
flutter run
```

Sebelum mengerjakan tugas, selesaikan **2 langkah persiapan** berikut (dicari dengan `TODO(Persiapan)`):

| File | Yang diubah |
|---|---|
| `lib/services/api_service.dart` | Ganti `_baseUrl` dengan **URL MockAPI kelas**. URL bawaan hanyalah contoh dari modul dan berisi koordinat acak. |
| `lib/pages/map_page.dart` | Ganti `_initialCenter` dengan **koordinat kampus** masing-masing. |

Untuk pengumpulan, buat repository **public** baru di akun GitHub-mu, lalu arahkan remote ke sana:

```bash
git remote set-url origin https://github.com/<username-kamu>/<nama-repo>.git
git push -u origin main
```

## 3. Struktur Proyek

Starter ini hanya menyertakan platform **Android** dan **Web (Chrome)**. Kalau perlu iOS, jalankan `flutter create --platforms=ios .`, lalu tambahkan `NSLocationWhenInUseUsageDescription` di `ios/Runner/Info.plist`.

```
android/
`- app/src/main/AndroidManifest.xml   # Langkah 2: izin INTERNET + lokasi (sudah ditambahkan)
web/
lib/
|- main.dart                          # Langkah 6: entry point
|- models/
|  `- location_model.dart             # Langkah 3: model + parsing JSON
|- services/
|  `- api_service.dart                # Langkah 4: GET & POST ke MockAPI
`- pages/
   `- map_page.dart                   # Langkah 5: peta, marker, GPS, form tambah
test/
`- widget_test.dart                   # test parsing LocationModel
```

## 4. Alur Data Aplikasi

1. Aplikasi dibuka → **GET** ke MockAPI → JSON diubah menjadi `LocationModel` → tampil sebagai marker di peta.
2. Pengguna menekan tombol tambah → aplikasi meminta izin dan membaca GPS → pengguna mengisi nama tempat.
3. Aplikasi mengirim **POST** ke MockAPI → server menyimpan data → aplikasi memuat ulang daftar lokasi.
4. Teman sekelas yang menekan **refresh** akan melihat lokasi baru tersebut.

## 5. Tugas Praktikum 5

Cari semua tugas dengan fitur search editor (`Ctrl+Shift+F`) menggunakan kata kunci **`TODO(Tugas`**. Semua tugas ada di `lib/pages/map_page.dart`.

### Tugas 1: Fitur "Pin Point" (wajib)

Jangan langsung memakai GPS saat tombol tambah ditekan. Alur yang diminta:

1. Pengguna menekan tombol tambah lokasi.
2. Muncul pilihan: **"Gunakan GPS"** atau **"Pilih di Peta"**.
3. Jika memilih "Pilih di Peta":
   - tampilkan satu marker sementara (ikon pin);
   - pengguna mengetuk peta, lalu marker pindah ke titik itu (`MapOptions(onTap: (tapPosition, point) { ... })`);
   - pengguna menekan tombol konfirmasi, **baru** data disimpan.

| Bagian di `map_page.dart` | Yang dikerjakan |
|---|---|
| State | Tambah `bool _isPicking` dan `LatLng? _pickedPoint` |
| `_addRecommendation()` | Tampilkan pilihan GPS / Pilih di Peta. Pisahkan bagian "isi form + simpan" ke method sendiri. |
| `MapOptions` | Tambah `onTap` untuk memindahkan marker sementara |
| `children` FlutterMap | Tambah `MarkerLayer` untuk marker pin sementara |
| `floatingActionButton` | Saat mode pilih: tombol konfirmasi dan batal |

**Selesai jika:** pengguna bisa menyimpan lokasi lewat GPS **maupun** dengan mengetuk titik di peta, dan data baru tersimpan di titik yang dipilih.

### Tugas 2: Bottom Sheet (wajib)

Ganti `AlertDialog` dengan `showModalBottomSheet` agar peta tetap terlihat. Tambahkan kolom **deskripsi** (misal menu andalan atau kisaran harga) yang ikut dikirim ke server.

Petunjuk: gunakan `isScrollControlled: true` dan padding `MediaQuery.of(context).viewInsets.bottom` agar form tidak tertutup keyboard.

**Selesai jika:** form tambah muncul dari bawah layar dengan kolom nama dan deskripsi, dan deskripsi tersimpan di MockAPI.

### Tugas 3: Detail tempat (wajib)

Saat marker diketuk, tampilkan **nama dan deskripsi** tempat, misalnya dengan bottom sheet. Petunjuk: bungkus isi marker (`Column` di `_buildMarker`) dengan `GestureDetector`.

**Selesai jika:** mengetuk marker mana pun menampilkan nama dan deskripsi tempat itu.

### Nilai tambahan

- Tampilan marker berbeda (warna/ikon) per jenis makanan.
- Tombol **"lokasi saya"** yang memindahkan peta ke posisi GPS.

### Checklist

- [ ] Persiapan: `_baseUrl` diganti URL MockAPI kelas
- [ ] Persiapan: `_initialCenter` diganti koordinat kampus
- [ ] Tugas 1: pilihan "Gunakan GPS" / "Pilih di Peta" dengan marker sementara + konfirmasi
- [ ] Tugas 2: form di bottom sheet + kolom deskripsi terkirim ke server
- [ ] Tugas 3: detail tempat saat marker diketuk
- [ ] Nilai tambahan (opsional)
- [ ] `flutter analyze` tanpa error
- [ ] `flutter test` lulus

## 6. Menguji Aplikasi

1. Jalankan `flutter run` di HP Android (atau emulator dengan lokasi diatur).
2. Saat pertama menambah lokasi, izinkan akses lokasi.
3. Tambahkan satu rekomendasi. Marker baru muncul dan peta berpindah ke lokasi tersebut.
4. Minta teman menekan tombol refresh. Rekomendasimu muncul di HP teman.

Cek kualitas kode:

```bash
flutter analyze
flutter test
```

## 7. Masalah Umum

| Gejala | Penyebab | Solusi |
|---|---|---|
| Peta abu-abu/kosong | Izin INTERNET belum ada atau tidak ada koneksi | Cek `AndroidManifest.xml` dan koneksi |
| "Aktifkan GPS terlebih dahulu" | Layanan lokasi HP mati | Nyalakan GPS/Lokasi di HP |
| Lokasi tidak didapat di emulator | Emulator belum diberi lokasi | Atur lewat *Extended controls → Location* |
| "Gagal mengambil data" | URL MockAPI salah | Cek `_baseUrl` dengan dosen/asisten |
| Marker muncul jauh dari Indonesia | Masih memakai URL contoh (data acak) | Ganti `_baseUrl` dengan URL MockAPI kelas |

## 8. Laporan Praktikum 5

1. Judul dan tujuan.
2. Jelaskan mengapa model data perlu memakai `double.tryParse`.
3. Jelaskan alur data dari input pengguna hingga muncul di peta teman lain (GET, POST, JSON).
4. Screenshot peta berisi rekomendasi tempat makan di sekitar kampus, fitur Pin Point, dan bottom sheet. Sertakan **video demo singkat**.
5. Link repository GitHub (**public**).
6. Kesimpulan.

Laporan dikumpulkan melalui e-learning.
