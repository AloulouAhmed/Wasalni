import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wasalni/core/place_search.dart';

void main() {
  late PlaceSearch search;

  setUpAll(() {
    final raw = jsonDecode(File('assets/places.json').readAsStringSync()) as List;
    search = PlaceSearch([for (final p in raw) Place.fromJson(p as Map<String, dynamic>)]);
  });

  List<String> names(String q) => search.search(q).map((p) => p.name).toList();

  test('partial name (prefix) finds the station', () {
    expect(names('ari'), contains('Ariana'));
  });

  test('accent-free and misspelled queries still match', () {
    expect(names('arianna'), contains('Ariana'));
    expect(names('sidi bou said'), contains('Sidi Bou Saïd'));
    expect(names('barcelonne'), contains('Place de Barcelone'));
  });

  test('aliases make usual names findable', () {
    expect(names('gare de tunis'), contains('Tunis Ville'));
    expect(names('passage'), contains('Place de la République'));
  });

  test('neighbourhoods and well-known places are searchable', () {
    expect(names('menzah 6').any((n) => n.contains('Menzah 6')), isTrue);
    expect(names('ennasr').any((n) => n.startsWith('Ennasr')), isTrue);
  });

  test('a query with no match returns nothing', () {
    expect(names('zzzqqq'), isEmpty);
  });

  test('search is fast enough for typing', () {
    final sw = Stopwatch()..start();
    for (final q in ['a', 'ar', 'ari', 'aria', 'arian', 'ariana', 'menzah', 'bab saadoun']) {
      search.search(q);
    }
    sw.stop();
    // 8 searches; generous bound for slow CI machines.
    expect(sw.elapsedMilliseconds, lessThan(2000));
  });
}
