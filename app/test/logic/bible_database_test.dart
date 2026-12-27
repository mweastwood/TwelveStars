import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/prayers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibleDatabase testDb;

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
  });

  tearDown(() async {
    await testDb.close();
  });

  group('BibleDatabase Concurrent Population Tests', () {
    test('handles concurrent ensureBookPopulated calls cleanly', () async {
      final futures = Future.wait([
        testDb.ensureBookPopulated(1, 'Genesis', 'GEN', translation: 'VUL'),
        testDb.ensureBookPopulated(1, 'Genesis', 'GEN', translation: 'VUL'),
        testDb.ensureBookPopulated(1, 'Genesis', 'GEN', translation: 'VUL'),
        testDb.ensureBookPopulated(1, 'Genesis', 'GEN', translation: 'VUL'),
      ]);

      await expectLater(futures, completes);

      final verses = await testDb.getChapterVerses('VUL', 1, 1);
      expect(verses, isNotEmpty);
      expect(verses.first.translationCode, equals('VUL'));
      expect(testDb.inFlightBookPopulations, isEmpty);
    });

    test('cleans up in-flight map and propagates exception on error', () async {
      const key = 'INVALID:999';
      expect(testDb.inFlightBookPopulations.containsKey(key), isFalse);

      final future1 = testDb.ensureBookPopulated(
        999,
        'InvalidBook',
        'INV',
        translation: 'INVALID',
      );
      final future2 = testDb.ensureBookPopulated(
        999,
        'InvalidBook',
        'INV',
        translation: 'INVALID',
      );

      // Verify concurrent callers receive identical future instances
      expect(identical(future1, future2), isTrue);

      // Verify exception propagation
      await expectLater(future1, throwsA(isA<Object>()));
      await expectLater(future2, throwsA(isA<Object>()));

      // Verify in-flight map cleanup after error
      expect(testDb.inFlightBookPopulations.containsKey(key), isFalse);
      expect(testDb.inFlightBookPopulations, isEmpty);
    });

    test(
      'handles concurrent getReadings and ensurePopulated calls with in-flight deduplication',
      () async {
        expect(testDb.inFlightLectionaryPopulation, isNull);

        final future1 = testDb.getReadings('feast_all_saints');
        final inFlightFuture = testDb.inFlightLectionaryPopulation;
        expect(inFlightFuture, isNotNull);

        final future2 = testDb.getReadings('feast_all_saints');
        final future3 = testDb.ensurePopulated();

        // While in flight, the same future is referenced
        expect(testDb.inFlightLectionaryPopulation, equals(inFlightFuture));

        final results = await Future.wait([future1, future2]);
        await future3;

        expect(testDb.inFlightLectionaryPopulation, isNull);
        expect(results[0], isNotEmpty);
        expect(results[1], isNotEmpty);
        expect(results[0].length, equals(results[1].length));

        // Subsequent call should succeed and leave inFlightLectionaryPopulation as null
        final subsequent = await testDb.getReadings('feast_all_saints');
        expect(subsequent.length, equals(results[0].length));
        expect(testDb.inFlightLectionaryPopulation, isNull);
      },
    );

    test(
      're-seeds lectionaryReadings when existing row count is out of date',
      () async {
        // Insert a single stale row into lectionaryReadings
        await testDb
            .into(testDb.lectionaryReadings)
            .insert(
              LectionaryReadingsCompanion.insert(
                readingKey: 'stale_dummy_key',
                readingType: 'first',
                bookNumber: 1,
                bookName: 'Genesis',
                chapter: 1,
                verseRange: '1-5',
                citation: 'Genesis 1:1-5',
              ),
            );

        // Calling getReadings should detect incomplete row count, clear stale data, and seed full dataset
        final readings = await testDb.getReadings('season_christmas_1_12');
        expect(readings, isNotEmpty);
        expect(readings.first.readingKey, equals('season_christmas_1_12'));

        final staleReadings = await testDb.getReadings('stale_dummy_key');
        expect(staleReadings, isEmpty);
      },
    );
  });

  group('UserSettings Operations', () {
    test(
      'saveUserSettings persists all user settings fields including haptics, theme, and notifications',
      () async {
        final settings = UserSettings(
          id: 1,
          primaryLanguageCode: 'spanish',
          compareLanguageCode: 'english',
          primaryBibleTranslation: 'VUL',
          compareBibleTranslation: 'CPDV',
          preferredVersions: [
            PrayerVersionPreference('our_father_english', 1),
            PrayerVersionPreference('hail_mary_latin', 2),
          ],
          hapticsEnabled: false,
          appThemeModeCode: 'gothic_dark',
          sundayNotificationsEnabled: false,
          showBibleTranslationSelectors: true,
          bibleNumberingSystemCode: 'dual',
          prayerCatalogVersion: 1,
          lastBibleBookNumber: 19,
          lastBibleChapter: 23,
          missalReadingsOnly: true,
          missalHiddenPrayers: ['mass_greeting', 'gloria'],
          angelusReminderEnabled: true,
          angelusMorningEnabled: true,
          angelusMiddayEnabled: false,
          angelusEveningEnabled: true,
          rosaryReminderEnabled: true,
          rosaryReminderHour: 19,
          rosaryReminderMinute: 45,
          morningPrayerReminderEnabled: true,
          morningPrayerReminderHour: 6,
          morningPrayerReminderMinute: 15,
          nightPrayerReminderEnabled: true,
          nightPrayerReminderHour: 22,
          nightPrayerReminderMinute: 10,
          bibleRibbons: [
            const BibleRibbonBookmark(
              ribbonIndex: 0,
              bookNumber: 40,
              chapter: 26,
            ),
            const BibleRibbonBookmark(
              ribbonIndex: 1,
              bookNumber: 1,
              chapter: 1,
            ),
          ],
        );

        await testDb.saveUserSettings(settings);

        final retrieved = await testDb.getUserSettings();
        expect(retrieved, isNotNull);
        expect(retrieved!.id, equals(1));
        expect(retrieved.primaryLanguageCode, equals('spanish'));
        expect(retrieved.compareLanguageCode, equals('english'));
        expect(retrieved.primaryBibleTranslation, equals('VUL'));
        expect(retrieved.compareBibleTranslation, equals('CPDV'));
        expect(retrieved.preferredVersions, isNotNull);
        expect(retrieved.preferredVersions!.length, equals(2));
        expect(
          retrieved.preferredVersions![0].key,
          equals('our_father_english'),
        );
        expect(retrieved.preferredVersions![0].versionIndex, equals(1));
        expect(retrieved.preferredVersions![1].key, equals('hail_mary_latin'));
        expect(retrieved.preferredVersions![1].versionIndex, equals(2));
        expect(retrieved.hapticsEnabled, isFalse);
        expect(retrieved.appThemeModeCode, equals('gothic_dark'));
        expect(retrieved.sundayNotificationsEnabled, isFalse);
        expect(retrieved.showBibleTranslationSelectors, isTrue);
        expect(retrieved.bibleNumberingSystemCode, equals('dual'));
        expect(
          retrieved.bibleNumberingSystem,
          equals(BibleNumberingSystem.dual),
        );
        expect(retrieved.prayerCatalogVersion, equals(1));
        expect(retrieved.lastBibleBookNumber, equals(19));
        expect(retrieved.lastBibleChapter, equals(23));
        expect(retrieved.missalReadingsOnly, isTrue);
        expect(
          retrieved.missalHiddenPrayers,
          equals(['mass_greeting', 'gloria']),
        );
        expect(retrieved.angelusReminderEnabled, isTrue);
        expect(retrieved.angelusMorningEnabled, isTrue);
        expect(retrieved.angelusMiddayEnabled, isFalse);
        expect(retrieved.angelusEveningEnabled, isTrue);
        expect(retrieved.rosaryReminderEnabled, isTrue);
        expect(retrieved.rosaryReminderHour, equals(19));
        expect(retrieved.rosaryReminderMinute, equals(45));
        expect(retrieved.morningPrayerReminderEnabled, isTrue);
        expect(retrieved.morningPrayerReminderHour, equals(6));
        expect(retrieved.morningPrayerReminderMinute, equals(15));
        expect(retrieved.nightPrayerReminderEnabled, isTrue);
        expect(retrieved.nightPrayerReminderHour, equals(22));
        expect(retrieved.nightPrayerReminderMinute, equals(10));
        expect(retrieved.bibleRibbons, isNotNull);
        expect(retrieved.bibleRibbons!.length, equals(2));
        expect(retrieved.bibleRibbons![0].ribbonIndex, equals(0));
        expect(retrieved.bibleRibbons![0].bookNumber, equals(40));
        expect(retrieved.bibleRibbons![0].chapter, equals(26));
        expect(retrieved.bibleRibbons![1].ribbonIndex, equals(1));
        expect(retrieved.bibleRibbons![1].bookNumber, equals(1));
        expect(retrieved.bibleRibbons![1].chapter, equals(1));
      },
    );

    test(
      'BibleRibbonBookmark serialization, deserialization, and equality',
      () {
        const bookmark = BibleRibbonBookmark(
          ribbonIndex: 2,
          bookNumber: 19,
          chapter: 23,
        );
        final json = bookmark.toJson();
        expect(json['ribbonIndex'], equals(2));
        expect(json['bookNumber'], equals(19));
        expect(json['chapter'], equals(23));

        final restored = BibleRibbonBookmark.fromJson(json);
        expect(restored, equals(bookmark));
        expect(restored.hashCode, equals(bookmark.hashCode));

        final fallback = BibleRibbonBookmark.fromJson({});
        expect(fallback.ribbonIndex, equals(0));
        expect(fallback.bookNumber, equals(1));
        expect(fallback.chapter, equals(1));
      },
    );

    test('BibleRibbonsConverter fromSql and toSql handling', () {
      const converter = BibleRibbonsConverter();
      expect(converter.fromSql(''), isEmpty);
      expect(converter.fromSql('not-json'), isEmpty);
      expect(converter.fromSql('{"not": "a list"}'), isEmpty);

      const sample = [
        BibleRibbonBookmark(ribbonIndex: 0, bookNumber: 1, chapter: 1),
        BibleRibbonBookmark(ribbonIndex: 3, bookNumber: 66, chapter: 22),
      ];
      final sql = converter.toSql(sample);
      final list = converter.fromSql(sql);
      expect(list.length, equals(2));
      expect(list[0], equals(sample[0]));
      expect(list[1], equals(sample[1]));
    });
  });

  group('Book Reading Position Operations', () {
    test('save and get book reading positions', () async {
      expect(testDb.schemaVersion, equals(24));

      await testDb.saveBookReadingPosition(
        bookId: 'baltimore_catechism',
        volumeKey: 'baltimore_3',
        sectionIndex: 5,
        sectionId: 'lesson_5',
      );

      final pos = await testDb.getBookReadingPosition('baltimore_catechism');
      expect(pos, isNotNull);
      expect(pos!.bookId, equals('baltimore_catechism'));
      expect(pos.volumeKey, equals('baltimore_3'));
      expect(pos.sectionIndex, equals(5));
      expect(pos.sectionId, equals('lesson_5'));

      // Update position
      await testDb.saveBookReadingPosition(
        bookId: 'baltimore_catechism',
        volumeKey: 'baltimore_3',
        sectionIndex: 6,
        sectionId: 'lesson_6',
      );

      final updatedPos = await testDb.getBookReadingPosition(
        'baltimore_catechism',
      );
      expect(updatedPos, isNotNull);
      expect(updatedPos!.sectionIndex, equals(6));
      expect(updatedPos.sectionId, equals('lesson_6'));
    });
  });

  group('Library Bookmarks Operations', () {
    test('save, get, and delete library bookmarks in BibleDatabase', () async {
      expect(testDb.schemaVersion, equals(24));

      final now = DateTime.now();
      await testDb.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: 'baltimore_1',
          sectionIndex: 2,
          nodeId: 'b1-s2-3',
          textPreview: 'What is prayer?',
          createdAt: now,
        ),
      );

      await testDb.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: 'council_of_trent',
          sectionIndex: 0,
          nodeId: 'cot-s0-1',
          textPreview: 'The Creed',
          createdAt: now,
        ),
      );

      final allBookmarks = await testDb.getLibraryBookmarks();
      expect(allBookmarks.length, equals(2));

      final baltimoreOnly = await testDb.getLibraryBookmarks(
        documentId: 'baltimore_1',
      );
      expect(baltimoreOnly.length, equals(1));
      expect(baltimoreOnly.first.documentId, equals('baltimore_1'));
      expect(baltimoreOnly.first.textPreview, equals('What is prayer?'));

      await testDb.deleteLibraryBookmark(baltimoreOnly.first.id);
      final remaining = await testDb.getLibraryBookmarks();
      expect(remaining.length, equals(1));
      expect(remaining.first.documentId, equals('council_of_trent'));
    });
  });

  group('User Comments Operations', () {
    test('save, update, get, and delete comments in BibleDatabase', () async {
      final now = DateTime.now();
      final id = await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'GEN',
          sectionIndex: 1,
          nodeId: '1_1_1',
          commentText: 'Initial comment',
          createdAt: now,
        ),
      );

      final comments = await testDb.getComments(
        documentId: 'GEN',
        nodeId: '1_1_1',
      );
      expect(comments.length, equals(1));
      expect(comments.first.commentText, equals('Initial comment'));

      // Update comment text
      final rowsAffected = await testDb.updateComment(
        id,
        'Updated comment text',
      );
      expect(rowsAffected, equals(1));

      final updatedComments = await testDb.getComments(
        documentId: 'GEN',
        nodeId: '1_1_1',
      );
      expect(updatedComments.length, equals(1));
      expect(updatedComments.first.commentText, equals('Updated comment text'));

      // Delete comment
      await testDb.deleteComment(id);
      final emptyComments = await testDb.getComments(
        documentId: 'GEN',
        nodeId: '1_1_1',
      );
      expect(emptyComments, isEmpty);
    });

    test('getComments filters by sectionIndex, documentId, and nodeId', () async {
      final now = DateTime.now();
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'GEN',
          sectionIndex: 1,
          nodeId: '1_1_1',
          commentText: 'Gen 1:1 comment',
          createdAt: now,
        ),
      );
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'GEN',
          sectionIndex: 1,
          nodeId: '1_1_2',
          commentText: 'Gen 1:2 comment',
          createdAt: now,
        ),
      );
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'GEN',
          sectionIndex: 2,
          nodeId: '1_2_1',
          commentText: 'Gen 2:1 comment',
          createdAt: now,
        ),
      );
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'EXO',
          sectionIndex: 1,
          nodeId: '2_1_1',
          commentText: 'Exo 1:1 comment',
          createdAt: now,
        ),
      );

      // 1. Filter by sectionIndex only
      final sec1Comments = await testDb.getComments(sectionIndex: 1);
      expect(sec1Comments.length, equals(3));
      expect(
        sec1Comments.map((c) => c.commentText).toSet(),
        equals({'Gen 1:1 comment', 'Gen 1:2 comment', 'Exo 1:1 comment'}),
      );

      // 2. Filter by documentId + sectionIndex
      final genSec1Comments = await testDb.getComments(
        documentId: 'GEN',
        sectionIndex: 1,
      );
      expect(genSec1Comments.length, equals(2));
      expect(
        genSec1Comments.map((c) => c.commentText).toSet(),
        equals({'Gen 1:1 comment', 'Gen 1:2 comment'}),
      );

      // 3. Filter by documentId + nodeId + sectionIndex
      final genSec1Node1Comments = await testDb.getComments(
        documentId: 'GEN',
        nodeId: '1_1_1',
        sectionIndex: 1,
      );
      expect(genSec1Node1Comments.length, equals(1));
      expect(genSec1Node1Comments.first.commentText, equals('Gen 1:1 comment'));

      // 4. Non-matching sectionIndex returns empty list
      final nonMatching = await testDb.getComments(
        documentId: 'GEN',
        sectionIndex: 99,
      );
      expect(nonMatching, isEmpty);

      // 5. Mismatched combination (correct document and node, wrong sectionIndex)
      final mismatched = await testDb.getComments(
        documentId: 'GEN',
        nodeId: '1_1_1',
        sectionIndex: 2,
      );
      expect(mismatched, isEmpty);
    });

    test(
      'getBibleComments and getLibraryComments partition comments in SQL by canonical Bible abbreviations',
      () async {
        final now = DateTime.now();

        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'gen',
            sectionIndex: 1,
            nodeId: '1_1_1',
            commentText: 'Genesis comment',
            createdAt: now,
          ),
        );
        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'MAT',
            sectionIndex: 5,
            nodeId: '40_5_3',
            commentText: 'Matthew comment',
            createdAt: now,
          ),
        );
        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'trent',
            sectionIndex: 0,
            nodeId: 'sec_1_0',
            commentText: 'Council of Trent comment',
            createdAt: now,
          ),
        );
        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'baltimore',
            sectionIndex: 2,
            nodeId: 'no2:sec_3_1',
            commentText: 'Baltimore Catechism comment',
            createdAt: now,
          ),
        );

        final bibleComments = await testDb.getBibleComments();
        expect(
          bibleComments.map((c) => c.commentText).toSet(),
          equals({'Genesis comment', 'Matthew comment'}),
        );

        final libraryComments = await testDb.getLibraryComments();
        expect(
          libraryComments.map((c) => c.commentText).toSet(),
          equals({'Council of Trent comment', 'Baltimore Catechism comment'}),
        );
      },
    );
  });

  group('TypeConverters Error Resilience', () {
    const locConverter = LocalizedTranslationsConverter();
    const prefConverter = PreferredVersionsConverter();

    test(
      'LocalizedTranslationsConverter handles empty and malformed JSON safely',
      () {
        expect(locConverter.fromSql(''), isEmpty);
        expect(locConverter.fromSql('not-valid-json'), isEmpty);
        expect(locConverter.fromSql('{"not": "a list"}'), isEmpty);
        expect(locConverter.fromSql('[{"invalid": "structure"}]'), isNotEmpty);
        expect(
          locConverter
              .fromSql(
                '[{"languageCode": "en", "list": [{"title": "P", "text": "T"}]}]',
              )
              .length,
          equals(1),
        );
      },
    );

    test(
      'PreferredVersionsConverter handles empty and malformed JSON safely',
      () {
        expect(prefConverter.fromSql(''), isEmpty);
        expect(prefConverter.fromSql('invalid json string'), isEmpty);
        expect(prefConverter.fromSql('{"key": "test"}'), isEmpty);
        expect(
          prefConverter.fromSql('[{"key": "test", "versionIndex": 2}]').length,
          equals(1),
        );
        expect(prefConverter.toSql([]), equals('[]'));
      },
    );

    test('StringListConverter handles empty and malformed JSON safely', () {
      const stringListConverter = StringListConverter();
      expect(stringListConverter.fromSql(''), isEmpty);
      expect(stringListConverter.fromSql('invalid json string'), isEmpty);
      expect(stringListConverter.fromSql('{"key": "test"}'), isEmpty);
      expect(
        stringListConverter.fromSql('["item1", "item2"]'),
        equals(['item1', 'item2']),
      );
      expect(
        stringListConverter.toSql(['item1', 'item2']),
        equals('["item1","item2"]'),
      );
    });
  });

  group('Database Migration Tests', () {
    test(
      'migrates from schema version 1 to 14 creating lectionary_readings and seeding data',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              PRAGMA user_version = 1;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        final readings = await migratedDb.getReadings('feast_all_saints');
        expect(readings, isNotEmpty);
        expect(readings.first.readingKey, equals('feast_all_saints'));
      },
    );

    test(
      'migrates from schema version 13 to 16 when lectionary_readings table is missing',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              CREATE TABLE favorite_passages (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                start_verse INT NOT NULL,
                end_verse INT NOT NULL,
                text_preview TEXT NOT NULL
              );
              CREATE TABLE prayers (
                isar_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                prayer_id TEXT NOT NULL UNIQUE,
                default_title TEXT NOT NULL,
                category TEXT NOT NULL,
                default_order INT NOT NULL,
                has_amen INTEGER NOT NULL,
                hash TEXT NOT NULL,
                localized_translations TEXT
              );
              CREATE TABLE user_settings (
                id INTEGER NOT NULL DEFAULT 1,
                primary_language_code TEXT NOT NULL,
                compare_language_code TEXT NOT NULL,
                primary_bible_translation TEXT NOT NULL,
                compare_bible_translation TEXT NOT NULL,
                preferred_versions TEXT,
                haptics_enabled INTEGER NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INTEGER NOT NULL DEFAULT 1,
                show_bible_translation_selectors INTEGER NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INTEGER NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                PRIMARY KEY (id)
              );
              CREATE TABLE user_comments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                comment_text TEXT NOT NULL,
                text_preview TEXT,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE library_bookmarks (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                text_preview TEXT NOT NULL,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE book_reading_positions (
                book_id TEXT NOT NULL PRIMARY KEY,
                volume_key TEXT,
                section_index INT NOT NULL DEFAULT 0,
                section_id TEXT,
                updated_at DATETIME NOT NULL
              );
              PRAGMA user_version = 13;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        final readings = await migratedDb.getReadings('feast_all_saints');
        expect(readings, isNotEmpty);
        expect(readings.first.readingKey, equals('feast_all_saints'));
      },
    );

    test(
      'migrates from schema version 13 to 16 when lectionary_readings table already exists',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              CREATE TABLE lectionary_readings (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                reading_key TEXT NOT NULL,
                reading_type TEXT NOT NULL,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_range TEXT NOT NULL,
                citation TEXT NOT NULL
              );
              CREATE TABLE favorite_passages (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                start_verse INT NOT NULL,
                end_verse INT NOT NULL,
                text_preview TEXT NOT NULL
              );
              CREATE TABLE prayers (
                isar_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                prayer_id TEXT NOT NULL UNIQUE,
                default_title TEXT NOT NULL,
                category TEXT NOT NULL,
                default_order INT NOT NULL,
                has_amen INTEGER NOT NULL,
                hash TEXT NOT NULL,
                localized_translations TEXT
              );
              CREATE TABLE user_settings (
                id INTEGER NOT NULL DEFAULT 1,
                primary_language_code TEXT NOT NULL,
                compare_language_code TEXT NOT NULL,
                primary_bible_translation TEXT NOT NULL,
                compare_bible_translation TEXT NOT NULL,
                preferred_versions TEXT,
                haptics_enabled INTEGER NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INTEGER NOT NULL DEFAULT 1,
                show_bible_translation_selectors INTEGER NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INTEGER NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                PRIMARY KEY (id)
              );
              CREATE TABLE user_comments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                comment_text TEXT NOT NULL,
                text_preview TEXT,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE library_bookmarks (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                text_preview TEXT NOT NULL,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE book_reading_positions (
                book_id TEXT NOT NULL PRIMARY KEY,
                volume_key TEXT,
                section_index INT NOT NULL DEFAULT 0,
                section_id TEXT,
                updated_at DATETIME NOT NULL
              );
              PRAGMA user_version = 13;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        final readings = await migratedDb.getReadings('feast_all_saints');
        expect(readings, isNotEmpty);
        expect(readings.first.readingKey, equals('feast_all_saints'));
      },
    );

    test(
      'migrates from schema version 14 to 16 and adds reminder fields and bible_ribbons',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              CREATE TABLE lectionary_readings (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                reading_key TEXT NOT NULL,
                reading_type TEXT NOT NULL,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_range TEXT NOT NULL,
                citation TEXT NOT NULL
              );
              CREATE TABLE favorite_passages (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                start_verse INT NOT NULL,
                end_verse INT NOT NULL,
                text_preview TEXT NOT NULL
              );
              CREATE TABLE prayers (
                isar_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                prayer_id TEXT NOT NULL UNIQUE,
                default_title TEXT NOT NULL,
                category TEXT NOT NULL,
                default_order INT NOT NULL,
                has_amen INTEGER NOT NULL,
                hash TEXT NOT NULL,
                localized_translations TEXT
              );
              CREATE TABLE user_settings (
                id INTEGER NOT NULL DEFAULT 1,
                primary_language_code TEXT NOT NULL,
                compare_language_code TEXT NOT NULL,
                primary_bible_translation TEXT NOT NULL,
                compare_bible_translation TEXT NOT NULL,
                preferred_versions TEXT,
                haptics_enabled INTEGER NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INTEGER NOT NULL DEFAULT 1,
                show_bible_translation_selectors INTEGER NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INTEGER NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                PRIMARY KEY (id)
              );
              CREATE TABLE user_comments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                comment_text TEXT NOT NULL,
                text_preview TEXT,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE library_bookmarks (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                text_preview TEXT NOT NULL,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE book_reading_positions (
                book_id TEXT NOT NULL PRIMARY KEY,
                volume_key TEXT,
                section_index INT NOT NULL DEFAULT 0,
                section_id TEXT,
                updated_at DATETIME NOT NULL
              );
              PRAGMA user_version = 14;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        final initialSettings = UserSettings(
          angelusReminderEnabled: true,
          rosaryReminderEnabled: true,
          rosaryReminderHour: 21,
          rosaryReminderMinute: 15,
          bibleRibbons: [
            const BibleRibbonBookmark(
              ribbonIndex: 0,
              bookNumber: 1,
              chapter: 1,
            ),
          ],
        );
        await migratedDb.saveUserSettings(initialSettings);

        final loaded = await migratedDb.getUserSettings();
        expect(loaded, isNotNull);
        expect(loaded!.angelusReminderEnabled, isTrue);
        expect(loaded.rosaryReminderEnabled, isTrue);
        expect(loaded.rosaryReminderHour, equals(21));
        expect(loaded.rosaryReminderMinute, equals(15));
        expect(loaded.bibleRibbons, isNotNull);
        expect(loaded.bibleRibbons!.length, equals(1));
        expect(loaded.bibleRibbons!.first.ribbonIndex, equals(0));
      },
    );

    test(
      'migrates from schema version 15 to 16 and adds bible_ribbons column',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              CREATE TABLE lectionary_readings (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                reading_key TEXT NOT NULL,
                reading_type TEXT NOT NULL,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_range TEXT NOT NULL,
                citation TEXT NOT NULL
              );
              CREATE TABLE favorite_passages (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                start_verse INT NOT NULL,
                end_verse INT NOT NULL,
                text_preview TEXT NOT NULL
              );
              CREATE TABLE prayers (
                isar_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                prayer_id TEXT NOT NULL UNIQUE,
                default_title TEXT NOT NULL,
                category TEXT NOT NULL,
                default_order INT NOT NULL,
                has_amen INTEGER NOT NULL,
                hash TEXT NOT NULL,
                localized_translations TEXT
              );
              CREATE TABLE user_settings (
                id INTEGER NOT NULL DEFAULT 1,
                primary_language_code TEXT NOT NULL,
                compare_language_code TEXT NOT NULL,
                primary_bible_translation TEXT NOT NULL,
                compare_bible_translation TEXT NOT NULL,
                preferred_versions TEXT,
                haptics_enabled INTEGER NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INTEGER NOT NULL DEFAULT 1,
                show_bible_translation_selectors INTEGER NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INTEGER NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                angelus_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                angelus_morning_enabled INTEGER NOT NULL DEFAULT 0,
                angelus_midday_enabled INTEGER NOT NULL DEFAULT 1,
                angelus_evening_enabled INTEGER NOT NULL DEFAULT 0,
                rosary_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                rosary_reminder_hour INT NOT NULL DEFAULT 20,
                rosary_reminder_minute INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                morning_prayer_reminder_hour INT NOT NULL DEFAULT 7,
                morning_prayer_reminder_minute INT NOT NULL DEFAULT 0,
                night_prayer_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                night_prayer_reminder_hour INT NOT NULL DEFAULT 21,
                night_prayer_reminder_minute INT NOT NULL DEFAULT 30,
                PRIMARY KEY (id)
              );
              CREATE TABLE user_comments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                comment_text TEXT NOT NULL,
                text_preview TEXT,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE library_bookmarks (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                text_preview TEXT NOT NULL,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE book_reading_positions (
                book_id TEXT NOT NULL PRIMARY KEY,
                volume_key TEXT,
                section_index INT NOT NULL DEFAULT 0,
                section_id TEXT,
                updated_at DATETIME NOT NULL
              );
              PRAGMA user_version = 15;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        final settings = UserSettings(
          bibleRibbons: [
            const BibleRibbonBookmark(
              ribbonIndex: 3,
              bookNumber: 43,
              chapter: 1,
            ),
          ],
        );
        await migratedDb.saveUserSettings(settings);

        final loaded = await migratedDb.getUserSettings();
        expect(loaded, isNotNull);
        expect(loaded!.bibleRibbons, isNotNull);
        expect(loaded.bibleRibbons!.length, equals(1));
        expect(loaded.bibleRibbons!.first.ribbonIndex, equals(3));
        expect(loaded.bibleRibbons!.first.bookNumber, equals(43));
        expect(loaded.bibleRibbons!.first.chapter, equals(1));
      },
    );

    test(
      'migrates from schema version 16 to 17 and clears bible_verses while preserving user data',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              CREATE TABLE favorite_passages (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                start_verse INT NOT NULL,
                end_verse INT NOT NULL,
                text_preview TEXT NOT NULL
              );
              CREATE TABLE prayers (
                isar_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                prayer_id TEXT NOT NULL UNIQUE,
                default_title TEXT NOT NULL,
                category TEXT NOT NULL,
                default_order INT NOT NULL,
                has_amen INTEGER NOT NULL,
                hash TEXT NOT NULL,
                localized_translations TEXT
              );
              CREATE TABLE user_settings (
                id INTEGER NOT NULL DEFAULT 1,
                primary_language_code TEXT NOT NULL,
                compare_language_code TEXT NOT NULL,
                primary_bible_translation TEXT NOT NULL,
                compare_bible_translation TEXT NOT NULL,
                preferred_versions TEXT,
                haptics_enabled INTEGER NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INTEGER NOT NULL DEFAULT 1,
                show_bible_translation_selectors INTEGER NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INTEGER NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                angelus_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                angelus_morning_enabled INTEGER NOT NULL DEFAULT 0,
                angelus_midday_enabled INTEGER NOT NULL DEFAULT 1,
                angelus_evening_enabled INTEGER NOT NULL DEFAULT 0,
                rosary_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                rosary_reminder_hour INT NOT NULL DEFAULT 20,
                rosary_reminder_minute INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                morning_prayer_reminder_hour INT NOT NULL DEFAULT 7,
                morning_prayer_reminder_minute INT NOT NULL DEFAULT 0,
                night_prayer_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                night_prayer_reminder_hour INT NOT NULL DEFAULT 21,
                night_prayer_reminder_minute INT NOT NULL DEFAULT 30,
                bible_ribbons TEXT,
                PRIMARY KEY (id)
              );
              CREATE TABLE user_comments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                comment_text TEXT NOT NULL,
                text_preview TEXT,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE library_bookmarks (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                text_preview TEXT NOT NULL,
                created_at DATETIME NOT NULL
              );
              CREATE TABLE book_reading_positions (
                book_id TEXT NOT NULL PRIMARY KEY,
                volume_key TEXT,
                section_index INT NOT NULL DEFAULT 0,
                section_id TEXT,
                updated_at DATETIME NOT NULL
              );
              CREATE TABLE lectionary_readings (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                reading_key TEXT NOT NULL,
                reading_type TEXT NOT NULL,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_range TEXT NOT NULL,
                citation TEXT NOT NULL
              );
              INSERT INTO bible_verses (book_number, book_name, chapter, verse_number, verse_text, translation_code)
              VALUES (21, 'Psalms', 1, 1, 'Blessed', 'CPDV');
              INSERT INTO user_comments (document_id, section_index, node_id, comment_text, created_at)
              VALUES ('bible_21_1_1', 0, 'node1', 'My psalm note', 1700000000);
              PRAGMA user_version = 16;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        // Verses should be cleared by the v17 migration to force reseed
        final verses = await migratedDb.select(migratedDb.bibleVerses).get();
        expect(verses, isEmpty);

        // User notes/comments should be preserved!
        final comments = await migratedDb.select(migratedDb.userComments).get();
        expect(comments.length, equals(1));
        expect(comments.first.commentText, equals('My psalm note'));
      },
    );

    test(
      'migrates to schema version 18 and creates composite indexes',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              CREATE TABLE lectionary_readings (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                reading_key TEXT NOT NULL,
                reading_type TEXT NOT NULL,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_range TEXT NOT NULL,
                citation TEXT NOT NULL
              );
              CREATE TABLE favorite_passages (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                start_verse INT NOT NULL,
                end_verse INT NOT NULL,
                text_preview TEXT NOT NULL
              );
              CREATE TABLE user_comments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                comment_text TEXT NOT NULL,
                text_preview TEXT,
                created_at DATETIME NOT NULL
              );
              PRAGMA user_version = 17;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        final indexResult = await migratedDb
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
            .get();
        final indexNames = indexResult
            .map((r) => r.data['name'] as String)
            .toSet();

        expect(indexNames, contains('idx_bible_verses_lookup'));
        expect(indexNames, contains('idx_lectionary_key'));
        expect(indexNames, contains('idx_user_comments_doc_node'));
        expect(indexNames, contains('idx_favorite_passages_book_ch'));
      },
    );

    test(
      'migrates from schema version 18 to 19 and clears bible_verses while preserving user data',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE bible_verses (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                book_number INT NOT NULL,
                book_name TEXT NOT NULL,
                chapter INT NOT NULL,
                verse_number INT NOT NULL,
                verse_text TEXT NOT NULL,
                translation_code TEXT NOT NULL
              );
              CREATE TABLE user_comments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                document_id TEXT NOT NULL,
                section_index INT NOT NULL,
                node_id TEXT NOT NULL,
                comment_text TEXT NOT NULL,
                text_preview TEXT,
                created_at DATETIME NOT NULL
              );
              INSERT INTO bible_verses (book_number, book_name, chapter, verse_number, verse_text, translation_code)
              VALUES (21, 'Psalms', 8, 10, 'O Lord, our Lord, how admirable is your name throughout all the earth! (9 - 10)', 'CPDV');
              INSERT INTO user_comments (document_id, section_index, node_id, comment_text, created_at)
              VALUES ('bible_21_8_10', 8, 'node1', 'My psalm 8 comment', 1700000000);
              PRAGMA user_version = 18;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        // Verses should be cleared by the v19 migration to force reseed
        final verses = await migratedDb.select(migratedDb.bibleVerses).get();
        expect(verses, isEmpty);

        // User notes/comments should be preserved!
        final comments = await migratedDb.select(migratedDb.userComments).get();
        expect(comments.length, equals(1));
        expect(comments.first.commentText, equals('My psalm 8 comment'));
      },
    );

    test(
      'migrates from schema version 19 to 20 and creates library_ribbons table',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE book_reading_positions (
                book_id TEXT NOT NULL PRIMARY KEY,
                volume_key TEXT,
                section_index INT NOT NULL DEFAULT 0,
                section_id TEXT,
                updated_at DATETIME NOT NULL
              );
              INSERT INTO book_reading_positions (book_id, volume_key, section_index, section_id, updated_at)
              VALUES ('augustine_confessions', 'book8', 11, 'sec_conf_8_12', 1700000000);
              PRAGMA user_version = 19;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        // Existing reading position is preserved
        final pos = await migratedDb.getBookReadingPosition(
          'augustine_confessions',
        );
        expect(pos, isNotNull);
        expect(pos!.volumeKey, equals('book8'));
        expect(pos.sectionIndex, equals(11));

        // New library_ribbons table is ready and writable
        await migratedDb.setLibraryRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 0,
          volumeKey: 'book8',
          sectionIndex: 11,
          sectionId: 'sec_conf_8_12',
          sectionTitle: 'Chapter 12',
        );
        final ribbons = await migratedDb.getLibraryRibbons(
          'augustine_confessions',
        );
        expect(ribbons.length, equals(1));
        expect(ribbons.first.ribbonIndex, equals(0));
        expect(ribbons.first.volumeKey, equals('book8'));
        expect(ribbons.first.sectionId, equals('sec_conf_8_12'));
        expect(ribbons.first.sectionTitle, equals('Chapter 12'));
      },
    );

    test(
      'library_ribbons scopes per-book, deduplicates per section, supports multi-volume series, and deletes cleanly',
      () async {
        final db = BibleDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        // Place Red ribbon on Confessions Book I Ch. 1 and Gold on Book VIII Ch. 1
        // (same sectionIndex 0, different volumeKey -> both persist).
        await db.setLibraryRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 0,
          volumeKey: 'book1',
          sectionIndex: 0,
          sectionId: 'sec_b1_1',
          sectionTitle: 'Chapter 1',
        );
        await db.setLibraryRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 1,
          volumeKey: 'book8',
          sectionIndex: 0,
          sectionId: 'sec_b8_1',
          sectionTitle: 'Chapter 1',
        );
        // Another book's ribbon does not leak into Confessions
        await db.setLibraryRibbon(
          bookId: 'first_clement',
          ribbonIndex: 0,
          sectionIndex: 1,
          sectionId: 'sec_clement_2',
          sectionTitle: 'Chapter 2',
        );

        var confRibbons = await db.getLibraryRibbons('augustine_confessions');
        expect(confRibbons.length, equals(2));
        expect(confRibbons.map((r) => r.ribbonIndex), equals([0, 1]));

        // Placing Green ribbon on Book I Ch. 1 replaces Red on that same section
        await db.setLibraryRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 2,
          volumeKey: 'book1',
          sectionIndex: 0,
          sectionId: 'sec_b1_1',
          sectionTitle: 'Chapter 1',
        );
        confRibbons = await db.getLibraryRibbons('augustine_confessions');
        expect(confRibbons.length, equals(2));
        expect(confRibbons.map((r) => r.ribbonIndex), equals([1, 2]));

        // Moving Green ribbon to Book VIII Ch. 12 updates slot 2 in place
        await db.setLibraryRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 2,
          volumeKey: 'book8',
          sectionIndex: 11,
          sectionId: 'sec_b8_12',
          sectionTitle: 'Chapter 12',
        );
        confRibbons = await db.getLibraryRibbons('augustine_confessions');
        expect(confRibbons.length, equals(2));
        final green = confRibbons.firstWhere((r) => r.ribbonIndex == 2);
        expect(green.volumeKey, equals('book8'));
        expect(green.sectionIndex, equals(11));
        expect(green.sectionId, equals('sec_b8_12'));

        // getAllLibraryRibbons returns ribbons across books
        final allRibbons = await db.getAllLibraryRibbons();
        expect(allRibbons.length, equals(3));

        // deleteLibraryRibbon removes only the specified book + slot
        final deleted = await db.deleteLibraryRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 2,
        );
        expect(deleted, equals(1));
        confRibbons = await db.getLibraryRibbons('augustine_confessions');
        expect(confRibbons.map((r) => r.ribbonIndex), equals([1]));
        final clementRibbons = await db.getLibraryRibbons('first_clement');
        expect(clementRibbons.length, equals(1));

        // Atomic toggleLibraryRibbon: empty/whitespace strings normalize to null,
        // sectionId==null deduplication falls back to sectionIndex, and same-slot
        // toggle removes cleanly.
        final placed1 = await db.toggleLibraryRibbon(
          bookId: 'didache',
          ribbonIndex: 0,
          volumeKey: '',
          sectionIndex: 3,
          sectionId: '',
          sectionTitle: '   ',
        );
        expect(placed1, isTrue);
        var didacheRibbons = await db.getLibraryRibbons('didache');
        expect(didacheRibbons.length, equals(1));
        expect(didacheRibbons.first.volumeKey, isNull);
        expect(didacheRibbons.first.sectionId, isNull);
        expect(didacheRibbons.first.sectionTitle, isNull);

        // Toggling a different slot on the same sectionIndex replaces slot 0.
        final placed2 = await db.toggleLibraryRibbon(
          bookId: 'didache',
          ribbonIndex: 3,
          sectionIndex: 3,
          sectionId: 'sec_didache_4',
          sectionTitle: '  Chapter 4  ',
        );
        expect(placed2, isTrue);
        didacheRibbons = await db.getLibraryRibbons('didache');
        expect(didacheRibbons.length, equals(1));
        expect(didacheRibbons.first.ribbonIndex, equals(3));
        expect(didacheRibbons.first.sectionTitle, equals('Chapter 4'));

        // Toggling the same slot on the same section removes it atomically.
        final placed3 = await db.toggleLibraryRibbon(
          bookId: 'didache',
          ribbonIndex: 3,
          sectionIndex: 3,
          sectionId: 'sec_didache_4',
        );
        expect(placed3, isFalse);
        expect(await db.getLibraryRibbons('didache'), isEmpty);
      },
    );

    test(
      'v19 to v20 migration is idempotent when library_ribbons already exists',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE library_ribbons (
                book_id TEXT NOT NULL,
                ribbon_index INT NOT NULL,
                volume_key TEXT,
                section_index INT NOT NULL,
                section_id TEXT,
                section_title TEXT,
                updated_at DATETIME NOT NULL,
                PRIMARY KEY (book_id, ribbon_index)
              );
              INSERT INTO library_ribbons (book_id, ribbon_index, section_index, section_title, updated_at)
              VALUES ('didache', 0, 2, 'Chapter 3', 1700000000);
              PRAGMA user_version = 19;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));
        final ribbons = await migratedDb.getLibraryRibbons('didache');
        expect(ribbons.length, equals(1));
        expect(ribbons.first.sectionIndex, equals(2));
      },
    );

    test(
      'migrates from schema version 20 to 21 and adds font_size column defaulting to 16.0',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE user_settings (
                id INT NOT NULL PRIMARY KEY,
                primary_language_code TEXT NOT NULL DEFAULT 'english',
                compare_language_code TEXT NOT NULL DEFAULT 'latin',
                primary_bible_translation TEXT NOT NULL DEFAULT 'CPDV',
                compare_bible_translation TEXT NOT NULL DEFAULT 'none',
                preferred_versions TEXT,
                haptics_enabled INT NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INT NOT NULL DEFAULT 1,
                show_bible_translation_selectors INT NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INT NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                angelus_reminder_enabled INT NOT NULL DEFAULT 0,
                angelus_morning_enabled INT NOT NULL DEFAULT 0,
                angelus_midday_enabled INT NOT NULL DEFAULT 1,
                angelus_evening_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_hour INT NOT NULL DEFAULT 20,
                rosary_reminder_minute INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_hour INT NOT NULL DEFAULT 7,
                morning_prayer_reminder_minute INT NOT NULL DEFAULT 0,
                night_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                night_prayer_reminder_hour INT NOT NULL DEFAULT 21,
                night_prayer_reminder_minute INT NOT NULL DEFAULT 30,
                bible_ribbons TEXT
              );
              INSERT INTO user_settings (id, primary_bible_translation)
              VALUES (1, 'DRC');
              PRAGMA user_version = 20;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        final loaded = await migratedDb.getUserSettings();
        expect(loaded, isNotNull);
        expect(loaded!.primaryBibleTranslation, equals('DRC'));
        expect(loaded.fontSize, equals(16.0));

        await migratedDb.saveUserSettings(loaded.copyWith(fontSize: 22.0));
        final updated = await migratedDb.getUserSettings();
        expect(updated!.fontSize, equals(22.0));
      },
    );

    test(
      'v20 to v21 migration is idempotent when font_size column already exists',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE user_settings (
                id INT NOT NULL PRIMARY KEY,
                primary_language_code TEXT NOT NULL DEFAULT 'english',
                compare_language_code TEXT NOT NULL DEFAULT 'latin',
                primary_bible_translation TEXT NOT NULL DEFAULT 'CPDV',
                compare_bible_translation TEXT NOT NULL DEFAULT 'none',
                preferred_versions TEXT,
                haptics_enabled INT NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INT NOT NULL DEFAULT 1,
                show_bible_translation_selectors INT NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INT NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                angelus_reminder_enabled INT NOT NULL DEFAULT 0,
                angelus_morning_enabled INT NOT NULL DEFAULT 0,
                angelus_midday_enabled INT NOT NULL DEFAULT 1,
                angelus_evening_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_hour INT NOT NULL DEFAULT 20,
                rosary_reminder_minute INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_hour INT NOT NULL DEFAULT 7,
                morning_prayer_reminder_minute INT NOT NULL DEFAULT 0,
                night_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                night_prayer_reminder_hour INT NOT NULL DEFAULT 21,
                night_prayer_reminder_minute INT NOT NULL DEFAULT 30,
                bible_ribbons TEXT,
                font_size REAL NOT NULL DEFAULT 16.0
              );
              INSERT INTO user_settings (id, font_size) VALUES (1, 20.5);
              PRAGMA user_version = 20;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        final loaded = await migratedDb.getUserSettings();
        expect(loaded, isNotNull);
        expect(loaded!.fontSize, equals(20.5));
      },
    );

    test(
      'migrates from schema version 21 to 22 and creates empty library_desk_books table with add/get/remove',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE book_reading_positions (
                book_id TEXT NOT NULL PRIMARY KEY,
                volume_key TEXT,
                section_index INT NOT NULL DEFAULT 0,
                section_id TEXT,
                updated_at DATETIME NOT NULL
              );
              INSERT INTO book_reading_positions (book_id, section_index, updated_at)
              VALUES ('didache_lightfoot', 2, 1700000000);
              PRAGMA user_version = 21;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        // Desk starts empty even when reading positions exist (explicit-only desk)
        expect(await migratedDb.getLibraryDeskBooks(), isEmpty);

        final t1 = DateTime(2026, 12, 24, 10);
        final t2 = DateTime(2026, 12, 25, 10);
        await migratedDb.addBookToDesk('didache_lightfoot', addedAt: t1);
        await migratedDb.addBookToDesk('augustine_confessions', addedAt: t2);

        final desk = await migratedDb.getLibraryDeskBooks();
        expect(
          desk.map((d) => d.bookId).toList(),
          equals(['augustine_confessions', 'didache_lightfoot']),
        );

        await migratedDb.removeBookFromDesk('augustine_confessions');
        final remaining = await migratedDb.getLibraryDeskBooks();
        expect(
          remaining.map((d) => d.bookId).toList(),
          equals(['didache_lightfoot']),
        );

        final allPositions = await migratedDb.getAllBookReadingPositions();
        expect(
          allPositions.map((p) => p.bookId),
          contains('didache_lightfoot'),
        );
      },
    );

    test(
      'v21 to v22 migration is idempotent when library_desk_books already exists',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE library_desk_books (
                book_id TEXT NOT NULL PRIMARY KEY,
                added_at DATETIME NOT NULL
              );
              INSERT INTO library_desk_books (book_id, added_at)
              VALUES ('kempis_imitation_of_christ', 1700000000);
              PRAGMA user_version = 21;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));
        final desk = await migratedDb.getLibraryDeskBooks();
        expect(
          desk.map((d) => d.bookId).toList(),
          equals(['kempis_imitation_of_christ']),
        );
      },
    );

    test(
      'migrates from schema version 22 to 23 and creates novena_trackers table and novena reminder settings',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE user_settings (
                id INT NOT NULL PRIMARY KEY,
                primary_language_code TEXT NOT NULL DEFAULT 'english',
                compare_language_code TEXT NOT NULL DEFAULT 'latin',
                primary_bible_translation TEXT NOT NULL DEFAULT 'CPDV',
                compare_bible_translation TEXT NOT NULL DEFAULT 'none',
                preferred_versions TEXT,
                haptics_enabled INT NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INT NOT NULL DEFAULT 1,
                show_bible_translation_selectors INT NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INT NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                angelus_reminder_enabled INT NOT NULL DEFAULT 0,
                angelus_morning_enabled INT NOT NULL DEFAULT 0,
                angelus_midday_enabled INT NOT NULL DEFAULT 1,
                angelus_evening_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_hour INT NOT NULL DEFAULT 20,
                rosary_reminder_minute INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_hour INT NOT NULL DEFAULT 7,
                morning_prayer_reminder_minute INT NOT NULL DEFAULT 0,
                night_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                night_prayer_reminder_hour INT NOT NULL DEFAULT 21,
                night_prayer_reminder_minute INT NOT NULL DEFAULT 30,
                bible_ribbons TEXT,
                font_size REAL NOT NULL DEFAULT 16.0
              );
              INSERT INTO user_settings (id, primary_bible_translation, font_size)
              VALUES (1, 'DRC', 18.0);
              CREATE TABLE library_desk_books (
                book_id TEXT NOT NULL PRIMARY KEY,
                added_at DATETIME NOT NULL
              );
              INSERT INTO library_desk_books (book_id, added_at)
              VALUES ('didache_lightfoot', 1700000000);
              PRAGMA user_version = 22;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));

        // Existing user_settings preserved with sensible novena reminder defaults.
        final loaded = await migratedDb.getUserSettings();
        expect(loaded, isNotNull);
        expect(loaded!.primaryBibleTranslation, equals('DRC'));
        expect(loaded.fontSize, equals(18.0));
        expect(loaded.novenaReminderEnabled, isFalse);
        expect(loaded.novenaReminderHour, equals(20));
        expect(loaded.novenaReminderMinute, equals(0));

        await migratedDb.saveUserSettings(
          loaded.copyWith(
            novenaReminderEnabled: true,
            novenaReminderHour: 8,
            novenaReminderMinute: 30,
          ),
        );
        final updatedSettings = await migratedDb.getUserSettings();
        expect(updatedSettings!.novenaReminderEnabled, isTrue);
        expect(updatedSettings.novenaReminderHour, equals(8));
        expect(updatedSettings.novenaReminderMinute, equals(30));

        // novena_trackers table works end-to-end.
        expect(await migratedDb.getAllNovenaTrackers(), isEmpty);
        final now = DateTime(2026, 3, 10, 9, 0);
        await migratedDb.upsertNovenaTracker(
          novenaId: 'novena-of-grace',
          intention: 'For peace',
          completedDays: '1,2',
          currentDay: 3,
          startedAt: now,
          updatedAt: now,
        );
        final tracker = await migratedDb.getNovenaTracker('novena-of-grace');
        expect(tracker, isNotNull);
        expect(tracker!.intention, equals('For peace'));
        expect(tracker.currentDay, equals(3));

        await migratedDb.deleteNovenaTracker('novena-of-grace');
        expect(await migratedDb.getAllNovenaTrackers(), isEmpty);

        // Existing library_desk_books rows preserved.
        final desk = await migratedDb.getLibraryDeskBooks();
        expect(desk.map((d) => d.bookId), contains('didache_lightfoot'));
      },
    );

    test(
      'v22 to v23 migration is idempotent when novena_trackers and novena reminder columns already exist',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE user_settings (
                id INT NOT NULL PRIMARY KEY,
                primary_language_code TEXT NOT NULL DEFAULT 'english',
                compare_language_code TEXT NOT NULL DEFAULT 'latin',
                primary_bible_translation TEXT NOT NULL DEFAULT 'CPDV',
                compare_bible_translation TEXT NOT NULL DEFAULT 'none',
                preferred_versions TEXT,
                haptics_enabled INT NOT NULL DEFAULT 1,
                app_theme_mode_code TEXT NOT NULL DEFAULT 'marian_blue',
                sunday_notifications_enabled INT NOT NULL DEFAULT 1,
                show_bible_translation_selectors INT NOT NULL DEFAULT 0,
                bible_numbering_system_code TEXT NOT NULL DEFAULT 'vulgate',
                prayer_catalog_version INT NOT NULL DEFAULT 0,
                last_bible_book_number INT NOT NULL DEFAULT 1,
                last_bible_chapter INT NOT NULL DEFAULT 1,
                missal_readings_only INT NOT NULL DEFAULT 0,
                missal_hidden_prayers TEXT,
                angelus_reminder_enabled INT NOT NULL DEFAULT 0,
                angelus_morning_enabled INT NOT NULL DEFAULT 0,
                angelus_midday_enabled INT NOT NULL DEFAULT 1,
                angelus_evening_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_enabled INT NOT NULL DEFAULT 0,
                rosary_reminder_hour INT NOT NULL DEFAULT 20,
                rosary_reminder_minute INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                morning_prayer_reminder_hour INT NOT NULL DEFAULT 7,
                morning_prayer_reminder_minute INT NOT NULL DEFAULT 0,
                night_prayer_reminder_enabled INT NOT NULL DEFAULT 0,
                night_prayer_reminder_hour INT NOT NULL DEFAULT 21,
                night_prayer_reminder_minute INT NOT NULL DEFAULT 30,
                bible_ribbons TEXT,
                font_size REAL NOT NULL DEFAULT 16.0,
                novena_reminder_enabled INT NOT NULL DEFAULT 0,
                novena_reminder_hour INT NOT NULL DEFAULT 9,
                novena_reminder_minute INT NOT NULL DEFAULT 0
              );
              INSERT INTO user_settings (id, novena_reminder_enabled, novena_reminder_hour, novena_reminder_minute)
              VALUES (1, 1, 19, 15);
              CREATE TABLE novena_trackers (
                novena_id TEXT NOT NULL PRIMARY KEY,
                intention TEXT NOT NULL DEFAULT '',
                completed_days TEXT NOT NULL DEFAULT '',
                current_day INT NOT NULL DEFAULT 1,
                started_at DATETIME NOT NULL,
                updated_at DATETIME NOT NULL,
                completed_at DATETIME
              );
              INSERT INTO novena_trackers (novena_id, intention, completed_days, current_day, started_at, updated_at)
              VALUES ('st-joseph', 'For work', '1', 2, 1700000000, 1700000000);
              PRAGMA user_version = 22;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));
        final loaded = await migratedDb.getUserSettings();
        expect(loaded!.novenaReminderEnabled, isTrue);
        expect(loaded.novenaReminderHour, equals(19));
        expect(loaded.novenaReminderMinute, equals(15));

        final trackers = await migratedDb.getAllNovenaTrackers();
        expect(trackers.length, equals(1));
        expect(trackers.first.novenaId, equals('st-joseph'));
      },
    );

    test(
      'migrates from schema version 23 to 24 and creates conscience_drafts table',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE novena_trackers (
                novena_id TEXT NOT NULL PRIMARY KEY,
                intention TEXT NOT NULL DEFAULT '',
                completed_days TEXT NOT NULL DEFAULT '',
                current_day INT NOT NULL DEFAULT 1,
                started_at DATETIME NOT NULL,
                updated_at DATETIME NOT NULL,
                completed_at DATETIME
              );
              INSERT INTO novena_trackers (novena_id, intention, completed_days, current_day, started_at, updated_at)
              VALUES ('st-jude', 'For healing', '1,2', 3, 1700000000, 1700000000);
              PRAGMA user_version = 23;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));
        expect(await migratedDb.getConscienceDraft(), isNull);

        await migratedDb.upsertConscienceDraft(
          guideId: 'seven_deadly_sins',
          timeSinceConfession: '1 month',
          responsesJson:
              '{"sds_pride_superior":{"status":"confess","count":2}}',
          customItemsJson: '[{"id":"c1","text":"Impatience","count":1}]',
          penanceNote: '3 Hail Marys',
          updatedAt: DateTime(2026, 4, 1, 10, 0),
        );

        final draft = await migratedDb.getConscienceDraft();
        expect(draft, isNotNull);
        expect(draft!.guideId, equals('seven_deadly_sins'));
        expect(draft.timeSinceConfession, equals('1 month'));
        expect(draft.penanceNote, equals('3 Hail Marys'));

        await migratedDb.clearConscienceDraft();
        expect(await migratedDb.getConscienceDraft(), isNull);

        // Existing novena_trackers rows preserved.
        final trackers = await migratedDb.getAllNovenaTrackers();
        expect(trackers.map((t) => t.novenaId), contains('st-jude'));
      },
    );

    test(
      'v23 to v24 migration is idempotent when conscience_drafts already exists',
      () async {
        final rawDb = NativeDatabase.memory(
          setup: (db) {
            db.execute('''
              CREATE TABLE conscience_drafts (
                id INT NOT NULL PRIMARY KEY,
                guide_id TEXT NOT NULL DEFAULT 'ten_commandments',
                time_since_confession TEXT NOT NULL DEFAULT '',
                responses_json TEXT NOT NULL DEFAULT '{}',
                custom_items_json TEXT NOT NULL DEFAULT '[]',
                penance_note TEXT NOT NULL DEFAULT '',
                updated_at DATETIME NOT NULL
              );
              INSERT INTO conscience_drafts (id, guide_id, time_since_confession, responses_json, custom_items_json, penance_note, updated_at)
              VALUES (1, 'daily_examen', '2 weeks', '{}', '[]', '1 Our Father', 1700000000);
              PRAGMA user_version = 23;
            ''');
          },
        );
        final migratedDb = BibleDatabase(rawDb);
        addTearDown(migratedDb.close);

        expect(migratedDb.schemaVersion, equals(24));
        final draft = await migratedDb.getConscienceDraft();
        expect(draft, isNotNull);
        expect(draft!.guideId, equals('daily_examen'));
        expect(draft.timeSinceConfession, equals('2 weeks'));
        expect(draft.penanceNote, equals('1 Our Father'));
      },
    );

    test(
      'creates composite indexes on fresh database initialization',
      () async {
        final freshDb = BibleDatabase(NativeDatabase.memory());
        addTearDown(freshDb.close);

        expect(freshDb.schemaVersion, equals(24));

        final indexResult = await freshDb
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
            .get();
        final indexNames = indexResult
            .map((r) => r.data['name'] as String)
            .toSet();

        expect(indexNames, contains('idx_bible_verses_lookup'));
        expect(indexNames, contains('idx_lectionary_key'));
        expect(indexNames, contains('idx_user_comments_doc_node'));
        expect(indexNames, contains('idx_favorite_passages_book_ch'));
      },
    );

    test(
      'self-heals corrupted single-word Psalm 1:1 during ensureBookPopulated',
      () async {
        // Insert a corrupted single-word Psalm 1:1
        await testDb
            .into(testDb.bibleVerses)
            .insert(
              BibleVersesCompanion.insert(
                bookNumber: 21,
                bookName: 'Psalms',
                chapter: 1,
                verseNumber: 1,
                verseText: 'Blessed',
                translationCode: 'CPDV',
              ),
            );

        final initial = await testDb.getChapterVerses('CPDV', 21, 1);
        expect(initial.length, equals(1));
        expect(initial.first.verseText, equals('Blessed'));

        // Calling ensureBookPopulated should detect the corruption and re-populate
        await testDb.ensureBookPopulated(
          21,
          'Psalms',
          'PSA',
          translation: 'CPDV',
        );

        final healed = await testDb.getChapterVerses('CPDV', 21, 1);
        expect(healed.length, greaterThan(1));
        expect(healed.first.verseText, isNot(equals('Blessed')));
        expect(healed.first.verseText, startsWith('Blessed is the man'));
      },
    );

    test(
      'CPDV Psalms does not contain trailing alternate chapter numbering in Psalm 8:10 or 9:39',
      () async {
        await testDb.ensureBookPopulated(
          21,
          'Psalms',
          'PSA',
          translation: 'CPDV',
        );

        final ps8Verses = await testDb.getChapterVerses('CPDV', 21, 8);
        final ps8v10 = ps8Verses.firstWhere((v) => v.verseNumber == 10);
        expect(
          ps8v10.verseText,
          equals(
            'O Lord, our Lord, how admirable is your name throughout all the earth!',
          ),
        );
        expect(ps8v10.verseText, isNot(contains('(9 - 10)')));

        final ps9Verses = await testDb.getChapterVerses('CPDV', 21, 9);
        final ps9v39 = ps9Verses.firstWhere((v) => v.verseNumber == 39);
        expect(
          ps9v39.verseText,
          equals(
            'so as to judge for the orphan and the humble, so that man may no longer presume to magnify himself upon the earth.',
          ),
        );
        expect(ps9v39.verseText, isNot(contains('(11)')));
      },
    );

    test(
      'regression test: all CPDV Psalms verses do not match trailing alternate chapter numbering',
      () async {
        await testDb.ensureBookPopulated(
          21,
          'Psalms',
          'PSA',
          translation: 'CPDV',
        );

        final query = testDb.select(testDb.bibleVerses)
          ..where(
            (t) => t.bookNumber.equals(21) & t.translationCode.equals('CPDV'),
          );
        final allPsalmsVerses = await query.get();

        expect(allPsalmsVerses, isNotEmpty);
        // Regression check for sacredbible.org scraping artifact where the next Psalm's
        // alternate Masoretic chapter number (e.g. "(9 - 10)", "(11)", "(119)") was erroneously
        // appended to the final verse of the preceding Psalm. While a general verse could theoretically
        // end in a parenthetical, CPDV Psalms verses do not end in numeric chapter ranges of this form.
        final trailingAlphaAlternatePattern = RegExp(
          r'\(\d+[A-Za-z]?( - \d+[A-Za-z]?)?\)\s*$',
        );
        for (final verse in allPsalmsVerses) {
          expect(
            trailingAlphaAlternatePattern.hasMatch(verse.verseText),
            isFalse,
            reason:
                'Psalm ${verse.chapter}:${verse.verseNumber} has trailing alphanumeric alternate numbering: "${verse.verseText}"',
          );
        }
      },
    );
  });
}
