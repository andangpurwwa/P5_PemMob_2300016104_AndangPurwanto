// Langkah 5 — Halaman Peta (+ Tugas Praktikum 5)
// - _getPosition() mengikuti alur izin yang disarankan geolocator:
//   cek GPS aktif, cek izin, minta izin, lalu baca lokasi.
// - RichAttributionWidget menampilkan kredit "OpenStreetMap contributors"
//   yang WAJIB dicantumkan saat memakai peta OpenStreetMap.
// - Server tile OpenStreetMap hanya untuk belajar (pemakaian ringan),
//   bukan untuk aplikasi produksi.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/location_model.dart';
import '../services/api_service.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final ApiService _apiService = ApiService();
  final MapController _mapController = MapController();

  // Koordinat awal peta: UAD Kampus 4 (Ringroad Selatan, Yogyakarta).
  static const LatLng _initialCenter = LatLng(-7.83342, 110.38324);

  List<LocationModel> _locations = [];

  // ---- Tugas 1: state fitur "Pin Point" ----
  bool _isPicking = false; // sedang mode "Pilih di Peta"?
  LatLng? _pickedPoint; // posisi marker sementara
  bool _isSaving = false; // menahan klik ganda saat POST berjalan

  @override
  void initState() {
    super.initState();
    _fetchLocations();
  }

  @override
  void dispose() {
    _mapController.dispose(); // controller peta ikut dibuang
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _fetchLocations() async {
    try {
      final data = await _apiService.getLocations();
      if (!mounted) return;
      // Buang koordinat di luar rentang valid supaya data rusak dari server
      // tidak membuat marker/peta bermasalah.
      final valid = data.where((l) =>
          l.latitude >= -90 &&
          l.latitude <= 90 &&
          l.longitude >= -180 &&
          l.longitude <= 180);
      setState(() => _locations = valid.toList());
    } catch (e) {
      if (!mounted) return;
      _showMessage('Error: $e');
    }
  }

  // Alur izin GPS yang disarankan geolocator
  Future<Position?> _getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _showMessage('Aktifkan GPS terlebih dahulu.');
      return null;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      _showMessage('Izin lokasi ditolak.');
      return null;
    }
    if (permission == LocationPermission.deniedForever) {
      _showMessage('Izin lokasi diblokir. Buka pengaturan aplikasi.');
      await Geolocator.openAppSettings();
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        // timeLimit supaya tidak menunggu selamanya (sering di emulator)
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      _showMessage('Lokasi belum didapat, coba lagi.');
      return null;
    } catch (e) {
      _showMessage('Gagal membaca lokasi: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------
  // Tugas 1: pilihan "Gunakan GPS" / "Pilih di Peta"
  // ---------------------------------------------------------------
  Future<void> _addRecommendation() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Tambah Rekomendasi',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.my_location, color: Colors.orange),
              title: const Text('Gunakan GPS'),
              subtitle: const Text('Pakai posisi saya sekarang'),
              onTap: () => Navigator.pop(sheetContext, 'gps'),
            ),
            ListTile(
              leading: const Icon(Icons.push_pin, color: Colors.orange),
              title: const Text('Pilih di Peta'),
              subtitle: const Text('Ketuk peta untuk menaruh pin'),
              onTap: () => Navigator.pop(sheetContext, 'pin'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'gps') {
      final position = await _getPosition();
      if (position == null || !mounted) return;
      await _saveRecommendation(LatLng(position.latitude, position.longitude));
    } else {
      // Masuk mode pilih: pin sementara diletakkan di tengah layar peta,
      // lalu pengguna mengetuk peta untuk memindahkannya.
      setState(() {
        _isPicking = true;
        _pickedPoint = _mapController.camera.center;
      });
    }
  }

  void _cancelPicking() {
    setState(() {
      _isPicking = false;
      _pickedPoint = null;
    });
  }

  // Tombol konfirmasi: baru di sini form muncul dan data disimpan.
  // Jika form dibatalkan / simpan gagal, mode pilih tetap aktif agar
  // pengguna bisa mencoba lagi tanpa mengulang dari awal.
  Future<void> _confirmPicking() async {
    final point = _pickedPoint;
    if (point == null) return;
    final saved = await _saveRecommendation(point);
    if (saved && mounted) _cancelPicking();
  }

  // ---------------------------------------------------------------
  // Tugas 2: form di bottom sheet + simpan (dipakai GPS maupun Pin Point)
  // ---------------------------------------------------------------
  Future<bool> _saveRecommendation(LatLng point) async {
    final result = await showModalBottomSheet<({String name, String description})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AddPlaceSheet(point: point),
    );
    if (result == null || !mounted) return false;

    setState(() => _isSaving = true);
    var success = false;
    try {
      success = await _apiService.addLocation(LocationModel(
        id: '',
        name: result.name,
        description: result.description,
        latitude: point.latitude,
        longitude: point.longitude,
      ));
    } catch (_) {
      success = false; // mis. tidak ada koneksi internet
    }
    if (!mounted) return false;
    setState(() => _isSaving = false);

    if (success) {
      await _fetchLocations();
      _mapController.move(point, 16);
      _showMessage('Rekomendasi berhasil disimpan!');
    } else {
      _showMessage('Gagal menyimpan data.');
    }
    return success;
  }

  // ---------------------------------------------------------------
  // Tugas 3: detail tempat saat marker diketuk
  // ---------------------------------------------------------------
  void _showDetail(LocationModel loc) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_styleFor(loc).icon, color: _styleFor(loc).color, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      loc.name,
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                loc.description.isEmpty
                    ? 'Belum ada deskripsi.'
                    : loc.description,
              ),
              const SizedBox(height: 12),
              Text(
                '${loc.latitude.toStringAsFixed(5)}, '
                '${loc.longitude.toStringAsFixed(5)}',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Nilai tambahan: ikon dan warna berbeda per jenis makanan.
  // Teks dipecah per kata supaya "es" tidak ikut cocok di dalam kata lain
  // (misal "mies" atau "service").
  ({IconData icon, Color color}) _styleFor(LocationModel loc) {
    final words = '${loc.name} ${loc.description}'
        .toLowerCase()
        .split(RegExp(r'[^a-z]+'))
        .toSet();
    bool has(List<String> keys) => keys.any(words.contains);

    if (has(['kopi', 'coffee', 'cafe', 'kafe'])) {
      return (icon: Icons.local_cafe, color: Colors.brown);
    }
    if (has(['bakso', 'mie', 'mi', 'soto', 'ramen'])) {
      return (icon: Icons.ramen_dining, color: Colors.deepOrange);
    }
    if (has(['es', 'ice', 'dessert', 'boba'])) {
      return (icon: Icons.icecream, color: Colors.pink);
    }
    if (has(['nasi'])) return (icon: Icons.rice_bowl, color: Colors.green);
    return (icon: Icons.restaurant, color: Colors.orange);
  }

  Marker _buildMarker(LocationModel loc) {
    return Marker(
      point: LatLng(loc.latitude, loc.longitude),
      width: 100,
      height: 80,
      child: GestureDetector(
        // saat mode pilih titik, ketukan dibiarkan jatuh ke peta
        onTap: _isPicking ? null : () => _showDetail(loc),
        child: Column(
          children: [
            Icon(_styleFor(loc).icon, color: _styleFor(loc).color, size: 35),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(blurRadius: 3, color: Colors.black26),
                ],
              ),
              child: Text(
                loc.name,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Marker sementara (pin merah) untuk mode "Pilih di Peta".
  Marker _buildPickedMarker(LatLng point) {
    return Marker(
      point: point,
      width: 50,
      height: 50,
      alignment: Alignment.topCenter, // ujung bawah pin tepat di titik
      child: const Icon(Icons.location_pin, color: Colors.red, size: 46),
    );
  }

  // Nilai tambahan: tombol "lokasi saya".
  Future<void> _goToMyLocation() async {
    final position = await _getPosition();
    if (position == null || !mounted) return;
    _mapController.move(LatLng(position.latitude, position.longitude), 16);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // tombol back saat mode pilih titik = batal, bukan keluar aplikasi
      canPop: !_isPicking,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancelPicking();
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text('KulinerHunt'),
        actions: [
          IconButton(
            tooltip: 'Lokasi saya',
            icon: const Icon(Icons.my_location),
            onPressed: _goToMyLocation,
          ),
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _fetchLocations,
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: 14,
              // Tugas 1: ketuk peta -> pin sementara pindah ke titik itu.
              onTap: (tapPosition, point) {
                if (_isPicking) setState(() => _pickedPoint = point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName:
                    'com.example.kuliner_hunt', // ganti dengan ID aplikasi
              ),
              MarkerLayer(markers: _locations.map(_buildMarker).toList()),
              if (_isPicking && _pickedPoint != null)
                MarkerLayer(markers: [_buildPickedMarker(_pickedPoint!)]),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          if (_isPicking)
            const Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Ketuk peta untuk memindahkan pin, lalu tekan Simpan Titik Ini.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          if (_isSaving) const Center(child: CircularProgressIndicator()),
        ],
      ),
      // Tugas 1: saat mode pilih, tombol berubah menjadi Batal + Konfirmasi.
      floatingActionButton: _isPicking
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.extended(
                  heroTag: 'cancel_pick',
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red,
                  onPressed: _isSaving ? null : _cancelPicking,
                  icon: const Icon(Icons.close),
                  label: const Text('Batal'),
                ),
                const SizedBox(width: 12),
                FloatingActionButton.extended(
                  heroTag: 'confirm_pick',
                  onPressed: _isSaving ? null : _confirmPicking,
                  icon: const Icon(Icons.check),
                  label: const Text('Simpan Titik Ini'),
                ),
              ],
            )
          : FloatingActionButton.extended(
              heroTag: 'add_location',
              onPressed: _isSaving ? null : _addRecommendation,
              icon: const Icon(Icons.add_location_alt),
              label: const Text('Rekomendasiin!'),
            ),
      ),
    );
  }
}

