import 'package:flutter_test/flutter_test.dart';
import 'package:tengri_taslari/data/name_filter.dart';

void main() {
  test('offensive names are caught, also when disguised', () {
    for (final n in [
      'siktir',
      'S1KT1R git',
      's.i.k.t.i.r',
      'sssiiiktir',
      'ŞİKTİR',
      'orospu çocuğu',
      'Yarrak',
      'amk',
      'AMK oyunu',
      'sik',
      's i k',
      'fuck',
      'F*U*C*K',
      'bitch123',
      'Pezevenk',
      'got',
    ]) {
      expect(NameFilter.isOffensive(n), isTrue, reason: n);
    }
  });

  test('ordinary names are allowed', () {
    for (final n in [
      'Ata',
      'Canan',
      'Kamil',
      'Nazım Hikmet',
      'Işık',
      'Işıkım',
      'Ahmet Sıkı',
      'Gökhan',
      'Sikke Avcısı',
      'Tomris Hatun',
      'Ananas',
      'Kenan',
      'Picasso',
      'Fukara Ali',
      'Sam',
      'Gotham',
      'Bilge Kağan',
      '',
    ]) {
      expect(NameFilter.isOffensive(n), isFalse, reason: n);
    }
  });
}
