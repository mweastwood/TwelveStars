import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/saint_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LibraryDatabase & Author Saint Mappings', () {
    test('LibraryHelper.getCatalog returns populated catalog items', () {
      final catalog = LibraryHelper.getCatalog();
      expect(catalog, isNotEmpty);
      expect(catalog.length, greaterThanOrEqualTo(25));
    });

    test('LibraryCatalog and LibraryHelper consistency', () {
      final catalogFromHelper = LibraryHelper.getCatalog();
      final catalogFromCatalog = LibraryCatalog.getCatalog();
      expect(catalogFromHelper.length, equals(catalogFromCatalog.length));
      expect(identical(catalogFromHelper, catalogFromCatalog), isTrue);

      final allPathsHelper = LibraryHelper.getAllCatalogPaths();
      final allPathsCatalog = LibraryCatalog.getAllCatalogPaths();
      expect(allPathsHelper, equals(allPathsCatalog));
      expect(identical(allPathsHelper, allPathsCatalog), isTrue);
      expect(allPathsHelper, isNotEmpty);
    });

    test(
      'LibraryCatalog and LibraryHelper cache catalog and asset paths without re-allocation',
      () {
        expect(
          identical(LibraryCatalog.getCatalog(), LibraryCatalog.getCatalog()),
          isTrue,
        );
        expect(
          identical(
            LibraryCatalog.getAllCatalogPaths(),
            LibraryCatalog.getAllCatalogPaths(),
          ),
          isTrue,
        );
        expect(
          identical(LibraryHelper.getCatalog(), LibraryHelper.getCatalog()),
          isTrue,
        );
        expect(
          identical(
            LibraryHelper.getAllCatalogPaths(),
            LibraryHelper.getAllCatalogPaths(),
          ),
          isTrue,
        );
        expect(
          identical(LibraryHelper.getCatalog(), LibraryCatalog.getCatalog()),
          isTrue,
        );
        expect(
          identical(
            LibraryHelper.getAllCatalogPaths(),
            LibraryCatalog.getAllCatalogPaths(),
          ),
          isTrue,
        );
      },
    );

    test('LibraryCatalog and LibraryHelper volume forwarding', () {
      expect(
        LibraryHelper.baltimoreVolumes,
        equals(LibraryCatalog.baltimoreVolumes),
      );
      expect(
        LibraryHelper.ignatiusVolumes,
        equals(LibraryCatalog.ignatiusVolumes),
      );
      expect(
        LibraryHelper.polycarpVolumes,
        equals(LibraryCatalog.polycarpVolumes),
      );
      expect(LibraryHelper.justinVolumes, equals(LibraryCatalog.justinVolumes));
      expect(
        LibraryHelper.irenaeusVolumes,
        equals(LibraryCatalog.irenaeusVolumes),
      );
      expect(
        LibraryHelper.confessionsVolumes,
        equals(LibraryCatalog.confessionsVolumes),
      );
      expect(
        LibraryHelper.cityOfGodVolumes,
        equals(LibraryCatalog.cityOfGodVolumes),
      );
      expect(LibraryHelper.cyrilVolumes, equals(LibraryCatalog.cyrilVolumes));
      expect(
        LibraryHelper.gregoryVolumes,
        equals(LibraryCatalog.gregoryVolumes),
      );
      expect(
        LibraryHelper.gregoryPastoralRuleVolumes,
        equals(LibraryCatalog.gregoryPastoralRuleVolumes),
      );
      expect(
        LibraryHelper.chrysostomOnThePriesthoodVolumes,
        equals(LibraryCatalog.chrysostomOnThePriesthoodVolumes),
      );
      expect(
        LibraryHelper.damasceneOrthodoxFaithVolumes,
        equals(LibraryCatalog.damasceneOrthodoxFaithVolumes),
      );
      expect(
        LibraryHelper.ambroseVolumes,
        equals(LibraryCatalog.ambroseVolumes),
      );
      expect(
        LibraryHelper.leoGreatVolumes,
        equals(LibraryCatalog.leoGreatVolumes),
      );
      expect(
        LibraryHelper.cyprianVolumes,
        equals(LibraryCatalog.cyprianVolumes),
      );
      expect(
        LibraryHelper.aquinasCompendiumVolumes,
        equals(LibraryCatalog.aquinasCompendiumVolumes),
      );
      expect(
        LibraryHelper.aquinasCatecheticalVolumes,
        equals(LibraryCatalog.aquinasCatecheticalVolumes),
      );
      expect(
        LibraryHelper.anselmCurDeusHomoVolumes,
        equals(LibraryCatalog.anselmCurDeusHomoVolumes),
      );
      expect(
        LibraryHelper.devoutLifeVolumes,
        equals(LibraryCatalog.devoutLifeVolumes),
      );
      expect(
        LibraryHelper.salesLoveOfGodVolumes,
        equals(LibraryCatalog.salesLoveOfGodVolumes),
      );
      expect(
        LibraryHelper.teresaWayOfPerfectionVolumes,
        equals(LibraryCatalog.teresaWayOfPerfectionVolumes),
      );
    });

    test('Library domain models deserialization and helpers', () {
      final tocJson = {'id': 'sec1', 'title': 'Section 1'};
      final toc = TocEntry.fromJson(tocJson);
      expect(toc.id, equals('sec1'));
      expect(toc.title, equals('Section 1'));

      final contentQaJson = {
        'type': 'qa',
        'questionNumber': 1,
        'crossRefQNum': 2,
        'question': 'Who made us?',
        'answer': 'God made us.',
        'explanation': 'Explanation text',
      };
      final qaItem = ContentItem.fromJson(contentQaJson);
      expect(qaItem.type, equals('qa'));
      expect(qaItem.questionNumber, equals(1));
      expect(qaItem.crossRefQNum, equals(2));
      expect(qaItem.question, equals('Who made us?'));
      expect(qaItem.answer, equals('God made us.'));
      expect(qaItem.explanation, equals('Explanation text'));

      final sectionJson = {
        'id': 'sec_1',
        'title': 'Chapter 1',
        'subtitle': 'The Beginning',
        'content': [contentQaJson],
      };
      final section = BookSection.fromJson(sectionJson);
      expect(section.id, equals('sec_1'));
      expect(section.title, equals('Chapter 1'));
      expect(section.subtitle, equals('The Beginning'));
      expect(section.content.length, equals(1));

      final bookDataJson = {
        'bookId': 'my_book',
        'title': 'My Book',
        'subtitle': 'Sub',
        'author': 'Author Name',
        'verseSystem': 'vulgate',
        'toc': [tocJson],
        'sections': [sectionJson],
      };
      final parsed = ParsedBookData.fromJson(bookDataJson);
      expect(parsed.bookId, equals('my_book'));
      expect(parsed.title, equals('My Book'));
      expect(parsed.subtitle, equals('Sub'));
      expect(parsed.author, equals('Author Name'));
      expect(parsed.toc.length, equals(1));
      expect(parsed.sections.length, equals(1));

      final searchHit = BookSearchResult(
        bookTitle: 'My Book',
        sectionId: 'sec_1',
        sectionTitle: 'Chapter 1',
        matchedSnippet: 'Snippet text',
      );
      expect(searchHit.bookTitle, equals('My Book'));
      expect(searchHit.sectionId, equals('sec_1'));

      // Search service test
      final searchResults = LibraryHelper.searchInBook(parsed, 'God made');
      expect(searchResults, isNotEmpty);
      expect(searchResults.first.sectionId, equals('sec_1'));

      // Empty search test
      expect(LibraryHelper.searchInBook(parsed, ''), isEmpty);
      expect(LibraryHelper.searchInBook(parsed, '   '), isEmpty);
    });

    test(
      'all configured authorSaintId values correspond to valid saints in the database',
      () async {
        final catalog = LibraryHelper.getCatalog();
        final allSaints = await SaintDatabase.loadSaints();
        final validSaintIds = allSaints.map((s) => s.id).toSet();

        final booksWithSaintAuthor = catalog
            .where((b) => b.authorSaintId != null)
            .toList();
        expect(booksWithSaintAuthor, isNotEmpty);

        for (final book in booksWithSaintAuthor) {
          expect(
            validSaintIds.contains(book.authorSaintId),
            isTrue,
            reason:
                'Book ${book.id} (${book.title}) has invalid authorSaintId: ${book.authorSaintId}',
          );
        }
      },
    );

    test(
      'verifies specific patristic, scholastic and spiritual author saint mappings',
      () {
        final catalog = LibraryHelper.getCatalog();
        final map = {for (final b in catalog) b.id: b.authorSaintId};

        expect(map['council_of_trent'], equals('pius-v'));
        expect(map['first_clement_lightfoot'], equals('clement-of-rome'));
        expect(map['ignatius_epistles'], equals('ignatius-of-antioch'));
        expect(map['polycarp_writings'], equals('polycarp-of-smyrna'));
        expect(map['justin_martyr_apologies'], equals('justin-martyr'));
        expect(map['justin_dialogue_trypho'], equals('justin-martyr'));
        expect(map['irenaeus_against_heresies'], equals('irenaeus-of-lyons'));
        expect(
          map['athanasius_on_the_incarnation'],
          equals('athanasius-of-alexandria'),
        );
        expect(
          map['athanasius_life_of_anthony'],
          equals('athanasius-of-alexandria'),
        );
        expect(map['augustine_confessions'], equals('augustine-of-hippo'));
        expect(map['augustine_city_of_god'], equals('augustine-of-hippo'));
        expect(
          map['cyril_catechetical_lectures'],
          equals('cyril-of-jerusalem'),
        );
        expect(map['basil_on_the_holy_spirit'], equals('basil-the-great'));
        expect(
          map['gregory_theological_orations'],
          equals('gregory-of-nazianzus'),
        );
        expect(map['chrysostom_on_the_priesthood'], equals('john-chrysostom'));
        expect(map['ambrose_mysteries_and_sacraments'], equals('ambrose'));
        expect(map['vincent_commonitory'], equals('vincent-of-lerins'));
        expect(map['leo_great_tome_and_sermons'], equals('leo-the-great'));
        expect(map['gregory_pastoral_rule'], equals('gregory-the-great'));
        expect(map['cyprian_unity_of_church'], equals('cyprian-of-carthage'));
        expect(map['john_damascene_orthodox_faith'], equals('john-damascene'));
        expect(map['anselm_proslogion'], equals('anselm-of-canterbury'));
        expect(map['anselm_cur_deus_homo'], equals('anselm-of-canterbury'));
        expect(
          map['john_cross_ascent_mount_carmel'],
          equals('john-of-the-cross'),
        );
        expect(map['john_cross_dark_night_soul'], equals('john-of-the-cross'));
        expect(map['aquinas_compendium_of_theology'], equals('thomas-aquinas'));
        expect(
          map['aquinas_catechetical_instructions'],
          equals('thomas-aquinas'),
        );
        expect(
          map['montfort_true_devotion'],
          equals('louis-marie-de-montfort'),
        );
        expect(map['benedict_rule'], equals('benedict-of-nursia'));
        expect(map['francis_de_sales_devout_life'], equals('francis-de-sales'));
        expect(map['francis_de_sales_love_of_god'], equals('francis-de-sales'));
        expect(map['teresa_interior_castle'], equals('teresa-of-avila'));
        expect(map['teresa_way_of_perfection'], equals('teresa-of-avila'));
        expect(map['bonaventure_minds_road_to_god'], equals('bonaventure'));

        // Verify books without specific saint authors remain null
        expect(map['baltimore_catechism'], isNull);
        expect(map['didache_lightfoot'], isNull);
        expect(map['second_clement_lightfoot'], isNull);
        expect(map['diognetus_lightfoot'], isNull);
        expect(map['kempis_imitation_of_christ'], isNull);
      },
    );
  });

  group('Library Search & Background Parsing Tests', () {
    final sampleBook = ParsedBookData(
      bookId: 'test_book',
      title: 'Sample Test Book',
      subtitle: 'A testing guide',
      author: 'Test Author',
      toc: [TocEntry(id: 'sec_1', title: 'Chapter 1')],
      sections: [
        BookSection(
          id: 'sec_1',
          title: 'Chapter 1: The Foundations of Faith',
          subtitle: '',
          content: [
            ContentItem(
              type: 'qa',
              questionNumber: 1,
              question: 'Who made us?',
              answer: 'God made us to know Him, to love Him, and to serve Him.',
            ),
            ContentItem(
              type: 'text',
              text:
                  'Grace is a supernatural gift of God bestowed upon us through the merits of Jesus Christ for our salvation.',
            ),
          ],
        ),
      ],
    );

    test('searchInBook finds QA and text matches with snippets', () {
      final qaResults = LibraryHelper.searchInBook(sampleBook, 'know love');
      expect(qaResults, hasLength(1));
      expect(qaResults.first.bookTitle, equals('Sample Test Book'));
      expect(qaResults.first.sectionId, equals('sec_1'));
      expect(
        qaResults.first.matchedSnippet,
        contains('God made us to know Him'),
      );

      final textResults = LibraryHelper.searchInBook(sampleBook, 'grace gift');
      expect(textResults, hasLength(1));
      expect(
        textResults.first.matchedSnippet,
        contains('Grace is a supernatural gift'),
      );

      final noResults = LibraryHelper.searchInBook(
        sampleBook,
        'nonexistent query',
      );
      expect(noResults, isEmpty);

      final emptyResults = LibraryHelper.searchInBook(sampleBook, '   ');
      expect(emptyResults, isEmpty);
    });

    test('searchInBook caps results at 50', () {
      final manySections = List.generate(
        60,
        (i) => BookSection(
          id: 'sec_$i',
          title: 'Section $i',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text: 'Repeated common content matching the query number $i.',
            ),
          ],
        ),
      );

      final largeBook = ParsedBookData(
        bookId: 'large_book',
        title: 'Large Book',
        subtitle: '',
        author: 'Author',
        toc: [],
        sections: manySections,
      );

      final results = LibraryHelper.searchInBook(largeBook, 'Repeated common');
      expect(results.length, equals(50));
    });

    test('searchCatalog returns empty on whitespace or empty query', () async {
      expect(await LibraryHelper.searchCatalog(''), isEmpty);
      expect(await LibraryHelper.searchCatalog('   '), isEmpty);
    });

    test(
      'searchCatalog populates bookId, volumeKey, and assetPath on multi-volume results',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        final baltimore = LibraryCatalog.findBookById('baltimore_catechism')!;
        final results = await LibraryHelper.searchCatalog(
          'Who made the world',
          limit: 5,
          catalog: [baltimore],
        );
        expect(results, isNotEmpty);
        expect(results.first.bookId, equals('baltimore_catechism'));
        expect(results.first.volumeKey, isNotNull);
        expect(results.first.assetPath, startsWith('assets/catechism/json/'));
        expect(results.first.sectionId, isNotEmpty);
      },
    );

    test('ParsedBookData.fromJson parses all fields and nested structures', () {
      final jsonMap = {
        'bookId': 'council_of_trent',
        'title': 'The Canons and Decrees of the Council of Trent',
        'subtitle': 'Ecumenical Council',
        'author': 'Pope Pius IV',
        'verseSystem': 'vulgate',
        'toc': [
          {'id': 'session_1', 'title': 'Session I'},
        ],
        'sections': [
          {
            'id': 'session_1',
            'title': 'Session I: Opening Decree',
            'subtitle': '',
            'content': [
              {
                'type': 'qa',
                'questionNumber': 1,
                'question': 'What was declared?',
                'answer': 'The opening of the holy ecumenical council.',
              },
            ],
          },
        ],
      };

      final parsed = ParsedBookData.fromJson(jsonMap);
      expect(parsed.bookId, equals('council_of_trent'));
      expect(
        parsed.title,
        equals('The Canons and Decrees of the Council of Trent'),
      );
      expect(parsed.subtitle, equals('Ecumenical Council'));
      expect(parsed.author, equals('Pope Pius IV'));
      expect(parsed.verseSystem, equals('vulgate'));
      expect(parsed.toc.length, equals(1));
      expect(parsed.toc.first.id, equals('session_1'));
      expect(parsed.sections.length, equals(1));
      expect(parsed.sections.first.content.length, equals(1));
      expect(parsed.sections.first.content.first.type, equals('qa'));
      expect(parsed.sections.first.content.first.questionNumber, equals(1));
    });

    test(
      'LibraryCatalog.findBookById, resolveTarget, resolveVolume, resolveAuthorSaintId, and buildFallbackTarget resolve books and volumes accurately',
      () {
        // 1. findBookById O(1) lookup and custom catalog lookup
        final baltimore = LibraryCatalog.findBookById('baltimore_catechism');
        expect(baltimore, isNotNull);
        expect(baltimore!.isSeries, isTrue);
        expect(LibraryCatalog.findBookById('nonexistent_book'), isNull);

        // 2. resolveVolume on a series book
        final vol2 = baltimore.resolveVolume(volumeKey: 'no2');
        expect(vol2, isNotNull);
        expect(vol2!.shortName, equals('No. 2'));

        final volByPath = baltimore.resolveVolume(assetPath: 'baltimore_3');
        expect(volByPath, isNotNull);
        expect(volByPath!.volumeKey, equals('no3'));

        expect(
          baltimore
              .resolveVolume(volumeKey: 'unknown', fallbackToFirst: true)
              ?.volumeKey,
          equals('no1'),
        );
        expect(
          baltimore.resolveVolume(volumeKey: 'unknown', fallbackToFirst: false),
          isNull,
        );

        // 3. resolveTarget by bookId, volumeKey, and assetPath
        final byVolumeKey = LibraryCatalog.resolveTarget(bookId: 'no3');
        expect(byVolumeKey, isNotNull);
        expect(byVolumeKey!.book.id, equals('baltimore_catechism'));
        expect(byVolumeKey.volumeKey, equals('no3'));
        expect(
          byVolumeKey.assetPath,
          equals('assets/catechism/json/baltimore_3.json'),
        );

        final byAssetStem = LibraryCatalog.resolveTarget(
          bookId: 'ignatius_romans_lightfoot',
        );
        expect(byAssetStem, isNotNull);
        expect(byAssetStem!.book.id, equals('ignatius_epistles'));
        expect(byAssetStem.volumeKey, equals('romans'));

        final standalone = LibraryCatalog.resolveTarget(
          bookId: 'benedict_rule',
        );
        expect(standalone, isNotNull);
        expect(standalone!.book.id, equals('benedict_rule'));
        expect(
          standalone.assetPath,
          equals('assets/catechism/json/benedict_rule.json'),
        );

        final fallbackBook = LibraryCatalog.resolveTarget(
          bookId: 'missing_id',
          fallbackToFirstBook: true,
          fallbackToFirstVolume: true,
        );
        expect(fallbackBook, isNotNull);
        expect(
          fallbackBook!.book.id,
          equals(LibraryCatalog.getCatalog().first.id),
        );

        // 4. resolveAuthorSaintId for book, volume keys, asset stems, and disambiguated series volume keys
        expect(
          LibraryCatalog.resolveAuthorSaintId('benedict_rule'),
          equals('benedict-of-nursia'),
        );
        expect(
          LibraryCatalog.resolveAuthorSaintId('ephesians'),
          equals('ignatius-of-antioch'),
        );
        expect(
          LibraryCatalog.resolveAuthorSaintId('augustine_city_of_god_book1'),
          equals('augustine-of-hippo'),
        );
        expect(
          LibraryCatalog.resolveAuthorSaintId(
            'irenaeus_against_heresies_book1',
          ),
          equals('irenaeus-of-lyons'),
        );
        expect(
          LibraryCatalog.resolveAuthorSaintId(
            'book1',
            bookId: 'augustine_confessions',
          ),
          equals('augustine-of-hippo'),
        );
        expect(
          LibraryCatalog.resolveAuthorSaintId(
            'book1',
            bookId: 'irenaeus_against_heresies',
          ),
          equals('irenaeus-of-lyons'),
        );
        // Bare 'book1' is shared across multiple different authors and should not
        // return a last-write-wins saint from an unrelated series
        expect(LibraryCatalog.resolveAuthorSaintId('book1'), isNull);

        // 5. resolveVolume and resolveTarget do not confuse 'book1' with 'book10'
        final cityOfGod = LibraryCatalog.findBookById('augustine_city_of_god')!;
        final reorderedCityOfGod = LibraryBookItem(
          id: cityOfGod.id,
          title: cityOfGod.title,
          subtitle: cityOfGod.subtitle,
          category: cityOfGod.category,
          author: cityOfGod.author,
          authorSaintId: cityOfGod.authorSaintId,
          description: cityOfGod.description,
          volumes: [
            cityOfGod.volumes!.firstWhere((v) => v.volumeKey == 'book10'),
            cityOfGod.volumes!.firstWhere((v) => v.volumeKey == 'book1'),
          ],
        );
        expect(
          reorderedCityOfGod
              .resolveVolume(assetPath: 'augustine_city_of_god_book1')
              ?.volumeKey,
          equals('book1'),
        );
        expect(
          reorderedCityOfGod.resolveVolume(assetPath: 'book1')?.volumeKey,
          equals('book1'),
        );
        final resolvedBook1 = LibraryCatalog.resolveTarget(
          bookId: 'augustine_city_of_god_book1',
          catalog: [reorderedCityOfGod],
        );
        expect(resolvedBook1?.volumeKey, equals('book1'));

        // Disambiguates shared volumeKey ('book1') via specific volume assetPath when bookId is omitted
        final cityOfGodByAssetAndSharedVolKey = LibraryCatalog.resolveTarget(
          volumeKey: 'book1',
          assetPath: 'assets/catechism/json/augustine_city_of_god_book1.json',
        );
        expect(cityOfGodByAssetAndSharedVolKey, isNotNull);
        expect(
          cityOfGodByAssetAndSharedVolKey!.book.id,
          equals('augustine_city_of_god'),
        );
        expect(cityOfGodByAssetAndSharedVolKey.volumeKey, equals('book1'));

        // Single-volume boundary substring fallback via assetPath when bookId is omitted
        final singleVolBySubstringAsset = LibraryCatalog.resolveTarget(
          assetPath: 'imitation_of_christ',
        );
        expect(singleVolBySubstringAsset, isNotNull);
        expect(
          singleVolBySubstringAsset!.book.id,
          equals('kempis_imitation_of_christ'),
        );
        expect(
          singleVolBySubstringAsset.assetPath,
          equals('assets/catechism/json/kempis_imitation_of_christ.json'),
        );

        // 6. buildFallbackTarget category and path inference
        final fallback = LibraryCatalog.buildFallbackTarget(
          bookId: 'custom_augustine_tract',
          bookTitle: 'Tractate on Grace',
          author: 'St. Augustine of Hippo',
          authorSaintId: 'augustine-of-hippo',
        );
        expect(fallback.book.category, equals('Early Church Fathers'));
        expect(
          fallback.assetPath,
          equals('assets/catechism/json/custom_augustine_tract.json'),
        );
      },
    );

    test(
      'loads gzipped Summa Theologiae JSON assets and resolves .json.gz stems',
      () async {
        expect(
          LibraryBookItem.assetStem(
            'assets/catechism/json/summa_theologiae_i.json.gz',
          ),
          equals('summa_theologiae_i'),
        );
        expect(
          LibraryBookItem.matchesAssetExact(
            'assets/catechism/json/summa_theologiae_i.json.gz',
            'summa_theologiae_i',
          ),
          isTrue,
        );

        final target = LibraryCatalog.resolveTarget(
          bookId: 'summa_theologiae',
          volumeKey: 'prima_pars',
        );
        expect(target, isNotNull);
        expect(
          target!.assetPath,
          equals('assets/catechism/json/summa_theologiae_i.json.gz'),
        );

        final book = await LibraryHelper.loadBookData(target.assetPath!);
        expect(book.bookId, equals('summa_theologiae_i'));
        expect(book.author, equals('St. Thomas Aquinas'));
        expect(book.sections.length, equals(119));

        final q2 = book.sections.firstWhere((s) => s.id == 'q_2');
        final art3 = q2.content.firstWhere(
          (item) => item.type == 'heading' && item.articleNumber == 3,
        );
        expect(art3.questionNumber, isNull);
        expect(art3.text, contains('Whether God exists'));

        final gzFallback = LibraryCatalog.buildFallbackTarget(
          bookId: 'summa_custom.json.gz',
          bookTitle: 'Summa Custom',
          author: 'St. Thomas Aquinas',
        );
        expect(
          gzFallback.assetPath,
          equals('assets/catechism/json/summa_custom.json.gz'),
        );
      },
    );

    test(
      'resolves and loads all 7 Milestone 3 PD classics including gzipped Summa Contra Gentiles',
      () async {
        final expectedIds = {
          'therese_story_of_a_soul': 'therese-of-lisieux',
          'catherine_dialogue': 'catherine-of-siena',
          'ignatius_spiritual_exercises': 'ignatius-of-loyola',
          'summa_contra_gentiles': 'thomas-aquinas',
          'scupoli_spiritual_combat': null,
          'chesterton_orthodoxy': null,
          'chesterton_everlasting_man': null,
        };

        for (final entry in expectedIds.entries) {
          final book = LibraryCatalog.findBookById(entry.key);
          expect(book, isNotNull, reason: 'Missing catalog book ${entry.key}');
          expect(book!.authorSaintId, equals(entry.value));
          expect(book.isWeb, isFalse);
          expect(book.allAssetPaths, isNotEmpty);
        }

        // Load gzipped Summa Contra Gentiles Book I
        final scgTarget = LibraryCatalog.resolveTarget(
          bookId: 'summa_contra_gentiles',
          volumeKey: 'book_1',
        );
        expect(scgTarget, isNotNull);
        expect(
          scgTarget!.assetPath,
          equals('assets/catechism/json/summa_contra_gentiles_1.json.gz'),
        );
        final scgBook = await LibraryHelper.loadBookData(scgTarget.assetPath!);
        expect(scgBook.author, equals('St. Thomas Aquinas'));
        expect(scgBook.sections.length, equals(97));
        expect(
          scgBook.sections.first.title,
          contains('Function of the Wise Man'),
        );

        // Load Orthodoxy and Story of a Soul Autobiography
        final orthodoxy = await LibraryHelper.loadBookData(
          'assets/catechism/json/chesterton_orthodoxy.json',
        );
        expect(orthodoxy.sections.length, equals(9));
        expect(orthodoxy.author, equals('G. K. Chesterton'));

        final story = await LibraryHelper.loadBookData(
          'assets/catechism/json/therese_story_of_a_soul_autobiography.json',
        );
        expect(story.sections.length, equals(13));
        expect(story.author, equals('St. Thérèse of Lisieux'));

        // Scupoli uses modern verseSystem (1875 Rivingtons numbering)
        final scupoliCatalog = LibraryCatalog.findBookById(
          'scupoli_spiritual_combat',
        )!;
        expect(scupoliCatalog.verseSystem, equals('modern'));
        final scupoliBook = await LibraryHelper.loadBookData(
          'assets/catechism/json/scupoli_spiritual_combat.json',
        );
        expect(scupoliBook.verseSystem, equals('modern'));

        // Fallback category inference must NOT misclassify Ignatius of Loyola as Apostolic Father
        final ignatiusFallback = LibraryCatalog.buildFallbackTarget(
          bookId: 'ignatius_spiritual_exercises',
          bookTitle: 'The Spiritual Exercises',
          author: 'St. Ignatius of Loyola',
        );
        expect(
          ignatiusFallback.book.category,
          isNot(equals('Apostolic Fathers')),
        );
        final antiochFallback = LibraryCatalog.buildFallbackTarget(
          bookId: 'ignatius_epistles_custom',
          bookTitle: 'Epistles',
          author: 'St. Ignatius of Antioch',
        );
        expect(antiochFallback.book.category, equals('Apostolic Fathers'));
        final thereseFallback = LibraryCatalog.buildFallbackTarget(
          bookId: 'therese_custom',
          bookTitle: 'Custom Work',
          author: 'St. Thérèse of Lisieux',
        );
        expect(thereseFallback.book.category, equals('Doctor of the Church'));
        final chestertonFallback = LibraryCatalog.buildFallbackTarget(
          bookId: 'chesterton_heretics',
          bookTitle: 'Heretics',
          author: 'G. K. Chesterton',
        );
        expect(
          chestertonFallback.book.category,
          equals('Catholic Apologetics'),
        );
      },
    );

    test(
      'loads all 20 gzipped Josephus Antiquities books and resolves official Dead Sea Scrolls web archive volumes',
      () async {
        final josephus = LibraryCatalog.findBookById('josephus_antiquities');
        expect(josephus, isNotNull);
        expect(josephus!.isWeb, isFalse);
        expect(josephus.category, equals('Historical Sources'));
        expect(josephus.volumes, hasLength(20));

        for (final vol in josephus.volumes!) {
          final parsed = await LibraryHelper.loadBookData(vol.assetPath);
          expect(parsed.sections, isNotEmpty, reason: 'Empty ${vol.volumeKey}');
          expect(parsed.author, contains('Flavius Josephus'));
        }

        // Verify Book XVIII Ch. 3 (Testimonium Flavianum) & Book XX Ch. 9 (James)
        final b18 = await LibraryHelper.loadBookData(
          'assets/catechism/json/josephus_antiquities_book18.json.gz',
        );
        final ch3 = b18.sections.firstWhere(
          (s) => s.id == 'sec_josephus_antiquities_b18_3',
        );
        expect(
          ch3.content[2].text,
          contains('Now there was about this time Jesus'),
        );
        // Ensure Gutenberg footnote superscripts were cleanly stripped
        expect(ch3.content[2].text, isNot(contains('cross, 9')));

        final b20 = await LibraryHelper.loadBookData(
          'assets/catechism/json/josephus_antiquities_book20.json.gz',
        );
        final ch9 = b20.sections.firstWhere(
          (s) => s.id == 'sec_josephus_antiquities_b20_9',
        );
        expect(
          ch9.content.first.text,
          contains('brother of Jesus, who was called Christ'),
        );

        // Verify Dead Sea Scrolls official HTTPS web archive entry
        final dss = LibraryCatalog.findBookById('dead_sea_scrolls');
        expect(dss, isNotNull);
        expect(dss!.isWeb, isTrue);
        expect(dss.category, equals('Historical Sources'));
        expect(dss.webUrl, startsWith('https://www.deadseascrolls.org.il/'));
        expect(dss.volumes, hasLength(6));
        for (final vol in dss.volumes!) {
          final webTarget = dss.resolveWebTarget(volumeKey: vol.volumeKey);
          expect(webTarget, isNotNull);
          expect(
            webTarget!.url,
            startsWith('https://www.deadseascrolls.org.il/'),
          );
        }
      },
    );

    test(
      'every catalog book has structured editionInfo aligned with offline/web status and trademark policy',
      () {
        final catalog = LibraryCatalog.getCatalog();
        expect(catalog, hasLength(57));

        for (final book in catalog) {
          final edition = book.editionInfo;
          expect(
            edition,
            isNotNull,
            reason: 'Missing editionInfo on ${book.id}',
          );
          expect(
            edition!.translation.trim(),
            isNotEmpty,
            reason: 'Empty translation credit on ${book.id}',
          );
          expect(
            edition.rightsStatus.trim(),
            isNotEmpty,
            reason: 'Empty rightsStatus on ${book.id}',
          );
          expect(
            edition.isOfficialWeb,
            equals(book.isWeb),
            reason:
                'editionInfo.rightsType must match book.isWeb for ${book.id}',
          );
          expect(
            edition.isPublicDomain,
            equals(!book.isWeb),
            reason:
                'Offline works must be Public Domain and web works must be officialWebEdition (${book.id})',
          );

          // Project Gutenberg trademark rule: stripped texts must not bear the
          // "Project Gutenberg" trademark in user-facing metadata.
          final combined = [
            book.title,
            book.subtitle,
            book.author,
            book.description,
            edition.translation,
            edition.rightsStatus,
            edition.editorialNote ?? '',
          ].join(' ').toLowerCase();
          expect(
            combined,
            isNot(contains('project gutenberg')),
            reason: 'Do not include Project Gutenberg trademark in ${book.id}',
          );
        }

        // Verify corrected translator attributions against bundled texts.
        final trent = LibraryCatalog.findBookById('council_of_trent')!;
        expect(trent.author, contains('McHugh & Callan'));
        expect(trent.editionInfo!.translation, contains('McHugh'));
        expect(trent.editionInfo!.translation, contains('1923'));
        expect(trent.editionInfo!.rightsStatus, equals('Public Domain (US)'));

        final devoutLife = LibraryCatalog.findBookById(
          'francis_de_sales_devout_life',
        )!;
        expect(devoutLife.author, contains('H. L. Sidney Lear'));
        expect(devoutLife.editionInfo!.translation, contains('Sidney Lear'));
        expect(
          devoutLife.editionInfo!.translation,
          isNot(contains('Allan Ross')),
        );

        final kempis = LibraryCatalog.findBookById(
          'kempis_imitation_of_christ',
        )!;
        expect(kempis.editionInfo!.translation, contains('William Benham'));
        expect(kempis.editionInfo!.translation, isNot(contains('Challoner')));

        final lifeOfAnthony = LibraryCatalog.findBookById(
          'athanasius_life_of_anthony',
        )!;
        expect(lifeOfAnthony.author, contains('H. Ellershaw'));
        expect(lifeOfAnthony.editionInfo!.translation, contains('Ellershaw'));

        final scupoli = LibraryCatalog.findBookById(
          'scupoli_spiritual_combat',
        )!;
        expect(
          scupoli.editionInfo!.translation,
          isNot(startsWith('Trans. Rivingtons')),
        );

        // Verify NPNF volume-year consistency.
        expect(
          LibraryCatalog.findBookById(
            'cyril_catechetical_lectures',
          )!.editionInfo!.translation,
          contains('NPNF II/7, 1894'),
        );
        expect(
          LibraryCatalog.findBookById(
            'leo_great_tome_and_sermons',
          )!.editionInfo!.translation,
          contains('NPNF II/12, 1895'),
        );

        // Verify condensed/abridged editions transparently disclose their scope.
        for (final abridgedId in const [
          'summa_contra_gentiles',
          'aquinas_compendium_of_theology',
          'aquinas_catechetical_instructions',
          'john_cross_ascent_mount_carmel',
          'john_cross_dark_night_soul',
          'teresa_interior_castle',
          'teresa_way_of_perfection',
          'montfort_true_devotion',
          'leo_great_tome_and_sermons',
          'bonaventure_minds_road_to_god',
        ]) {
          final note = LibraryCatalog.findBookById(
            abridgedId,
          )!.editionInfo!.editorialNote;
          expect(
            note,
            isNotNull,
            reason:
                'Expected abridgment/condensed editorialNote on $abridgedId',
          );
          expect(
            note!.toLowerCase(),
            anyOf(contains('condensed'), contains('abridged')),
            reason: 'Editorial note on $abridgedId must disclose scope',
          );
        }
      },
    );
  });
}
