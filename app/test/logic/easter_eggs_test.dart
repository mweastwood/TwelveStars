import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_controller.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';

void main() {
  group('EasterEggCatalog', () {
    test('covers all 9 unique EasterEggId values with valid metadata', () {
      expect(EasterEggCatalog.all.length, equals(9));
      expect(EasterEggCatalog.all.length, equals(EasterEggId.values.length));

      final ids = EasterEggCatalog.all.map((e) => e.id).toSet();
      expect(ids.length, equals(9));

      final storageKeys = EasterEggId.values.map((e) => e.storageKey).toSet();
      expect(storageKeys.length, equals(9));

      for (final egg in EasterEggCatalog.all) {
        expect(egg.title.trim(), isNotEmpty);
        expect(egg.latinMotto.trim(), isNotEmpty);
        expect(egg.quote.trim(), isNotEmpty);
        expect(egg.quoteAttribution.trim(), isNotEmpty);
        expect(egg.lore.trim(), isNotEmpty);
        expect(egg.hint.trim(), isNotEmpty);
        expect(egg.locationLabel.trim(), isNotEmpty);
        expect(EasterEggId.fromStorageKey(egg.id.storageKey), equals(egg.id));
        expect(EasterEggCatalog.byId(egg.id), equals(egg));
        expect(EasterEggCatalog.numberFor(egg.id), inInclusiveRange(1, 9));

        if (egg.bibleTarget != null) {
          final book = catholicBooksByAbbrev[egg.bibleTarget!.bookAbbrev];
          expect(
            book,
            isNotNull,
            reason:
                'Unknown bible book abbrev ${egg.bibleTarget!.bookAbbrev} on ${egg.id}',
          );
          expect(
            egg.bibleTarget!.chapter,
            inInclusiveRange(1, book!.chaptersCount),
          );
        }
      }
    });

    test('every saintId in EasterEggCatalog exists in assets/saints.json', () {
      final saintsFile = File('assets/saints.json');
      expect(saintsFile.existsSync(), isTrue);
      final raw = jsonDecode(saintsFile.readAsStringSync()) as List<dynamic>;
      final saintIds = raw
          .map((e) => (e as Map<String, dynamic>)['id'] as String)
          .toSet();

      for (final egg in EasterEggCatalog.all) {
        if (egg.saintId != null) {
          expect(
            saintIds,
            contains(egg.saintId),
            reason: 'Saint ID ${egg.saintId} missing from assets/saints.json',
          );
        }
      }
    });

    test('matches St. Anthony Lost & Found queries accurately', () {
      for (final query in [
        'lost keys',
        '  Lost My Keys!  ',
        'I lost my keys',
        'Tony, Tony',
        'tony tony look around',
        'something is lost',
        'lost and found',
        'lost & found',
        'find my keys',
      ]) {
        final match = EasterEggCatalog.matchSearchQuery(query);
        expect(match, isNotNull, reason: 'Expected match for "$query"');
        expect(match!.definition.id, equals(EasterEggId.stAnthonyLostFound));
        expect(match.latinMotto, isNull);
      }

      // Non-triggers should stay clean.
      for (final query in ['lost sheep', 'Mary', 'Eucharist', 'John 3:16']) {
        expect(
          EasterEggCatalog.matchSearchQuery(query),
          isNull,
          reason: 'Did not expect Easter egg match for "$query"',
        );
      }
    });

    test('matches classic Catholic Latin mottoes accurately', () {
      final cases = <String, String>{
        'Deo Gratias': 'Thanks be to God!',
        'fiat': 'Let it be done to me according to thy word.',
        'Ora et Labora!': 'Pray and work.',
        'AMDG': 'For the greater glory of God.',
        'A.M.D.G.': 'For the greater glory of God.',
        'ad majorem dei gloriam': 'For the greater glory of God.',
        'Ad Majórem Dei Glóriam': 'For the greater glory of God.',
        'Totus Tuus': 'Totally yours.',
        'memento mori': 'Remember that you must die.',
        'Maranatha!': 'Come, Lord Jesus!',
        'Maranathá': 'Come, Lord Jesus!',
      };

      for (final entry in cases.entries) {
        final match = EasterEggCatalog.matchSearchQuery(entry.key);
        expect(match, isNotNull, reason: 'Expected match for "${entry.key}"');
        expect(match!.definition.id, equals(EasterEggId.latinAcclamation));
        expect(match.latinMotto, isNotNull);
        expect(match.latinMotto!.translation, equals(entry.value));
      }
    });
  });

  group('EasterEggController SQLite persistence', () {
    late BibleDatabase db;

    setUp(() {
      db = BibleDatabase(NativeDatabase.memory());
      BibleDatabaseHelper.db = db;
      EasterEggController.instance.resetForTesting();
    });

    tearDown(() async {
      EasterEggController.instance.resetForTesting();
      await db.close();
    });

    test(
      'persists discoveries lazily across reloads and stays idempotent',
      () async {
        final controller = EasterEggController.instance;
        expect(await controller.ensureLoaded(), isEmpty);
        expect(controller.discoveredCount, equals(0));
        expect(controller.allDiscovered, isFalse);

        final first = await controller.discover(EasterEggId.twelveStarsCrown);
        expect(first, isTrue);
        expect(controller.isDiscovered(EasterEggId.twelveStarsCrown), isTrue);
        expect(controller.discoveredCount, equals(1));

        // Repeat discovery is idempotent.
        final repeat = await controller.discover(EasterEggId.twelveStarsCrown);
        expect(repeat, isFalse);
        expect(controller.discoveredCount, equals(1));

        await controller.discover(EasterEggId.stLawrenceHumor);
        expect(controller.discoveredCount, equals(2));

        // Simulate cold app restart against the same SQLite DB.
        controller.resetForTesting();
        expect(controller.discoveredCount, equals(0));

        final reloaded = await controller.ensureLoaded();
        expect(
          reloaded,
          equals({EasterEggId.twelveStarsCrown, EasterEggId.stLawrenceHumor}),
        );
        expect(controller.discoveredCount, equals(2));
      },
    );

    test(
      're-ensures discovered_easter_eggs table when BibleDatabaseHelper.db is swapped',
      () async {
        final controller = EasterEggController.instance;
        await controller.discover(EasterEggId.angelusBell);

        final secondDb = BibleDatabase(NativeDatabase.memory());
        addTearDown(() async => secondDb.close());
        BibleDatabaseHelper.db = secondDb;

        // Discover against swapped DB without calling resetForTesting().
        await controller.discover(EasterEggId.tolleLege);

        // Verify the table was created and persisted on secondDb.
        final rows = await secondDb
            .customSelect('SELECT egg_id FROM discovered_easter_eggs')
            .get();
        expect(
          rows.map((r) => r.read<String>('egg_id')).toSet(),
          contains(EasterEggId.tolleLege.storageKey),
        );
      },
    );

    test('marks allDiscovered when all 9 gems are found', () async {
      final controller = EasterEggController.instance;
      for (final id in EasterEggId.values) {
        await controller.discover(id);
      }
      expect(controller.discoveredCount, equals(9));
      expect(controller.allDiscovered, isTrue);
    });
  });
}
