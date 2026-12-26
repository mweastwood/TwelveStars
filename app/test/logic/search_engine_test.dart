import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/search/search_database.dart';
import 'package:twelve_stars/logic/search/search_engine.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/search/search_query_parser.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    SearchEngine.personalNotesFetcherOverride = null;
  });

  tearDownAll(() async {
    await SearchDatabase.reset();
  });

  group('SearchQueryParser', () {
    test('parses single and semicolon-separated multi-passage Bible refs', () {
      final single = SearchQueryParser.parse('john 6:54');
      expect(single.isPureBibleRefQuery, isTrue);
      expect(single.bibleCitations.length, 1);
      expect(single.bibleCitations.first.abbrev, 'JHN');
      expect(single.bibleCitations.first.chapter, 6);
      expect(single.bibleCitations.first.verse, 54);

      final multi = SearchQueryParser.parse(
        'John 3:16; Rom 8:28; 2 Macc 12:43-46',
      );
      expect(multi.isPureBibleRefQuery, isTrue);
      expect(multi.bibleCitations.length, 3);
      expect(multi.bibleCitations[0].abbrev, 'JHN');
      expect(multi.bibleCitations[0].chapter, 3);
      expect(multi.bibleCitations[0].verse, 16);
      expect(multi.bibleCitations[1].abbrev, 'ROM');
      expect(multi.bibleCitations[1].chapter, 8);
      expect(multi.bibleCitations[1].verse, 28);
      expect(multi.bibleCitations[2].abbrev, '2MA');
      expect(multi.bibleCitations[2].chapter, 12);
      expect(multi.bibleCitations[2].verse, 43);
      expect(multi.bibleCitations[2].endVerse, 46);
    });

    test('parses Google operators: phrases, exclusions, OR, NEAR, scopes', () {
      final phrase = SearchQueryParser.parse('"body and blood" -symbolic');
      expect(phrase.ftsMatchQuery, contains('"body and blood"'));
      expect(phrase.ftsMatchQuery, contains('NOT "symbolic"*'));
      expect(phrase.highlightTerms, contains('body and blood'));

      final orQuery = SearchQueryParser.parse('eucharist OR communion');
      expect(orQuery.ftsMatchQuery, contains('OR'));

      final nearQuery = SearchQueryParser.parse('peter NEAR rock');
      expect(nearQuery.ftsMatchQuery, contains('NEAR('));

      final scoped = SearchQueryParser.parse(
        'in:library era:nicene author:augustine grace',
      );
      expect(scoped.scopedCorpus, SearchCorpus.library);
      expect(scoped.scopedEra, SearchEra.nicene);
      expect(scoped.scopedAuthor, 'augustine');
      expect(scoped.positiveTokens, ['grace']);
    });

    test('sanitizes arbitrary punctuation safely without breaking FTS5', () {
      final parsed = SearchQueryParser.parse('What?! (grace: "faith*" / hope)');
      expect(parsed.ftsMatchQuery, isNotEmpty);
      expect(parsed.ftsMatchQuery, isNot(contains('?')));
      expect(parsed.ftsMatchQuery, isNot(contains(':')));
    });

    test('builds highlighted KWIC snippets centered on densest match cluster', () {
      final longText =
          'At the opening of this treatise we consider many introductory matters of '
          'history and chronology that span several sentences before turning to the '
          'sacrament. Truly the Eucharist is the Real Presence of Christ in the '
          'Blessed Sacrament of the altar, nourishing the soul unto eternal life.';
      final spans = SearchQueryParser.buildKwicSnippet(longText, [
        'Eucharist',
        'Real Presence',
      ], maxLength: 140);
      final joined = spans.map((s) => s.text).join();
      expect(joined, contains('Eucharist'));
      expect(joined, contains('Real Presence'));
      expect(
        spans.any((s) => s.isMatch && s.text.toLowerCase() == 'eucharist'),
        isTrue,
      );
      expect(
        spans.any((s) => s.isMatch && s.text.toLowerCase() == 'real presence'),
        isTrue,
      );
    });

    test('computes Damerau-Levenshtein edit distance with transpositions', () {
      expect(SearchQueryParser.damerauLevenshtein('eucharist', 'eucharist'), 0);
      expect(SearchQueryParser.damerauLevenshtein('eucarist', 'eucharist'), 1);
      expect(SearchQueryParser.damerauLevenshtein('agustine', 'augustine'), 1);
      expect(SearchQueryParser.damerauLevenshtein('euhcarist', 'eucharist'), 1);
    });
  });

  group('SearchEngine (against prebuilt assets/search_index.db.gz)', () {
    test(
      'verifies prebuilt DB metadata and thematic passages parity',
      () async {
        final meta = await SearchDatabase.getMeta();
        expect(meta['schema_version'], '1');
        expect(int.parse(meta['total_docs'] ?? '0'), greaterThan(200000));
        expect(meta['thematic_passages_count'], '19056');
      },
    );

    test('resolves multi-passage Bible OneBox + Cited in Library', () async {
      final resp = await SearchEngine.search(
        query: 'John 6:54; Matt 16:18',
        includePersonalNotes: false,
      );
      expect(resp.isPureBibleRefQuery, isTrue);
      expect(resp.bibleOneBox.length, 2);

      final johnBox = resp.bibleOneBox[0];
      expect(johnBox.citation.abbrev, 'JHN');
      expect(johnBox.verses, isNotEmpty);
      expect(johnBox.verses.first.verseNumber, 54);

      final mattBox = resp.bibleOneBox[1];
      expect(mattBox.citation.abbrev, 'MAT');
      expect(mattBox.verses, isNotEmpty);
      expect(mattBox.totalCitedInLibrary, greaterThan(0));
      expect(mattBox.citedInLibrary, isNotEmpty);
    });

    test('surfaces instant Book, Saint, and Theme OneBox jump cards', () async {
      final resp = await SearchEngine.search(
        query: 'Augustine',
        includePersonalNotes: false,
      );
      expect(
        resp.entityJumps.any(
          (j) =>
              j.entityType == 'saint' &&
              j.title.toLowerCase().contains('augustine'),
        ),
        isTrue,
      );
      expect(resp.results, isNotEmpty);
    });

    test(
      'searches all bundled translations and deduplicates by groupKey',
      () async {
        // Latin Vulgate query hits Genesis 1:1 with translation='vul'
        final latinResp = await SearchEngine.search(
          query: '"in principio"',
          corpusFilter: SearchCorpus.bible,
          includePersonalNotes: false,
        );
        expect(
          latinResp.results.any(
            (r) =>
                r.groupKey == 'bible:GEN:1:1' &&
                r.translation.toLowerCase() == 'vul',
          ),
          isTrue,
        );

        // Deduplication ensures no duplicate groupKey appears in results
        final groupKeys = latinResp.results.map((r) => r.groupKey).toList();
        expect(groupKeys.toSet().length, groupKeys.length);

        // English query prefers active primary Bible translation (CPDV)
        final enResp = await SearchEngine.search(
          query: 'eucharist',
          activeBibleTranslation: 'cpdv',
          includePersonalNotes: false,
        );
        expect(enResp.results, isNotEmpty);
        expect(enResp.countsByCorpus[SearchCorpus.library], greaterThan(0));
        expect(enResp.synonymChips, isNotEmpty);
      },
    );

    test(
      'supports Chronological Timeline sort across Scripture and Fathers',
      () async {
        final timeline = await SearchEngine.search(
          query: 'baptism',
          sortMode: SearchSortMode.chronological,
          includePersonalNotes: false,
          limit: 40,
        );
        expect(timeline.results.length, greaterThan(10));
        for (var i = 1; i < timeline.results.length; i++) {
          expect(
            timeline.results[i].eraYear,
            greaterThanOrEqualTo(timeline.results[i - 1].eraYear),
          );
        }
      },
    );

    test(
      'provides offline Did You Mean typo recovery on misspelled terms',
      () async {
        final typoResp = await SearchEngine.search(
          query: 'eucarist',
          includePersonalNotes: false,
        );
        expect(typoResp.didYouMean, equals('eucharist'));
      },
    );

    test('supports book-scoped search for LibraryReaderScreen', () async {
      final scoped = await SearchEngine.search(
        query: 'baptism',
        bookIdFilter: 'baltimore_catechism',
        includePersonalNotes: false,
      );
      expect(scoped.results, isNotEmpty);
      expect(
        scoped.results.every((r) => r.bookId == 'baltimore_catechism'),
        isTrue,
      );
      expect(scoped.bibleOneBox, isEmpty);
      expect(scoped.entityJumps, isEmpty);
    });

    test('merges personal Notes & Favorites when enabled', () async {
      SearchEngine.personalNotesFetcherOverride = (parsed) async => [
        const SearchResultItem(
          docId: -100001,
          corpus: SearchCorpus.notes,
          groupKey: 'note:1',
          lang: 'en',
          translation: 'note',
          era: SearchEra.modern,
          eraYear: 2026,
          bookId: 'JHN',
          sectionId: '6:54',
          title: 'John 6:54',
          subtitle: 'Personal Note',
          body: 'Personal reflection on the Eucharist.',
          score: -4.0,
        ),
      ];

      final resp = await SearchEngine.search(
        query: 'eucharist',
        corpusFilter: SearchCorpus.notes,
        includePersonalNotes: true,
      );
      expect(resp.countsByCorpus[SearchCorpus.notes], 1);
      expect(resp.results.length, 1);
      expect(resp.results.first.corpus, SearchCorpus.notes);
      expect(resp.results.first.body, contains('Personal reflection'));
    });

    test(
      'parses Summa Theologiae citations across all 5 Parts and validates bounds',
      () {
        final fiveWays = SearchQueryParser.parseSummaReference(
          'ST I, q. 2, a. 3',
        );
        expect(fiveWays, isNotNull);
        expect(fiveWays!.volumeKey, equals('prima_pars'));
        expect(fiveWays.sectionId, equals('q_2'));
        expect(fiveWays.articleNumber, equals(3));
        expect(fiveWays.displayLabel, equals('ST I, q. 2, a. 3'));

        final naturalLaw = SearchQueryParser.parseSummaReference(
          'Summa I-II, q. 94, a. 2',
        );
        expect(naturalLaw, isNotNull);
        expect(naturalLaw!.volumeKey, equals('prima_secundae'));
        expect(naturalLaw.sectionId, equals('q_94'));
        expect(naturalLaw.articleNumber, equals(2));

        final charity = SearchQueryParser.parseSummaReference(
          'ST IIa-IIae 23.1',
        );
        expect(charity, isNotNull);
        expect(charity!.volumeKey, equals('secunda_secundae'));
        expect(charity.questionNumber, equals(23));
        expect(charity.articleNumber, equals(1));

        final eucharist = SearchQueryParser.parseSummaReference(
          'ST III q75 a1',
        );
        expect(eucharist, isNotNull);
        expect(eucharist!.volumeKey, equals('tertia_pars'));
        expect(eucharist.questionNumber, equals(75));
        expect(eucharist.articleNumber, equals(1));

        final suppl = SearchQueryParser.parseSummaReference(
          'ST Suppl., q. 71, a. 2',
        );
        expect(suppl, isNotNull);
        expect(suppl!.volumeKey, equals('supplementum'));
        expect(suppl.questionNumber, equals(71));
        expect(suppl.articleNumber, equals(2));

        final qOnly = SearchQueryParser.parseSummaReference(
          'Summa Theologiae I, q. 2',
        );
        expect(qOnly, isNotNull);
        expect(qOnly!.articleNumber, isNull);
        expect(qOnly.displayLabel, equals('ST I, q. 2'));

        // Mixed Latin forms and trailing periods
        for (final query in [
          'ST Ia-II, q. 94, a. 2',
          'ST I-IIae, q. 94, a. 2.',
        ]) {
          final parsed = SearchQueryParser.parseSummaReference(query);
          expect(parsed, isNotNull, reason: 'Expected match for "$query"');
          expect(parsed!.volumeKey, equals('prima_secundae'));
          expect(parsed.questionNumber, equals(94));
          expect(parsed.articleNumber, equals(2));
        }
        for (final query in [
          'ST IIa-II, q. 23, a. 1',
          'ST II-IIae, q. 23, a. 1.',
        ]) {
          final parsed = SearchQueryParser.parseSummaReference(query);
          expect(parsed, isNotNull, reason: 'Expected match for "$query"');
          expect(parsed!.volumeKey, equals('secunda_secundae'));
          expect(parsed.questionNumber, equals(23));
          expect(parsed.articleNumber, equals(1));
        }
        final trailingDot = SearchQueryParser.parseSummaReference(
          'ST I, q. 2, a. 3.',
        );
        expect(trailingDot, isNotNull);
        expect(trailingDot!.articleNumber, equals(3));

        // Out-of-bounds question & non-Summa / ambiguous numeric queries return null
        expect(
          SearchQueryParser.parseSummaReference('ST I, q. 999, a. 1'),
          isNull,
        );
        expect(SearchQueryParser.parseSummaReference('John 3:16'), isNull);
        expect(SearchQueryParser.parseSummaReference('Summa 12'), isNull);
        expect(SearchQueryParser.parseSummaReference('ST 105'), isNull);
        expect(SearchQueryParser.parseSummaReference('St. 3:16'), isNull);
        expect(SearchQueryParser.parseSummaReference('ST 3:16'), isNull);
      },
    );

    test(
      'resolves ST I, q. 2, a. 3 and book-scoped FTS5 queries on real prebuilt index',
      () async {
        final fiveWaysResp = await SearchEngine.search(
          query: 'ST I, q. 2, a. 3',
          includePersonalNotes: false,
        );
        expect(fiveWaysResp.isPureSummaRefQuery, isTrue);
        expect(fiveWaysResp.summaOneBox, hasLength(1));
        final box = fiveWaysResp.summaOneBox.first;
        expect(box.reference.volumeKey, equals('prima_pars'));
        expect(box.reference.sectionId, equals('q_2'));
        expect(box.articleTitle, contains('Whether God exists'));
        expect(box.previewText.toLowerCase(), contains('five ways'));
        // Multi-paragraph Respondeo preview includes the first way, not just the 1-sentence intro
        expect(
          box.previewText.toLowerCase(),
          contains('first and more manifest way'),
        );
        expect(box.itemIndex, greaterThan(0));

        // Restored II-II article (missing <div4> in source XML) resolves cleanly
        final restoredResp = await SearchEngine.search(
          query: 'ST II-II, q. 64, a. 8',
          includePersonalNotes: false,
        );
        expect(restoredResp.summaOneBox, hasLength(1));
        expect(
          restoredResp.summaOneBox.first.articleTitle?.toLowerCase(),
          contains('by chance'),
        );

        // Question-only jump
        final qOnlyResp = await SearchEngine.search(
          query: 'ST I, q. 2',
          includePersonalNotes: false,
        );
        expect(qOnlyResp.summaOneBox, hasLength(1));
        expect(qOnlyResp.summaOneBox.first.itemIndex, equals(0));

        // Invalid article number does not emit a broken OneBox card
        final missingArt = await SearchEngine.search(
          query: 'ST I, q. 2, a. 29',
          includePersonalNotes: false,
        );
        expect(missingArt.summaOneBox, isEmpty);

        // Book-scoped full-text search inside Summa Theologiae
        final ftsSumma = await SearchEngine.search(
          query: '"five ways"',
          bookIdFilter: 'summa_theologiae',
          includePersonalNotes: false,
        );
        expect(ftsSumma.results, isNotEmpty);
        expect(
          ftsSumma.results.any(
            (r) => r.bookId == 'summa_theologiae' && r.sectionId == 'q_2',
          ),
          isTrue,
        );
      },
    );

    test(
      'indexes Milestone 3 PD classics for FTS5 search and Book OneBox jumps',
      () async {
        final elfland = await SearchEngine.search(
          query: '"Ethics of Elfland"',
          includePersonalNotes: false,
        );
        expect(
          elfland.results.any((r) => r.bookId == 'chesterton_orthodoxy'),
          isTrue,
        );

        final scg = await SearchEngine.search(
          query: '"Function of the Wise Man"',
          bookIdFilter: 'summa_contra_gentiles',
          includePersonalNotes: false,
        );
        expect(scg.results, isNotEmpty);
        expect(scg.results.first.bookId, equals('summa_contra_gentiles'));

        final storyBox = await SearchEngine.search(
          query: 'Story of a Soul',
          includePersonalNotes: false,
        );
        expect(
          storyBox.entityJumps.any(
            (j) => j.entityType == 'book' && j.id == 'therese_story_of_a_soul',
          ),
          isTrue,
        );
      },
    );
  });
}
