import 'package:flutter_test/flutter_test.dart';

import 'package:kuliner_hunt/models/location_model.dart';

void main() {
  test('fromJson menerima koordinat berupa angka maupun String', () {
    final dariAngka = LocationModel.fromJson(
        {'id': 1, 'name': 'Warung A', 'latitude': -7.25, 'longitude': 112.75});
    final dariString = LocationModel.fromJson(
        {'id': '2', 'name': 'Warung B', 'latitude': '-7.25', 'longitude': '112.75'});

    expect(dariAngka.latitude, -7.25);
    expect(dariString.longitude, 112.75);
    expect(dariAngka.id, '1');
  });

  test('fromJson memakai nilai default jika data tidak lengkap', () {
    final loc = LocationModel.fromJson({'id': '3', 'latitude': 'bukan angka'});

    expect(loc.name, 'Warung Tanpa Nama');
    expect(loc.description, '');
    expect(loc.latitude, 0.0);
    expect(loc.longitude, 0.0);
  });

  test('toJson mengirim koordinat sebagai String', () {
    final json = LocationModel(
      id: '',
      name: 'Bakso',
      description: 'Rp 15.000',
      latitude: -7.1,
      longitude: 112.2,
    ).toJson();

    expect(json, {
      'name': 'Bakso',
      'description': 'Rp 15.000',
      'latitude': '-7.1',
      'longitude': '112.2',
    });
  });
}
