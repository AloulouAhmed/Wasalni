import 'package:flutter_test/flutter_test.dart';
import 'package:wasalni/core/text_normalizer.dart';

void main() {
  test('accents, case and punctuation are removed', () {
    expect(basicNormalize("Bab Saâdoun - L'Ariana"), 'bab saadoun l ariana');
  });

  test('direction markers and articles are ignored', () {
    expect(searchKey('GARDE NATIONAL AGBA-ALLER'), searchKey('garde national agba'));
    expect(searchKey('El Menzah 6'), searchKey('Menzah 6'));
  });

  test('common transliteration variants give the same key', () {
    expect(searchKey('Menzeh'), searchKey('Menzah'));
    expect(searchKey('Bab Sadoun'), searchKey('Bab Saâdoun'));
    expect(searchKey('Hamam Lif'), searchKey('Hammam-Lif'));
    expect(searchKey('Charguia'), searchKey('Sharguia'));
  });

  test('abbreviations are expanded', () {
    expect(basicNormalize('Av. Habib Bourguiba'), 'avenue habib bourguiba');
  });
}
