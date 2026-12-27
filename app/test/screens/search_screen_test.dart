import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:twelve_stars/logic/bible_citation_parser.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/search/recent_searches_store.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/logic/user_settings_model.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import '../test_helper.dart';

SearchResponse _buildMockEucharistResponse({
  SearchCorpus? corpusFilter,
  SearchSortMode sortMode = SearchSortMode.relevance,
}) {
  final allItems = <SearchResultItem>[
    const SearchResultItem(
      docId: 101,
      corpus: SearchCorpus.bible,
      groupKey: 'bible:JHN:6:54',
      lang: 'la',
      translation: 'vul',
      era: SearchEra.scripture,
      eraYear: 64,
      bookId: 'JHN',
      chapter: 6,
      verse: 54,
      title: 'John 6:54',
      subtitle: 'VUL · NT',
      body:
          'Qui manducat meam carnem, et bibit meum sanguinem, habet vitam aeternam.',
      snippetSpans: [
        SearchSnippetSpan('Qui manducat meam '),
        SearchSnippetSpan('carnem', isMatch: true),
        SearchSnippetSpan(', et bibit meum sanguinem, habet vitam aeternam.'),
      ],
      score: -8.5,
    ),
    const SearchResultItem(
      docId: 201,
      corpus: SearchCorpus.library,
      groupKey: 'lib:ignatius_epistles:smyrnaeans:sec_7:0',
      lang: 'en',
      translation: 'en',
      era: SearchEra.apostolic,
      eraYear: 110,
      bookId: 'ignatius_epistles',
      volumeKey: 'smyrnaeans',
      sectionId: 'sec_7',
      chapter: 6,
      verse: 0,
      title: 'Epistle to the Smyrnaeans — Chapter 7',
      subtitle: 'St. Ignatius of Antioch',
      body:
          'They abstain from the Eucharist and from prayer, because they confess not the Eucharist to be the flesh of our Saviour Jesus Christ.',
      snippetSpans: [
        SearchSnippetSpan('They abstain from the '),
        SearchSnippetSpan('Eucharist', isMatch: true),
        SearchSnippetSpan(' and from prayer, because they confess not the '),
        SearchSnippetSpan('Eucharist', isMatch: true),
        SearchSnippetSpan(' to be the flesh of our Saviour Jesus Christ.'),
      ],
      matchHint: 'Theme: The Most Holy Eucharist & The Mass',
      score: -7.9,
    ),
    const SearchResultItem(
      docId: 301,
      corpus: SearchCorpus.prayer,
      groupKey: 'prayer:anima_christi',
      lang: 'en',
      translation: 'english',
      era: SearchEra.liturgy,
      eraYear: 300,
      bookId: 'anima_christi',
      title: 'Anima Christi',
      subtitle: 'Eucharistic Prayers · English',
      body:
          'Soul of Christ, sanctify me. Body of Christ, save me. Blood of Christ, inebriate me.',
      snippetSpans: [
        SearchSnippetSpan('Soul of Christ, sanctify me. '),
        SearchSnippetSpan('Body of Christ', isMatch: true),
        SearchSnippetSpan(', save me. Blood of Christ, inebriate me.'),
      ],
      score: -6.2,
    ),
  ];

  var filtered = corpusFilter == null
      ? List<SearchResultItem>.from(allItems)
      : allItems.where((i) => i.corpus == corpusFilter).toList();
  if (sortMode == SearchSortMode.chronological) {
    filtered.sort((a, b) => a.eraYear.compareTo(b.eraYear));
  }

  return SearchResponse(
    query: 'Eucharist',
    entityJumps: const [
      SearchEntityJump(
        entityType: 'theme',
        id: 'sacraments.eucharist',
        title: 'The Most Holy Eucharist & The Mass',
        subtitle: 'Doctrinal Theme',
      ),
      SearchEntityJump(
        entityType: 'book',
        id: 'ignatius_epistles',
        title: 'Epistles of St. Ignatius',
        subtitle: 'St. Ignatius of Antioch · c. 110 AD',
      ),
    ],
    results: filtered,
    synonymChips: const [
      SynonymChipSuggestion(
        canonical: 'eucharist',
        label: 'Eucharist & Mass',
        terms: ['real presence', 'blessed sacrament', 'holy communion'],
      ),
    ],
    countsByCorpus: const {
      SearchCorpus.bible: 1,
      SearchCorpus.library: 1,
      SearchCorpus.prayer: 1,
    },
    countsByEra: const {
      SearchEra.scripture: 1,
      SearchEra.apostolic: 1,
      SearchEra.liturgy: 1,
    },
  );
}

