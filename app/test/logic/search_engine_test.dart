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
  });
}
