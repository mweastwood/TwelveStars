import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/lectionary_resolver.dart';
import 'package:twelve_stars/logic/lectionary_responses.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/psalm_response_service.dart';
import 'package:twelve_stars/widgets/reader/mass_psalm_widgets.dart';

void main() {
  group('resolvePsalmStanzas', () {
    test(
      'preserves comma-separated stanza boundaries with Vulgate mapping',
      () {
        // Modern Psalm 95:1-2, 3-5, 6-7ab -> Vulgate Psalm 94
        final stanzas = resolvePsalmStanzas(
          bookNumber: 21,
          defaultChapter: 95,
          defaultVerseRange: '1-2, 3-5, 6-7ab',
          citation: 'Psalm 95:1-2, 3-5, 6-7ab',
        );
        expect(stanzas, [
          [
            const ChapterVerseRange(chapter: 94, verses: [1, 2]),
          ],
          [
            const ChapterVerseRange(chapter: 94, verses: [3, 4, 5]),
          ],
          [
            const ChapterVerseRange(chapter: 94, verses: [6, 7]),
          ],
        ]);
      },
    );

    test('repeats shared boundary half-verses in both adjacent stanzas', () {
      // Modern Psalm 23:1-3a, 3b-4, 5, 6 -> Vulgate Psalm 22
      final stanzas = resolvePsalmStanzas(
        bookNumber: 21,
        defaultChapter: 23,
        defaultVerseRange: '1-3a, 3b-4, 5, 6',
        citation: 'Psalm 23:1-3a, 3b-4, 5, 6',
      );
      expect(stanzas, [
        [
          const ChapterVerseRange(chapter: 22, verses: [1, 2, 3]),
        ],
        [
          const ChapterVerseRange(chapter: 22, verses: [3, 4]),
        ],
        [
          const ChapterVerseRange(chapter: 22, verses: [5]),
        ],
        [
          const ChapterVerseRange(chapter: 22, verses: [6]),
        ],
      ]);
    });

    test(
      'keeps conjunctions (and / &) within the same stanza in liturgical order',
      () {
        // Modern Psalm 136:1 and 23-24, 10-12, 13-15 -> Vulgate Psalm 135
        final stanzas = resolvePsalmStanzas(
          bookNumber: 21,
          defaultChapter: 136,
          defaultVerseRange: '1 and 23-24, 10-12, 13-15',
          citation: 'Psalm 136:1 and 23-24, 10-12, 13-15',
        );
        expect(stanzas, [
          [
            const ChapterVerseRange(chapter: 135, verses: [1, 23, 24]),
          ],
          [
            const ChapterVerseRange(chapter: 135, verses: [10, 11, 12]),
          ],
          [
            const ChapterVerseRange(chapter: 135, verses: [13, 14, 15]),
          ],
        ]);

        final ampersandStanzas = resolvePsalmStanzas(
          bookNumber: 21,
          defaultChapter: 1,
          defaultVerseRange: '1-2, 3, 4 & 6',
          citation: 'Psalm 1:1-2, 3, 4 & 6',
        );
        expect(ampersandStanzas, [
          [
            const ChapterVerseRange(chapter: 1, verses: [1, 2]),
          ],
          [
            const ChapterVerseRange(chapter: 1, verses: [3]),
          ],
          [
            const ChapterVerseRange(chapter: 1, verses: [4, 6]),
          ],
        ]);
      },
    );

    test('handles semicolon cross-chapter Psalm 42/43 citations', () {
      final stanzas = resolvePsalmStanzas(
        bookNumber: 21,
        defaultChapter: 42,
        defaultVerseRange: '2-3; 43',
        citation: 'Psalm 42:2-3; 43:3, 4',
      );
      expect(stanzas, [
        [
          const ChapterVerseRange(chapter: 41, verses: [2, 3]),
        ],
        [
          const ChapterVerseRange(chapter: 42, verses: [3]),
        ],
        [
          const ChapterVerseRange(chapter: 42, verses: [4]),
        ],
      ]);
    });

    test('handles chained dashes and split Vulgate psalms', () {
      final chained = resolvePsalmStanzas(
        bookNumber: 21,
        defaultChapter: 85,
        defaultVerseRange: '9-10-11-12, 13-14',
        citation: 'Psalm 85:9-10-11-12, 13-14',
      );
      expect(chained, [
        [
          const ChapterVerseRange(chapter: 84, verses: [9, 10, 11, 12]),
        ],
        [
          const ChapterVerseRange(chapter: 84, verses: [13, 14]),
        ],
      ]);

      // Modern Psalm 116:12-13, 15-16, 17-18 -> Vulgate Psalm 115:3-4, 6-7, 8-9
      final split = resolvePsalmStanzas(
        bookNumber: 21,
        defaultChapter: 116,
        defaultVerseRange: '12-13, 15-16, 17-18',
        citation: 'Psalm 116:12-13, 15-16, 17-18',
      );
      expect(split, [
        [
          const ChapterVerseRange(chapter: 115, verses: [3, 4]),
        ],
        [
          const ChapterVerseRange(chapter: 115, verses: [6, 7]),
        ],
        [
          const ChapterVerseRange(chapter: 115, verses: [8, 9]),
        ],
      ]);
    });

    test('deduplicates repeated verse numbers within a single stanza', () {
      final stanzas = resolvePsalmStanzas(
        bookNumber: 21,
        defaultChapter: 13,
        defaultVerseRange: '6ab and 6c',
        citation: 'Psalm 13:6ab and 6c',
      );
      expect(stanzas, [
        [
          const ChapterVerseRange(chapter: 12, verses: [6]),
        ],
      ]);
    });
  });

  group('lectionary.json psalm dataset integrity', () {
    late List<dynamic> lectionaryData;
    late Map<String, PsalmResponseSpec> parsedResponses;

    setUpAll(() {
      final file = File('assets/bible/lectionary.json');
      expect(file.existsSync(), isTrue);
      lectionaryData = jsonDecode(file.readAsStringSync()) as List<dynamic>;
      parsedResponses = PsalmResponseService.parseEntriesFromJson(
        lectionaryData,
      );
    });

    test('all 697 psalm entries have valid stanzas and response specs', () {
      final psalms = lectionaryData
          .whereType<Map<String, dynamic>>()
          .where((e) => (e['reading_type'] as String?) == 'psalm')
          .toList();
      expect(psalms.length, 697);

      for (final psalm in psalms) {
        final key = psalm['reading_key'] as String;
        final bookNumber = psalm['book_number'] as int;
        final chapter = psalm['chapter'] as int;
        final verseRange = psalm['verse_range'] as String;
        final citation = psalm['citation'] as String;

        final stanzas = resolvePsalmStanzas(
          bookNumber: bookNumber,
          defaultChapter: chapter,
          defaultVerseRange: verseRange,
          citation: citation,
        );
        expect(stanzas, isNotEmpty, reason: 'No stanzas resolved for $key');

        final spec = parsedResponses[key];
        expect(spec, isNotNull, reason: 'Missing response spec for $key');
        expect(spec!.hasRefrain, isTrue, reason: 'Empty refrain for $key');

        final bookName = psalm['book_name'] as String;
        for (final system in BibleNumberingSystem.values) {
          final headerCit = formatLectionaryPsalmCitation(
            bookNumber: bookNumber,
            bookName: bookName,
            defaultChapter: chapter,
            defaultVerseRange: verseRange,
            citation: citation,
            numberingSystem: system,
          );
          expect(
            headerCit,
            isNotEmpty,
            reason: 'Empty header for $key ($system)',
          );
          if (bookNumber == 21) {
            expect(
              headerCit.startsWith('Psalm '),
              isTrue,
              reason:
                  'Expected singular Psalm prefix for $key ($system): $headerCit',
            );
          } else {
            expect(
              headerCit.startsWith('$bookName '),
              isTrue,
              reason:
                  'Expected full book name "$bookName" for $key ($system): $headerCit',
            );
          }
        }

        if (!spec.isAlleluia) {
          final ranges = spec.resolveVulgateRanges(
            defaultBookNumber: bookNumber,
            defaultChapter: chapter,
          );
          expect(
            ranges,
            isNotEmpty,
            reason: 'Response ref failed to resolve for $key',
          );
          final vulCoords = [
            for (final r in ranges)
              if (r.verses != null)
                for (final v in r.verses!) (chapter: r.chapter, verse: v),
          ];
          final targetBook = spec.targetBookNumber(bookNumber);
          final targetBookName = targetBook == 21 ? 'Psalms' : bookName;
          for (final system in BibleNumberingSystem.values) {
            final respCit = formatPsalmResponseCitation(
              bookNumber: targetBook,
              bookName: targetBookName,
              vulgateCoords: vulCoords,
              numberingSystem: system,
            );
            expect(
              respCit,
              isNotEmpty,
              reason: 'Empty response citation for $key ($system)',
            );
            if (targetBook == 21) {
              expect(
                respCit.startsWith('Psalm '),
                isTrue,
                reason:
                    'Expected singular Psalm prefix in banner for $key ($system): $respCit',
              );
            }
          }
        }
      }
    });

    test('spot-checks canonical liturgical refrains', () {
      // Sat 34th Week OT II: Ps 95:1-2, 3-5, 6-7ab -> R. v. 8 (Vulgate 94:8)
      final ps95 = parsedResponses['season_ordinary_time_34_saturday_2']!;
      expect(ps95.verseRef, '8');
      expect(
        ps95.resolveVulgateRanges(defaultBookNumber: 21, defaultChapter: 95),
        [
          const ChapterVerseRange(chapter: 94, verses: [8]),
        ],
      );

      // Holy Thursday: Ps 116 -> R. 1 Cor 10:16
      final holyThursday = parsedResponses['triduum_holy_thursday']!;
      expect(holyThursday.bookNumber, 55);
      expect(holyThursday.chapter, 10);
      expect(holyThursday.verseRef, '16');

      // Advent 1 Mon: Ps 19 -> R. John 6:68 (Vulgate John 6:69)
      final advent1Mon = parsedResponses['season_advent_1_monday']!;
      expect(advent1Mon.bookNumber, 52);
      expect(advent1Mon.chapter, 6);
      expect(
        advent1Mon.resolveVulgateRanges(
          defaultBookNumber: 21,
          defaultChapter: 19,
        ),
        [
          const ChapterVerseRange(chapter: 6, verses: [69]),
        ],
      );

      // Easter Vigil: Ps 118 -> pure Alleluia
      final easterVigil = parsedResponses['triduum_holy_saturday']!;
      expect(easterVigil.isAlleluia, isTrue);

      // Easter Sunday: Ps 118 -> R. v. 24 + or: Alleluia
      final easterSunday = parsedResponses['season_easter_sunday']!;
      expect(easterSunday.verseRef, '24');
      expect(easterSunday.allowAlleluia, isTrue);

      // Corrected weekday refs: Sat 24th Week OT II (Ps 56:14) & Thu 13th Week OT II (Ps 19:10)
      expect(
        parsedResponses['season_ordinary_time_24_saturday_2']!.verseRef,
        '14',
      );
      expect(
        parsedResponses['season_ordinary_time_13_thursday_2']!.verseRef,
        '10',
      );
    });
  });

  group('PsalmResponseService lifecycle and concurrency', () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      PsalmResponseService.clear();
    });

    tearDown(() {
      PsalmResponseService.clear();
    });

    test(
      'ensureLoaded loads bundled lectionary.json and caches immutably',
      () async {
        expect(PsalmResponseService.isLoaded, isFalse);
        expect(
          PsalmResponseService.getForReadingKey(
            'season_ordinary_time_34_saturday_2',
          ),
          isNull,
        );

        await PsalmResponseService.ensureLoaded();
        expect(PsalmResponseService.isLoaded, isTrue);
        final spec = PsalmResponseService.getForReadingKey(
          'season_ordinary_time_34_saturday_2',
        );
        expect(spec, isNotNull);
        expect(spec!.verseRef, '8');

        // Calling ensureLoaded again returns immediately with cached data
        await PsalmResponseService.ensureLoaded();
        expect(
          PsalmResponseService.getForReadingKey(
            'season_ordinary_time_34_saturday_2',
          ),
          equals(spec),
        );
      },
    );

    test(
      'deduplicates concurrent ensureLoaded calls in the same Zone',
      () async {
        final f1 = PsalmResponseService.ensureLoaded();
        final f2 = PsalmResponseService.ensureLoaded();
        expect(identical(f1, f2), isTrue);
        await Future.wait([f1, f2]);
        expect(PsalmResponseService.isLoaded, isTrue);
      },
    );

    test(
      'load generation guard prevents stale ensureLoaded from overwriting setEmptyForTesting or clear',
      () async {
        final inFlight = PsalmResponseService.ensureLoaded();
        PsalmResponseService.setEmptyForTesting();
        await inFlight;
        expect(PsalmResponseService.isLoaded, isTrue);
        expect(
          PsalmResponseService.getForReadingKey(
            'season_ordinary_time_34_saturday_2',
          ),
          isNull,
        );

        PsalmResponseService.clear();
        final inFlight2 = PsalmResponseService.ensureLoaded();
        PsalmResponseService.clear();
        await inFlight2;
        expect(PsalmResponseService.isLoaded, isFalse);
      },
    );
  });

  group('resolvePsalmStanzas dash-crossing fallback', () {
    test('delegates dash-crossing multi-chapter citations cleanly', () {
      final stanzas = resolvePsalmStanzas(
        bookNumber: 21,
        defaultChapter: 42,
        defaultVerseRange: '2-43:4',
        citation: 'Psalm 42:2-43:4',
      );
      expect(stanzas, hasLength(1));
      expect(stanzas.first.first.chapter, 41);
      expect(stanzas.first.first.startVerseLimit, 2);
      expect(stanzas.first.last.chapter, 42);
      expect(stanzas.first.last.endVerseLimit, 4);
    });
  });

  group('formatLectionaryPsalmCitation & formatPsalmResponseCitation', () {
    test(
      'standardizes Psalm 84 (user screenshot case) across Modern, Vulgate, and Dual',
      () {
        // Modern
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 84,
            defaultVerseRange: '3, 4, 5-6a, 8a',
            citation: 'Psalm 84:3, 4, 5-6a, 8a',
            numberingSystem: BibleNumberingSystem.modern,
          ),
          'Psalm 84:3, 4, 5-6a, 8a',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [(chapter: 83, verse: 2)],
            numberingSystem: BibleNumberingSystem.modern,
          ),
          'Psalm 84:2',
        );

        // Vulgate
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 84,
            defaultVerseRange: '3, 4, 5-6a, 8a',
            citation: 'Psalm 84:3, 4, 5-6a, 8a',
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 83:3, 4, 5-6a, 8a',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [(chapter: 83, verse: 2)],
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 83:2',
        );

        // Dual
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 84,
            defaultVerseRange: '3, 4, 5-6a, 8a',
            citation: 'Psalm 84:3, 4, 5-6a, 8a',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 83 (84):3, 4, 5-6a, 8a',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [(chapter: 83, verse: 2)],
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 83 (84):2',
        );
      },
    );

    test('normalizes abbreviated Ps/PS/Psalms and canticle prefixes', () {
      expect(
        formatLectionaryPsalmCitation(
          bookNumber: 21,
          bookName: 'Psalms',
          defaultChapter: 123,
          defaultVerseRange: '1-2, 2, 3-4',
          citation: 'Ps 123:1-2, 2, 3-4',
          numberingSystem: BibleNumberingSystem.dual,
        ),
        'Psalm 122 (123):1-2, 2, 3-4',
      );
      expect(
        formatLectionaryPsalmCitation(
          bookNumber: 21,
          bookName: 'Psalms',
          defaultChapter: 40,
          defaultVerseRange: '7-11',
          citation: 'Psalms 40:7-11',
          numberingSystem: BibleNumberingSystem.modern,
        ),
        'Psalm 40:7-11',
      );
      expect(
        formatLectionaryPsalmCitation(
          bookNumber: 27,
          bookName: 'Isaiah',
          defaultChapter: 12,
          defaultVerseRange: '2-3, 4, 5-6',
          citation: 'Is 12:2-3, 4, 5-6',
          numberingSystem: BibleNumberingSystem.dual,
        ),
        'Isaiah 12:2-3, 4, 5-6',
      );
    });

    test(
      'handles verse-shifted, cross-chapter, unshifted, and cross-book citations',
      () {
        // Verse-shifted Psalm 116:12-13, 15-16, 17-18 -> Vulgate 115:3-4, 6-7, 8-9
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 116,
            defaultVerseRange: '12-13, 15-16, 17-18',
            citation: 'Psalm 116:12-13, 15-16, 17-18',
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 115:3-4, 6-7, 8-9',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 116,
            defaultVerseRange: '12-13, 15-16, 17-18',
            citation: 'Psalm 116:12-13, 15-16, 17-18',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 115:3-4, 6-7, 8-9 (116:12-13, 15-16, 17-18)',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [(chapter: 115, verse: 4)],
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 115:4 (116:13)',
        );

        // Psalms 10, 115, and 56 (both chapter and verse numbers shift)
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 10,
            defaultVerseRange: '1-2, 3-4, 7-8, 14',
            citation: 'Psalm 10:1-2, 3-4, 7-8, 14',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 9:22-23, 24-25, 28-29, 35 (10:1-2, 3-4, 7-8, 14)',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 115,
            defaultVerseRange: '1-2, 3-4, 15-16',
            citation: 'Psalm 115:1-2, 3-4, 15-16',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 113:9-10, 11-12, 23-24 (115:1-2, 3-4, 15-16)',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 56,
            defaultVerseRange: '10c-12, 13-14',
            citation: 'Psalm 56:10c-12, 13-14',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 55:9c-11, 12-13 (56:10c-12, 13-14)',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [(chapter: 55, verse: 13)],
            numberingSystem: BibleNumberingSystem.dual,
            modernCoordsOverride: const [(chapter: 56, verse: 14)],
          ),
          'Psalm 55:13 (56:14)',
        );

        // Split-boundary single segments (Psalm 116 v.9/10 & Psalm 147 v.11/12)
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 116,
            defaultVerseRange: '8-9, 12-13',
            citation: 'Psalm 116:8-9, 12-13',
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 114:8-9; 115:3-4',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 116,
            defaultVerseRange: '1-19',
            citation: 'Psalm 116:1-19',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 114:1-9; 115:1-10 (116:1-19)',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 147,
            defaultVerseRange: '1-2, 12-13',
            citation: 'Psalm 147:1-2, 12-13',
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 146:1-2; 147:1-2',
        );

        // Shifted canticle Jonah 2 (Vulgate 2:3,4,5,8 <-> Modern 2:2,3,4,7)
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 37,
            bookName: 'Jonah',
            defaultChapter: 2,
            defaultVerseRange: '3, 4, 5, 8',
            citation: 'Jonah 2:3, 4, 5, 8',
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Jonah 2:3, 4, 5, 8',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 37,
            bookName: 'Jonah',
            defaultChapter: 2,
            defaultVerseRange: '3, 4, 5, 8',
            citation: 'Jonah 2:3, 4, 5, 8',
            numberingSystem: BibleNumberingSystem.modern,
          ),
          'Jonah 2:2, 3, 4, 7',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 37,
            bookName: 'Jonah',
            defaultChapter: 2,
            defaultVerseRange: '3, 4, 5, 8',
            citation: 'Jonah 2:3, 4, 5, 8',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Jonah 2:3, 4, 5, 8 (2, 3, 4, 7)',
        );

        // Whole-chapter 'all' across all 3 numbering systems
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 23,
            defaultVerseRange: 'all',
            citation: 'Psalm 23',
            numberingSystem: BibleNumberingSystem.modern,
          ),
          'Psalm 23',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 23,
            defaultVerseRange: 'all',
            citation: 'Psalm 23',
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 22',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 23,
            defaultVerseRange: 'all',
            citation: 'Psalm 23',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 22 (23)',
        );

        // Dash-crossing & ' or ' alternates
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 42,
            defaultVerseRange: '2-43:4',
            citation: 'Psalm 42:2-43:4 or Psalm 42:2-3',
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 41:2-42:4',
        );
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 42,
            defaultVerseRange: '2-43:4',
            citation: 'Psalm 42:2-43:4',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 41:2-42:4 (42:2-43:4)',
        );

        // Deduplication, vulgateOnly collision (John 6:51-52), and cross-Vulgate Modern merge
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [
              (chapter: 94, verse: 8),
              (chapter: 94, verse: 8),
            ],
            numberingSystem: BibleNumberingSystem.vulgate,
          ),
          'Psalm 94:8',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 52,
            bookName: 'John',
            vulgateCoords: const [
              (chapter: 6, verse: 51),
              (chapter: 6, verse: 52),
            ],
            numberingSystem: BibleNumberingSystem.modern,
          ),
          'John 6:51',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 52,
            bookName: 'John',
            vulgateCoords: const [
              (chapter: 6, verse: 51),
              (chapter: 6, verse: 52),
            ],
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'John 6:51-52 (51)',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [
              (chapter: 114, verse: 9),
              (chapter: 115, verse: 1),
            ],
            numberingSystem: BibleNumberingSystem.modern,
          ),
          'Psalm 116:9-10',
        );

        // Same-chapter verse-shifted Psalm 147:12-13 -> Vulgate 147:1-2
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 147,
            defaultVerseRange: '12-13, 14-15, 19-20',
            citation: 'Psalm 147:12-13, 14-15, 19-20',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 147:1-2, 3-4, 8-9 (12-13, 14-15, 19-20)',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [(chapter: 147, verse: 1)],
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 147:1 (12)',
        );

        // Cross-chapter Psalm 42:2-3; 43:3, 4
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 42,
            defaultVerseRange: '2-3; 43',
            citation: 'Psalm 42:2-3; 43:3, 4',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 41 (42):2-3; 42 (43):3, 4',
        );

        // Unshifted Psalm 8 (identical across systems, no redundant parens)
        expect(
          formatLectionaryPsalmCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            defaultChapter: 8,
            defaultVerseRange: '2ab and 5, 6-7, 8-9',
            citation: 'Psalm 8:2ab and 5, 6-7, 8-9',
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 8:2ab and 5, 6-7, 8-9',
        );
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [(chapter: 8, verse: 2)],
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 8:2',
        );

        // Cross-book shifted verse (John 6:69 Vulgate / 6:68 Modern)
        expect(
          formatPsalmResponseCitation(
            bookNumber: 52,
            bookName: 'John',
            vulgateCoords: const [(chapter: 6, verse: 69)],
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'John 6:69 (68)',
        );

        // Disjoint multi-verse response in Dual mode
        expect(
          formatPsalmResponseCitation(
            bookNumber: 21,
            bookName: 'Psalms',
            vulgateCoords: const [
              (chapter: 94, verse: 2),
              (chapter: 94, verse: 8),
            ],
            numberingSystem: BibleNumberingSystem.dual,
          ),
          'Psalm 94 (95):2, 8',
        );
      },
    );
  });

  group('formatCompactRefrainPreview & LectionaryResponses helpers', () {
    test('keeps short refrains intact and truncates long refrains cleanly', () {
      expect(
        formatCompactRefrainPreview(
          'If today you hear his voice, harden not your hearts:',
        ),
        'If today you hear his voice, harden not your hearts:',
      );
      expect(
        formatCompactRefrainPreview(
          'The Lord is compassionate and merciful, patient and full of mercy to all who call upon him.',
          maxChars: 42,
        ),
        'The Lord is compassionate and merciful…',
      );
    });

    test(
      'returns localized Alleluia and or labels for all PrayerLanguages',
      () {
        for (final lang in PrayerLanguage.values) {
          expect(LectionaryResponses.getAlleluia(lang), isNotEmpty);
          expect(LectionaryResponses.getOrLabel(lang), isNotEmpty);
        }
        expect(
          LectionaryResponses.getAlleluia(PrayerLanguage.english),
          'Alleluia.',
        );
        expect(
          LectionaryResponses.getAlleluia(PrayerLanguage.latin),
          'Allelúia.',
        );
        expect(LectionaryResponses.getOrLabel(PrayerLanguage.latin), 'vel');
        expect(
          LectionaryResponses.getAlleluia(PrayerLanguage.spanish),
          'Aleluya.',
        );
      },
    );
  });
}
