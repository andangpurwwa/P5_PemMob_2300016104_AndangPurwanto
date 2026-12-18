// Langkah 4 — HTTP Service
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/location_model.dart';

class ApiService {
  // TODO(Persiapan): GANTI DENGAN URL MOCKAPI KELAS dari dosen/asisten.
  // URL di bawah adalah contoh dari modul; datanya berisi koordinat acak,
  // jadi marker bisa muncul jauh dari Indonesia.
  static const String _baseUrl =
      'https://69089e042d902d0651b114ba.mockapi.io/api/v1/locations';

  // Batas tunggu supaya aplikasi tidak menggantung kalau sinyal jelek
  static const Duration _timeout = Duration(seconds: 15);

  // GET: ambil daftar tempat makan
  Future<List<LocationModel>> getLocations() async {
    final response = await http.get(Uri.parse(_baseUrl)).timeout(_timeout);
    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      // jaga-jaga kalau server membalas objek (misal pesan error), bukan list
      if (decoded is! List) {
        throw const FormatException('Format respons server tidak sesuai.');
      }
      return decoded
          .map((e) => LocationModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Gagal mengambil data (kode ${response.statusCode}).');
  }

  // POST: kirim rekomendasi baru
  Future<bool> addLocation(LocationModel model) async {
    final response = await http
        .post(
          Uri.parse(_baseUrl),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(model.toJson()),
        )
        .timeout(_timeout);
    // MockAPI normalnya membalas 201 (Created); 200 juga dianggap berhasil
    return response.statusCode == 201 || response.statusCode == 200;
  }
}