SearchResponse _buildMockBibleOneBoxResponse() {
  const cite = BibleCitation(
    rawMatch: 'John 6:54',
    displayLabel: 'John 6:54',
    bookNumber: 50,
    bookName: 'John',
    abbrev: 'JHN',
    chapter: 6,
    verse: 54,
  );
  const citedItem = SearchResultItem(
    docId: 501,
    corpus: SearchCorpus.library,
    groupKey: 'lib:ambrose_on_the_mysteries::sec_9:0',
    lang: 'en',
    translation: 'en',
    era: SearchEra.nicene,
    eraYear: 390,
    bookId: 'ambrose_on_the_mysteries',
    sectionId: 'sec_9',
    chapter: 8,
    verse: 0,
    title: 'On the Mysteries — Chapter 9',
    subtitle: 'St. Ambrose of Milan',
    body:
        'As the Lord says in John 6:54, he who eats My flesh has eternal life.',
    snippetSpans: [
      SearchSnippetSpan('As the Lord says in '),
      SearchSnippetSpan('John 6:54', isMatch: true),
      SearchSnippetSpan(', he who eats My flesh has eternal life.'),
    ],
    score: -9.0,
  );
  return const SearchResponse(
    query: 'John 6:54',
    bibleOneBox: [
      BibleOneBoxResult(
        citation: cite,
        translationCode: 'cpdv',
        verses: [
          BibleOneBoxVerse(
            verseNumber: 54,
            text:
                'Whoever eats my flesh and drinks my blood has eternal life, and I will raise him up on the last day.',
          ),
        ],
        citedInLibrary: [citedItem],
        totalCitedInLibrary: 14,
      ),
    ],
    results: [citedItem],
    countsByCorpus: {SearchCorpus.library: 1},
    isPureBibleRefQuery: true,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibleDatabase testDb;

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    RecentSearchesStore.resetTableFlag();
    RecentSearchesStore.setTestOverride(['Eucharist', 'John 6:54; Rom 8:28']);
    UserSettingsController.instance.value = UserSettings(
      primaryBibleTranslation: 'cpdv',
      compareBibleTranslation: 'none',
    );
  });

  tearDown(() async {
    RecentSearchesStore.setTestOverride(null);
    await testDb.close();
  });

  group('SearchScreen Widget Tests', () {
    testWidgets(
      'renders zero-query view with recent searches, quick starts, tips, and zero SegmentedButtons',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: SearchScreen(
              autofocus: false,
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => _buildMockEucharistResponse(
                    corpusFilter: corpusFilter,
                    sortMode: sortMode,
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SegmentedButton<SearchCorpus>), findsNothing);
        expect(find.text('Recent Searches'), findsOneWidget);
        expect(find.text('Explore Topics & Passages'), findsOneWidget);
        expect(find.text('Search Tips'), findsOneWidget);
        expect(
          find.byKey(const Key('search_corpus_bible_chip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('search_corpus_library_chip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('search_corpus_prayer_chip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('search_corpus_saint_chip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('search_corpus_notes_chip')),
          findsOneWidget,
        );

        // Clear recent searches
        await tester.tap(find.byKey(const Key('clear_recent_searches_button')));
        await tester.pumpAndSettle();
        expect(find.text('Recent Searches'), findsNothing);
      },
    );

    testWidgets(
      'filters by FilterChips, toggles Timeline sort, and auto-loads matched translation into compareBibleTranslation on tap',
      (tester) async {
        BibleBook? selectedBook;
        int? selectedChapter;
        int? selectedVerse;
        String? selectedTrans;

        await tester.pumpWidget(
          MaterialApp(
            home: SearchScreen(
              initialQuery: 'Eucharist',
              autofocus: false,
              onSelectBibleResult:
                  (
                    book,
                    chapter, {
                    int? verse,
                    int? endVerse,
                    String? matchedTranslation,
                  }) {
                    selectedBook = book;
                    selectedChapter = chapter;
                    selectedVerse = verse;
                    selectedTrans = matchedTranslation;
                  },
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => _buildMockEucharistResponse(
                    corpusFilter: corpusFilter,
                    sortMode: sortMode,
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Synonym chips & entity quick jumps rendered
        expect(
          find.byKey(const Key('synonym_chip_real presence')),
          findsOneWidget,
        );
        expect(find.text('Quick Jump'), findsOneWidget);
        expect(find.text('John 6:54'), findsOneWidget);
        expect(find.text('VUL'), findsOneWidget);

        // Toggle Timeline sort chip
        await tester.tap(find.byKey(const Key('search_timeline_sort_chip')));
        await tester.pumpAndSettle();
        expect(find.text('Apostolic (to 150)'), findsWidgets);

        // Filter to Bible chip only
        await tester.tap(find.byKey(const Key('search_corpus_bible_chip')));
        await tester.pumpAndSettle();
        expect(find.text('John 6:54'), findsOneWidget);
        expect(find.text('Anima Christi'), findsNothing);

        // Tapping Vulgate Bible hit while primary is CPDV loads 'vul' as compareBibleTranslation
        await tester.tap(find.text('John 6:54'));
        await tester.pumpAndSettle();
        expect(selectedBook?.abbrev, 'JHN');
        expect(selectedChapter, 6);
        expect(selectedVerse, 54);
        expect(selectedTrans, 'vul');
        expect(
          UserSettingsController.instance.value.compareBibleTranslation,
          'vul',
        );
      },
    );

    testWidgets(
      'displays Did You Mean typo suggestion and re-runs query on tap',
      (tester) async {
        String? lastQuery;
        await tester.pumpWidget(
          MaterialApp(
            home: SearchScreen(
              initialQuery: 'eucarist',
              autofocus: false,
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async {
                    lastQuery = query;
                    if (query == 'eucarist') {
                      return const SearchResponse(
                        query: 'eucarist',
                        didYouMean: 'eucharist',
                      );
                    }
                    return _buildMockEucharistResponse();
                  },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('search_did_you_mean_banner')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('search_did_you_mean_banner')));
        await tester.pumpAndSettle();

        expect(lastQuery, 'eucharist');
        expect(find.text('John 6:54'), findsOneWidget);
      },
    );

    testWidgets(
      'supports book-scoped mode with clearable scope chip and renders cleanly at 320px with 2.0x text scale',
      (tester) async {
        String? capturedBookFilter;
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
              child: SearchScreen(
                initialQuery: 'Eucharist',
                bookIdFilter: 'ignatius_epistles',
                bookTitleFilter: 'Epistles of St. Ignatius',
                autofocus: false,
                searchRunnerOverride:
                    ({
                      required String query,
                      SearchCorpus? corpusFilter,
                      SearchEra? eraFilter,
                      String? bookIdFilter,
                      SearchSortMode sortMode = SearchSortMode.relevance,
                      String activeBibleTranslation = 'cpdv',
                      String activePrayerLanguage = 'english',
                      String verseSystem = 'vulgate',
                      bool includePersonalNotes = true,
                    }) async {
                      capturedBookFilter = bookIdFilter;
                      return _buildMockEucharistResponse(
                        corpusFilter: SearchCorpus.library,
                      );
                    },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(capturedBookFilter, 'ignatius_epistles');
        expect(find.byKey(const Key('search_book_scope_chip')), findsOneWidget);

        // Clear scope chip to widen search across all books
        await tester.tap(find.byTooltip('Search all books'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(capturedBookFilter, isNull);
        expect(find.byKey(const Key('search_book_scope_chip')), findsNothing);
      },
    );

    testWidgets(
      'renders SummaOneBoxCard and opens exact Question/Article on tap',
      (tester) async {
        String? openedSectionId;
        String? openedVolumeKey;
        int? openedItemIndex;

        await tester.pumpWidget(
          MaterialApp(
            home: SearchScreen(
              initialQuery: 'ST I, q. 2, a. 3',
              bookIdFilter: 'summa_theologiae',
              bookTitleFilter: 'Summa Theologiae',
              autofocus: false,
              onSelectLibraryResult:
                  (
                    book, {
                    String? volumeKey,
                    String? assetPath,
                    String? sectionId,
                    int? sectionIndex,
                    int? itemIndex,
                    int? questionNumber,
                    String? highlightText,
                  }) {
                    openedVolumeKey = volumeKey;
                    openedSectionId = sectionId;
                    openedItemIndex = itemIndex;
                  },
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => const SearchResponse(
                    query: 'ST I, q. 2, a. 3',
                    isPureSummaRefQuery: true,
                    summaOneBox: [
                      SummaOneBoxResult(
                        reference: SummaReference(
                          partCode: 'I',
                          partName: 'Prima Pars',
                          volumeKey: 'prima_pars',
                          assetPath:
                              'assets/catechism/json/summa_theologiae_i.json.gz',
                          questionNumber: 2,
                          articleNumber: 3,
                        ),
                        questionTitle: 'Question 2 — The Existence of God',
                        articleTitle: 'Article 3 — Whether God exists?',
                        previewText:
                            'I answer that, The existence of God can be proved in five ways.',
                        itemIndex: 25,
                      ),
                    ],
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardFinder = find.byKey(const Key('summa_onebox_prima_pars_2_3'));
        expect(cardFinder, findsOneWidget);
        expect(
          find.descendant(
            of: cardFinder,
            matching: find.text('ST I, q. 2, a. 3'),
          ),
          findsOneWidget,
        );
        expect(find.text('Article 3 — Whether God exists?'), findsOneWidget);
        expect(find.text('Open in Summa'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('onebox_open_summa_prima_pars_2_3')),
        );
        await tester.pumpAndSettle();

        expect(openedVolumeKey, equals('prima_pars'));
        expect(openedSectionId, equals('q_2'));
        expect(openedItemIndex, equals(25));
      },
    );

    testWidgets(
      'forwards snippet highlightText through onSelectLibraryResult when tapping a library result',
      (tester) async {
        String? capturedSectionId;
        int? capturedItemIndex;
        String? capturedHighlightText;

        await tester.pumpWidget(
          MaterialApp(
            home: SearchScreen(
              initialQuery: 'presbyters',
              bookIdFilter: 'irenaeus_against_heresies',
              bookTitleFilter: 'Against Heresies',
              autofocus: false,
              onSelectLibraryResult:
                  (
                    book, {
                    String? volumeKey,
                    String? assetPath,
                    String? sectionId,
                    int? sectionIndex,
                    int? itemIndex,
                    int? questionNumber,
                    String? highlightText,
                  }) {
                    capturedSectionId = sectionId;
                    capturedItemIndex = itemIndex;
                    capturedHighlightText = highlightText;
                  },
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => const SearchResponse(
                    query: 'presbyters',
                    results: [
                      SearchResultItem(
                        docId: 401,
                        corpus: SearchCorpus.library,
                        groupKey:
                            'lib:irenaeus_against_heresies:book4:sec_irenaeus_book4_32:0',
                        lang: 'en',
                        translation: 'en',
                        era: SearchEra.apostolic,
                        eraYear: 180,
                        bookId: 'irenaeus_against_heresies_book4',
                        sectionId: 'sec_irenaeus_book4_32',
                        chapter: 31,
                        verse: 0,
                        title: 'Against Heresies: Book IV',
                        subtitle: 'Chapter 32',
                        body:
                            'And then shall every word also seem consistent to him, if he for his part diligently read the Scriptures in company with those who are presbyters in the Church.',
                        snippetSpans: [
                          SearchSnippetSpan(
                            '...diligently read the Scriptures with ',
                          ),
                          SearchSnippetSpan('presbyters', isMatch: true),
                          SearchSnippetSpan(' in the Church...'),
                        ],
                        score: -10.0,
                      ),
                    ],
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Against Heresies: Book IV'));
        await tester.pumpAndSettle();

        expect(capturedSectionId, equals('sec_irenaeus_book4_32'));
        expect(capturedItemIndex, equals(0));
        expect(
          capturedHighlightText,
          equals(
            '...diligently read the Scriptures with presbyters in the Church...',
          ),
        );
      },
    );

    testWidgets(
      'forwards quoted passage summary instead of user comment text for SearchCorpus.notes library results',
      (tester) async {
        String? capturedHighlightText;

        await tester.pumpWidget(
          MaterialApp(
            home: SearchScreen(
              initialQuery: 'reflection',
              bookIdFilter: 'irenaeus_against_heresies',
              bookTitleFilter: 'Against Heresies',
              autofocus: false,
              onSelectLibraryResult:
                  (
                    book, {
                    String? volumeKey,
                    String? assetPath,
                    String? sectionId,
                    int? sectionIndex,
                    int? itemIndex,
                    int? questionNumber,
                    String? highlightText,
                  }) {
                    capturedHighlightText = highlightText;
                  },
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => const SearchResponse(
                    query: 'reflection',
                    results: [
                      SearchResultItem(
                        docId: -100001,
                        corpus: SearchCorpus.notes,
                        groupKey: 'note:1',
                        lang: 'en',
                        translation: 'note',
                        era: SearchEra.modern,
                        eraYear: 2026,
                        bookId: 'irenaeus_against_heresies_book4',
                        sectionId: 'sec_irenaeus_book4_32',
                        chapter: 31,
                        verse: 0,
                        title: 'Against Heresies: Book IV',
                        subtitle: 'Personal Note',
                        body: 'My personal reflection on apostolic succession',
                        summary:
                            'And then shall every word also seem consistent to him.',
                        snippetSpans: [
                          SearchSnippetSpan('My personal '),
                          SearchSnippetSpan('reflection', isMatch: true),
                          SearchSnippetSpan(' on apostolic succession'),
                        ],
                        score: -4.0,
                      ),
                    ],
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Against Heresies: Book IV'));
        await tester.pumpAndSettle();

        expect(
          capturedHighlightText,
          equals('And then shall every word also seem consistent to him.'),
        );
      },
    );

    testWidgets(
      'SummaOneBoxCard renders cleanly without overflow at 320px width and 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: SearchScreen(
              initialQuery: 'ST II-II, q. 189, a. 10',
              autofocus: false,
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => const SearchResponse(
                    query: 'ST II-II, q. 189, a. 10',
                    isPureSummaRefQuery: true,
                    summaOneBox: [
                      SummaOneBoxResult(
                        reference: SummaReference(
                          partCode: 'II–II',
                          partName: 'Secunda Secundae',
                          volumeKey: 'secunda_secundae',
                          assetPath:
                              'assets/catechism/json/summa_theologiae_ii_ii.json.gz',
                          questionNumber: 189,
                          articleNumber: 10,
                        ),
                        questionTitle:
                            'Question 189 — The Entrance into Religious Life',
                        articleTitle:
                            'Article 10 — Whether it is praiseworthy to enter religion without taking counsel of many, and previously deliberating for a long time?',
                        previewText:
                            'I answer that, Long deliberation and the advice of many are required in great matters of doubt.',
                        itemIndex: 90,
                      ),
                    ],
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('summa_onebox_secunda_secundae_189_10')),
          findsOneWidget,
        );
        expect(find.text('Secunda Secundae'), findsOneWidget);
      },
    );
  });

  group('SearchScreen Golden Tests', () {
    final lightTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1E3A8A),
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );
    final darkTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1E3A8A),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    );

    testGoldens('renders zero-query discovery view (Light Theme)', (
      tester,
    ) async {
      await tester.pumpWidgetBuilder(
        const SearchScreen(autofocus: false),
        wrapper: materialAppWrapper(theme: lightTheme),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(
        tester,
        'search_screen_zero_query_light_golden',
      );
    });

    testGoldens(
      'renders unified results with OneBox jumps, chips, and KWIC snippets (Light Theme)',
      (tester) async {
        await tester.pumpWidgetBuilder(
          SearchScreen(
            initialQuery: 'Eucharist',
            autofocus: false,
            searchRunnerOverride:
                ({
                  required String query,
                  SearchCorpus? corpusFilter,
                  SearchEra? eraFilter,
                  String? bookIdFilter,
                  SearchSortMode sortMode = SearchSortMode.relevance,
                  String activeBibleTranslation = 'cpdv',
                  String activePrayerLanguage = 'english',
                  String verseSystem = 'vulgate',
                  bool includePersonalNotes = true,
                }) async => _buildMockEucharistResponse(
                  corpusFilter: corpusFilter,
                  sortMode: sortMode,
                ),
          ),
          wrapper: materialAppWrapper(theme: lightTheme),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();
        await screenMatchesGolden(tester, 'search_screen_results_light_golden');
      },
    );

    testGoldens('renders Bible OneBox and Cited in Library (Light Theme)', (
      tester,
    ) async {
      await tester.pumpWidgetBuilder(
        SearchScreen(
          initialQuery: 'John 6:54',
          autofocus: false,
          searchRunnerOverride:
              ({
                required String query,
                SearchCorpus? corpusFilter,
                SearchEra? eraFilter,
                String? bookIdFilter,
                SearchSortMode sortMode = SearchSortMode.relevance,
                String activeBibleTranslation = 'cpdv',
                String activePrayerLanguage = 'english',
                String verseSystem = 'vulgate',
                bool includePersonalNotes = true,
              }) async => _buildMockBibleOneBoxResponse(),
        ),
        wrapper: materialAppWrapper(theme: lightTheme),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(
        tester,
        'search_screen_bible_onebox_light_golden',
      );
    });

    testGoldens(
      'renders Summa OneBox jump card for ST I, q. 2, a. 3 (Light Theme)',
      (tester) async {
        await tester.pumpWidgetBuilder(
          SearchScreen(
            initialQuery: 'ST I, q. 2, a. 3',
            autofocus: false,
            searchRunnerOverride:
                ({
                  required String query,
                  SearchCorpus? corpusFilter,
                  SearchEra? eraFilter,
                  String? bookIdFilter,
                  SearchSortMode sortMode = SearchSortMode.relevance,
                  String activeBibleTranslation = 'cpdv',
                  String activePrayerLanguage = 'english',
                  String verseSystem = 'vulgate',
                  bool includePersonalNotes = true,
                }) async => const SearchResponse(
                  query: 'ST I, q. 2, a. 3',
                  isPureSummaRefQuery: true,
                  summaOneBox: [
                    SummaOneBoxResult(
                      reference: SummaReference(
                        partCode: 'I',
                        partName: 'Prima Pars',
                        volumeKey: 'prima_pars',
                        assetPath:
                            'assets/catechism/json/summa_theologiae_i.json.gz',
                        questionNumber: 2,
                        articleNumber: 3,
                      ),
                      questionTitle: 'Question 2 — The Existence of God',
                      articleTitle: 'Article 3 — Whether God exists?',
                      previewText:
                          'I answer that, The existence of God can be proved in five ways. The first and more manifest way is the argument from motion. It is certain, and evident to our senses, that in the world some things are in motion.',
                      itemIndex: 25,
                    ),
                  ],
                ),
          ),
          wrapper: materialAppWrapper(theme: lightTheme),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();
        await screenMatchesGolden(
          tester,
          'search_screen_summa_onebox_light_golden',
        );
      },
    );

    testGoldens('renders unified results (Dark Theme)', (tester) async {
      await tester.pumpWidgetBuilder(
        SearchScreen(
          initialQuery: 'Eucharist',
          autofocus: false,
          searchRunnerOverride:
              ({
                required String query,
                SearchCorpus? corpusFilter,
                SearchEra? eraFilter,
                String? bookIdFilter,
                SearchSortMode sortMode = SearchSortMode.relevance,
                String activeBibleTranslation = 'cpdv',
                String activePrayerLanguage = 'english',
                String verseSystem = 'vulgate',
                bool includePersonalNotes = true,
              }) async => _buildMockEucharistResponse(
                corpusFilter: corpusFilter,
                sortMode: sortMode,
              ),
        ),
        wrapper: materialAppWrapper(theme: darkTheme),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(tester, 'search_screen_results_dark_golden');
    });
  });
}