// Isi bottom sheet form (Tugas 2). Dibuat sebagai StatefulWidget sendiri agar
// TextEditingController bisa di-dispose dengan benar (di versi modul,
// controller tidak pernah dibuang -> kebocoran memori kecil).
class _AddPlaceSheet extends StatefulWidget {
  const _AddPlaceSheet({required this.point});

  final LatLng point;

  @override
  State<_AddPlaceSheet> createState() => _AddPlaceSheetState();
}

class _AddPlaceSheetState extends State<_AddPlaceSheet> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  String? _nameError;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Nama tempat wajib diisi');
      return;
    }
    Navigator.pop(context, (name: name, description: _descController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // viewInsets.bottom = tinggi keyboard, agar form tidak tertutup.
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rekomendasi Kuliner',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Lokasi: ${widget.point.latitude.toStringAsFixed(5)}, '
              '${widget.point.longitude.toStringAsFixed(5)}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Misal: Nasi Goreng Pak Kumis',
                labelText: 'Nama Tempat / Menu',
                errorText: _nameError,
                prefixIcon: const Icon(Icons.fastfood, color: Colors.orange),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Misal: Nasi goreng spesial, Rp 15.000',
                labelText: 'Deskripsi (menu andalan / kisaran harga)',
                prefixIcon: Icon(Icons.notes, color: Colors.orange),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Simpan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
