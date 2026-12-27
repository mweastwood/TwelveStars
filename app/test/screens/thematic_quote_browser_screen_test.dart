import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/search/search_database.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibleDatabase testDb;

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
  });

  tearDown(() async {
    ThematicHelper.mockPassages = null;
    ThematicHelper.clearCache();
    await testDb.close();
  });

  group('ThematicHelper Taxonomy & Querying Logic', () {
    test('defines all 35 themes and 7 category groups', () {
      expect(ThematicHelper.categoryGroups.length, 7);
      expect(ThematicHelper.allThemes.length, 35);
      expect(
        ThematicHelper.getThemeTitle('sacraments.eucharist'),
        'The Most Holy Eucharist & The Mass',
      );
      expect(
        ThematicHelper.getThemeTitle('sacraments.baptism'),
        'Holy Baptism & Regeneration',
      );
      expect(
        ThematicHelper.getThemeTitle('sacraments.confirmation'),
        'Confirmation & Holy Chrism',
      );
      expect(
        ThematicHelper.getThemeTitle('theology.trinity'),
        'The Holy Trinity & Divine Nature',
      );
      expect(
        ThematicHelper.getThemeTitle('prayer.vocal_mental_meditation'),
        'Vocal & Mental Prayer, Our Father',
      );
      expect(
        ThematicHelper.getThemeTitle('combat.spiritual_warfare'),
        'Spiritual Warfare & Discernment',
      );
      expect(
        ThematicHelper.getThemeTitle('virtues.faith_hope_charity'),
        'Theological Virtues: Faith, Hope & Charity',
      );
      expect(
        ThematicHelper.getThemeTitle('ecclesiology.church_unity_papacy'),
        'Unity of the Church & Papacy',
      );
      expect(
        ThematicHelper.getThemeTitle('devotion.our_lady'),
        'The Blessed Virgin Mary & Consecration',
      );
      expect(
        ThematicHelper.getThemeTitle('unknown.theme.fallback'),
        'unknown.theme.fallback',
      );
      expect(
        ThematicHelper.getStreamTitle(ThematicHelper.allPassagesStreamId),
        'All Passages',
      );
      expect(
        ThematicHelper.getStreamTitle(ThematicHelper.deskPassagesStreamId),
        'On Your Desk',
      );
      expect(
        ThematicHelper.getStreamTitle(
          ThematicHelper.pillarStreamId('sacraments'),
        ),
        'The Seven Sacraments',
      );
      expect(
        ThematicHelper.getStreamTitle(
          ThematicHelper.bookStreamId('didache_lightfoot'),
        ),
        'The Didache',
      );
    });

    test('loadAllPassages and getThemeCounts return valid datasets', () async {
      final passages = await ThematicHelper.loadAllPassages();
      expect(passages, isNotEmpty);

      final counts = await ThematicHelper.getThemeCounts();
      expect(counts, isNotEmpty);
      expect(counts.containsKey('sacraments.eucharist'), isTrue);
      expect(counts['sacraments.eucharist']! > 0, isTrue);
    });

    test('getPassagesForTheme filters matching passages', () async {
      final eucharistPassages = await ThematicHelper.getPassagesForTheme(
        'sacraments.eucharist',
        shuffle: false,
      );
      expect(eucharistPassages, isNotEmpty);
      for (final p in eucharistPassages) {
        final matches =
            p.primaryTheme == 'sacraments.eucharist' ||
            p.secondaryThemes.contains('sacraments.eucharist');
        expect(matches, isTrue);
      }

      final unshuffled = await ThematicHelper.getPassagesForTheme(
        'sacraments.eucharist',
        shuffle: false,
      );
      final unshuffledSecond = await ThematicHelper.getPassagesForTheme(
        'sacraments.eucharist',
        shuffle: false,
      );
      expect(unshuffled.length, unshuffledSecond.length);
      for (var i = 0; i < unshuffled.length; i++) {
        expect(unshuffled[i].bookId, unshuffledSecond[i].bookId);
        expect(unshuffled[i].sectionId, unshuffledSecond[i].sectionId);
      }
    });

    test(
      'getPassagesForStream supports pillar, book, and desk streams',
      () async {
        final pillarPassages = await ThematicHelper.getPassagesForStream(
          ThematicHelper.pillarStreamId('sacraments'),
          shuffle: false,
        );
        expect(pillarPassages, isNotEmpty);

        final bookPassages = await ThematicHelper.getPassagesForStream(
          ThematicHelper.bookStreamId('didache_lightfoot'),
          shuffle: false,
        );
        expect(bookPassages, isNotEmpty);
        expect(
          bookPassages.every((p) => p.bookId == 'didache_lightfoot'),
          isTrue,
        );

        final deskPassages = await ThematicHelper.getPassagesForStream(
          ThematicHelper.deskPassagesStreamId,
          deskBookIds: const ['didache_lightfoot'],
          shuffle: false,
        );
        expect(deskPassages.length, equals(bookPassages.length));
      },
    );
  });

  group('ThematicQuoteBrowserScreen Widget Tests', () {
    testWidgets('renders standalone mode with AppBar and theme selector', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
            embedded: false,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.text('The Most Holy Eucharist & The Mass'), findsOneWidget);
      expect(find.byIcon(Icons.shuffle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.auto_stories_rounded), findsWidgets);
    });

    testWidgets('defaults to All Passages and pins initialPassage at page 0', (
      tester,
    ) async {
      final pinned = ThematicPassage(
        bookId: 'didache_lightfoot',
        bookTitle: 'The Didache',
        author: 'Apostolic Fathers',
        sectionId: 'ch9',
        sectionTitle: 'Chapter 9',
        itemIndex: 0,
        primaryTheme: 'sacraments.eucharist',
        keyExcerpt: 'Pinned daily passage quote.',
        oneSentenceSummary: 'Pinned summary.',
        fullText: 'Pinned daily passage quote.',
      );
      ThematicHelper.mockPassages = [
        ThematicPassage(
          bookId: 'benedict_rule',
          bookTitle: 'The Rule of St. Benedict',
          author: 'St. Benedict',
          sectionId: 'prol',
          sectionTitle: 'Prologue',
          itemIndex: 0,
          primaryTheme: 'prayer.conformity_divine_will',
          keyExcerpt: 'Another passage quote.',
          oneSentenceSummary: 'Another summary.',
          fullText: 'Another passage quote.',
        ),
        pinned,
      ];

      await tester.pumpWidget(
        MaterialApp(home: ThematicQuoteBrowserScreen(initialPassage: pinned)),
      );
      await tester.pumpAndSettle();

      expect(find.text('All Passages'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Pinned daily passage quote.'), findsOneWidget);
    });

    testWidgets('renders embedded mode without outer AppBar/Scaffold', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
              embedded: true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsNothing);
      expect(find.text('The Most Holy Eucharist & The Mass'), findsOneWidget);
      expect(find.byIcon(Icons.shuffle_rounded), findsOneWidget);
    });

    testWidgets('theme switching sheet opens and switches theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('thematic_stream_selector')));
      await tester.pumpAndSettle();

      expect(find.text('Select Theme'), findsOneWidget);
      expect(find.text('All Passages'), findsOneWidget);
      expect(find.text('On Your Desk'), findsOneWidget);
      expect(find.text('The Seven Sacraments'), findsOneWidget);

      final baptismFinder = find.text('Holy Baptism & Regeneration');
      await tester.scrollUntilVisible(
        baptismFinder,
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(baptismFinder);
      await tester.pumpAndSettle();

      expect(find.text('Select Theme'), findsNothing);
      expect(find.text('Holy Baptism & Regeneration'), findsOneWidget);
    });

    testWidgets('vertical scrolling updates page index pill', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('1 / '), findsOneWidget);

      await tester.dragFrom(const Offset(5, 300), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(find.textContaining('2 / '), findsOneWidget);
    });

    testWidgets('bookmark toggling saves and deletes bookmark in database', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
          ),
        ),
      );

      await tester.pumpAndSettle();

      var bookmarks = await testDb.getLibraryBookmarks();
      expect(bookmarks, isEmpty);

      final starBtn = find.byIcon(Icons.star_border_rounded).first;
      await tester.tap(starBtn);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      bookmarks = await testDb.getLibraryBookmarks();
      expect(bookmarks.length, 1);
      expect(find.text('Saved to favorites'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.star_rounded).first);
      await tester.pumpAndSettle();

      bookmarks = await testDb.getLibraryBookmarks();
      expect(bookmarks, isEmpty);
      expect(find.text('Removed from favorites'), findsOneWidget);
    });

    testWidgets(
      'loads pre-existing bookmarks on init and removes them via cached ID delete',
      (tester) async {
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'test_book',
            bookTitle: 'Test Book',
            author: 'Test Author',
            sectionId: 'sec_1',
            sectionTitle: 'Section 1',
            itemIndex: 0,
            primaryTheme: 'sacraments.eucharist',
            secondaryThemes: const [],
            keyExcerpt: 'Eucharist passage excerpt',
            oneSentenceSummary: 'Summary of eucharist',
            fullText: 'Full text',
          ),
        ];

        await testDb.saveLibraryBookmark(
          LibraryBookmarksCompanion.insert(
            documentId: 'test_book',
            sectionIndex: 0,
            nodeId: 'sec_1_0',
            textPreview: 'Eucharist passage excerpt',
            createdAt: DateTime.now(),
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.star_rounded), findsOneWidget);

        await tester.tap(find.byIcon(Icons.star_rounded));
        await tester.pumpAndSettle();

        final bookmarks = await testDb.getLibraryBookmarks(
          documentId: 'test_book',
        );
        expect(bookmarks, isEmpty);
        expect(find.text('Removed from favorites'), findsOneWidget);
      },
    );

    testWidgets(
      'Note rail action saves and deletes passage note in unified comments DB',
      (tester) async {
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'didache_lightfoot',
            bookTitle: 'The Didache',
            author: 'Apostolic Fathers',
            sectionId: 'ch9',
            sectionTitle: 'Chapter 9',
            itemIndex: 0,
            primaryTheme: 'sacraments.eucharist',
            keyExcerpt: 'Even as this broken bread was scattered.',
            oneSentenceSummary: 'Ancient Eucharistic prayer.',
            fullText: 'Even as this broken bread was scattered.',
          ),
        ];

        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('folio_rail_note_button')));
        await tester.pumpAndSettle();

        expect(find.text('Passage Notes'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('passage_note_text_field')),
          'Beautiful image of unity in the Eucharist.',
        );
        await tester.tap(find.byKey(const Key('passage_note_save_button')));
        await tester.pumpAndSettle();

        final comments = await testDb.getLibraryComments();
        expect(comments.length, equals(1));
        expect(comments.first.documentId, equals('didache_lightfoot'));
        expect(
          comments.first.commentText,
          equals('Beautiful image of unity in the Eucharist.'),
        );
        expect(
          find.text('Beautiful image of unity in the Eucharist.'),
          findsOneWidget,
        );

        // Delete the note from inside the sheet
        await tester.tap(find.byTooltip('Delete note'));
        await tester.pumpAndSettle();
        expect(await testDb.getLibraryComments(), isEmpty);
      },
    );

    testWidgets(
      'tapping mini book cover opens Book Detail Sheet and toggles Reading Desk live',
      (tester) async {
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'didache_lightfoot',
            bookTitle: 'The Didache',
            author: 'Apostolic Fathers',
            sectionId: 'ch9',
            sectionTitle: 'Chapter 9',
            itemIndex: 0,
            primaryTheme: 'sacraments.eucharist',
            keyExcerpt: 'Even as this broken bread was scattered.',
            oneSentenceSummary: 'Ancient Eucharistic prayer.',
            fullText: 'Even as this broken bread was scattered.',
          ),
        ];

        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Book'), findsOneWidget);

        await tester.tap(find.byKey(const Key('folio_rail_book_cover')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('library_book_detail_sheet')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('book_sheet_desk_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Remove from Desk'), findsOneWidget);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        expect(find.text('On Desk'), findsOneWidget);
        final desk = await testDb.getLibraryDeskBooks();
        expect(desk.map((d) => d.bookId), contains('didache_lightfoot'));
      },
    );

    testWidgets('tapping Copy action copies formatted quote to clipboard', (
      tester,
    ) async {
      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      ThematicHelper.mockPassages = [
        ThematicPassage(
          bookId: 'didache_lightfoot',
          bookTitle: 'The Didache',
          author: 'Apostolic Fathers (Trans. J. B. Lightfoot)',
          sectionId: 'ch9',
          sectionTitle: 'Chapter 9',
          itemIndex: 0,
          primaryTheme: 'sacraments.eucharist',
          keyExcerpt: 'Even as this broken bread was scattered.',
          oneSentenceSummary: 'Ancient Eucharistic prayer.',
          fullText: 'Even as this broken bread was scattered.',
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('folio_rail_share_button')));
      await tester.pumpAndSettle();

      expect(
        copied,
        equals(
          '"Even as this broken bread was scattered."\n— Apostolic Fathers, The Didache (Chapter 9)',
        ),
      );
      expect(find.text('Passage copied to clipboard'), findsOneWidget);
    });

    testWidgets('tapping secondary theme chip pivots active stream', (
      tester,
    ) async {
      ThematicHelper.mockPassages = [
        ThematicPassage(
          bookId: 'didache_lightfoot',
          bookTitle: 'The Didache',
          author: 'Apostolic Fathers',
          sectionId: 'ch9',
          sectionTitle: 'Chapter 9',
          itemIndex: 0,
          primaryTheme: 'sacraments.eucharist',
          secondaryThemes: const ['ecclesiology.church_unity_papacy'],
          keyExcerpt: 'First passage.',
          oneSentenceSummary: 'Summary.',
          fullText: 'First passage.',
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('#Unity of the Church'));
      await tester.pumpAndSettle();

      expect(find.text('Unity of the Church & Papacy'), findsOneWidget);
    });

    testWidgets('tapping Read in Context navigates to LibraryReaderScreen', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
          ),
        ),
      );

      await tester.pumpAndSettle();

      final readContextBtn = find.text('Read in Context').first;
      await tester.tap(readContextBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
    });

    testWidgets(
      'tapping Read in Context for web catalog item navigates to WebsiteViewerScreen',
      (tester) async {
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'ccc_usccb',
            bookTitle: 'Catechism of the Catholic Church',
            author: 'Libreria Editrice Vaticana / USCCB',
            sectionId: 'section_1',
            sectionTitle: 'The Sacraments',
            itemIndex: 0,
            primaryTheme: 'sacraments.eucharist',
            secondaryThemes: const [],
            keyExcerpt:
                'The Eucharist is the source and summit of Christian life.',
            oneSentenceSummary: 'The Eucharist is the source and summit.',
            fullText:
                'The Eucharist is the source and summit of Christian life.',
          ),
        ];

        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );

        await tester.pumpAndSettle();

        final readContextBtn = find.text('Read in Context').first;
        await tester.tap(readContextBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(WebsiteViewerScreen), findsOneWidget);
        expect(find.text('Catechism of the Catholic Church'), findsWidgets);
      },
    );

    testWidgets('empty state renders cleanly without developer jargon', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'theology.unindexed_sample_theme',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No Passages Available for this Theme'), findsOneWidget);
      expect(find.textContaining('subagents'), findsNothing);
      expect(find.text('Change Theme'), findsOneWidget);

      await tester.tap(find.text('Change Theme'));
      await tester.pumpAndSettle();

      expect(find.text('Select Theme'), findsOneWidget);
    });

    testWidgets('empty On Your Desk stream shows tailored helpful guidance', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: ThematicHelper.deskPassagesStreamId,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No Passages on Your Desk Yet'), findsOneWidget);
    });

    testWidgets('reshuffle button reloads theme quotes', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ThematicQuoteBrowserScreen(
            initialThemeId: 'sacraments.eucharist',
          ),
        ),
      );

      await tester.pumpAndSettle();

      final shuffleBtn = find.byIcon(Icons.shuffle_rounded);
      expect(shuffleBtn, findsOneWidget);
      await tester.tap(shuffleBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('1 / '), findsOneWidget);
    });

    testWidgets(
      'unmounting screen during async bookmark addition does not throw StateError',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final starBtn = find.byIcon(Icons.star_border_rounded).first;
        await tester.tap(starBtn);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'unmounting screen during async bookmark removal does not throw StateError',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final starBtn = find.byIcon(Icons.star_border_rounded).first;
        await tester.tap(starBtn);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        final removeBtn = find.byIcon(Icons.star_rounded).first;
        await tester.tap(removeBtn);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'dismissing Passage Notes sheet immediately after focus and save does not throw disposed controller error',
      (tester) async {
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'didache_lightfoot',
            bookTitle: 'The Didache',
            author: 'Apostolic Fathers',
            sectionId: 'ch9',
            sectionTitle: 'Chapter 9',
            itemIndex: 0,
            primaryTheme: 'sacraments.eucharist',
            keyExcerpt: 'Broken bread scattered.',
            oneSentenceSummary: 'Eucharist unity.',
            fullText: 'Broken bread scattered.',
          ),
        ];

        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('folio_rail_note_button')));
        await tester.pumpAndSettle();

        // Focus TextField, enter text, tap Save, then immediately dismiss sheet
        await tester.enterText(
          find.byKey(const Key('passage_note_text_field')),
          'Quick note before dismiss',
        );
        await tester.tap(find.byKey(const Key('passage_note_save_button')));
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'removing the last book from Reading Desk inside the desk stream refreshes immediately to empty state',
      (tester) async {
        await testDb.addBookToDesk('didache_lightfoot');
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'didache_lightfoot',
            bookTitle: 'The Didache',
            author: 'Apostolic Fathers',
            sectionId: 'ch9',
            sectionTitle: 'Chapter 9',
            itemIndex: 0,
            primaryTheme: 'sacraments.eucharist',
            keyExcerpt: 'Desk book passage.',
            oneSentenceSummary: 'Summary.',
            fullText: 'Desk book passage.',
          ),
        ];

        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: ThematicHelper.deskPassagesStreamId,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Desk book passage.'), findsOneWidget);

        // Open Book Detail Sheet via rail cover and remove from Desk
        await tester.tap(find.byKey(const Key('folio_rail_book_cover')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('book_sheet_desk_toggle')));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        expect(find.text('Desk book passage.'), findsNothing);
        expect(find.text('No Passages on Your Desk Yet'), findsOneWidget);
      },
    );

    testWidgets(
      'rapid consecutive Star taps never insert duplicate bookmarks in DB',
      (tester) async {
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'didache_lightfoot',
            bookTitle: 'The Didache',
            author: 'Apostolic Fathers',
            sectionId: 'ch9',
            sectionTitle: 'Chapter 9',
            itemIndex: 0,
            primaryTheme: 'sacraments.eucharist',
            keyExcerpt: 'Single bookmark only.',
            oneSentenceSummary: 'Summary.',
            fullText: 'Single bookmark only.',
          ),
        ];

        await tester.pumpWidget(
          const MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.eucharist',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final starBtn = find.byKey(const Key('folio_rail_star_button'));
        // Fire two taps back-to-back without settling in between
        await tester.tap(starBtn);
        await tester.tap(starBtn);
        await tester.pumpAndSettle();

        final bookmarks = await testDb.getLibraryBookmarks();
        expect(bookmarks.length, equals(1));
      },
    );

    testWidgets(
      'pinning initialPassage preserves distinct sibling passages from the same paragraph',
      (tester) async {
        final sibling1 = ThematicPassage(
          bookId: 'ambrose_on_the_mysteries',
          bookTitle: 'On the Mysteries',
          author: 'St. Ambrose',
          sectionId: 'sec_9',
          sectionTitle: 'Chapter 9',
          itemIndex: 1,
          primaryTheme: 'sacraments.eucharist',
          keyExcerpt: 'First distinct quote in paragraph.',
          oneSentenceSummary: 'Summary 1.',
          fullText: 'Paragraph text.',
        );
        final sibling2 = ThematicPassage(
          bookId: 'ambrose_on_the_mysteries',
          bookTitle: 'On the Mysteries',
          author: 'St. Ambrose',
          sectionId: 'sec_9',
          sectionTitle: 'Chapter 9',
          itemIndex: 1,
          primaryTheme: 'theology.christ_incarnation',
          keyExcerpt: 'Second distinct quote in same paragraph.',
          oneSentenceSummary: 'Summary 2.',
          fullText: 'Paragraph text.',
        );
        ThematicHelper.mockPassages = [sibling2, sibling1];

        await tester.pumpWidget(
          MaterialApp(
            home: ThematicQuoteBrowserScreen(initialPassage: sibling1),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 / 2'), findsOneWidget);
        expect(find.text('First distinct quote in paragraph.'), findsOneWidget);
      },
    );

    testWidgets(
      'ThematicThemePickerSheet renders cleanly without overflow at 320x640 @ 2.0x textScale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
              child: ThematicQuoteBrowserScreen(
                initialThemeId: 'sacraments.eucharist',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('thematic_stream_selector')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Select Theme'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Read in Context on Irenaeus Book IV Ch 32 highlights and scrolls to Passage 7',
      (tester) async {
        tester.view.physicalSize = const Size(412, 892);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const quote =
            'And then shall every word also seem consistent to him, if he for '
            'his part diligently read the Scriptures in company with those who '
            'are presbyters in the Church, among whom is the apostolic '
            'doctrine, as I have pointed out.';

        final irenaeusPassage = ThematicPassage(
          bookId: 'irenaeus_against_heresies_book4',
          bookTitle: 'Against Heresies: Book IV',
          author: 'St. Irenaeus of Lyons',
          sectionId: 'sec_irenaeus_book4_32',
          sectionTitle: 'Chapter 32',
          itemIndex: 0,
          primaryTheme: 'ecclesiology.church_unity_papacy',
          keyExcerpt: quote,
          oneSentenceSummary:
              'Scripture read with the presbyters of the Church.',
          fullText: quote,
        );
        ThematicHelper.mockPassages = [irenaeusPassage];

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/irenaeus_against_heresies_book4.json',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            home: ThematicQuoteBrowserScreen(initialPassage: irenaeusPassage),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Read in Context'), findsOneWidget);
        await tester.tap(find.text('Read in Context'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        // Verify LibraryReaderScreen opened with the exact highlightText.
        final reader = tester.widget<LibraryReaderScreen>(
          find.byType(LibraryReaderScreen),
        );
        expect(reader.initialSectionId, equals('sec_irenaeus_book4_32'));
        expect(reader.initialItemIndex, equals(0));
        expect(reader.initialHighlightText, equals(quote));

        // Verify Passage 7 is rendered and scrolled into the visible viewport.
        final passage7Finder = find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains(
                'And then shall every word also seem consistent to him',
              ),
        );
        expect(passage7Finder, findsOneWidget);

        final p7Rect = tester.getRect(passage7Finder);
        expect(p7Rect.top, greaterThanOrEqualTo(0));
        expect(p7Rect.top, lessThan(892));

        // Passage 1 should NOT be highlighted (no temporary highlight box);
        // Passage 7 SHOULD be wrapped in a highlighted Container (non-null
        // BoxDecoration color with borderRadius).
        final passage1Finder = find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains(
                'After this fashion also did a presbyter, a disciple of the apostles',
              ),
        );
        expect(passage1Finder, findsOneWidget);

        bool hasHighlightDecoration(Finder rowTextFinder) {
          final ancestors = tester.widgetList<Container>(
            find.ancestor(of: rowTextFinder, matching: find.byType(Container)),
          );
          for (final c in ancestors) {
            final dec = c.decoration;
            if (dec is BoxDecoration &&
                dec.borderRadius == BorderRadius.circular(8) &&
                dec.color != null &&
                dec.color != Colors.transparent) {
              return true;
            }
          }
          return false;
        }

        expect(hasHighlightDecoration(passage7Finder), isTrue);
        expect(hasHighlightDecoration(passage1Finder), isFalse);

        // Drain the 5-second temporary highlight timer cleanly before teardown.
        await tester.pump(const Duration(seconds: 6));
      },
    );

    testWidgets(
      'curated interleaved stream shuffles curated cards on manual reshuffle, highlights curated entry in theme picker, and preserves page on value-equal rebuilds',
      (tester) async {
        List<ThematicPassage> buildCurated() => [
          for (int i = 0; i < 6; i++)
            ThematicPassage(
              bookId: 'bible',
              bookTitle: 'Sacred Scripture',
              author: 'Acts 1:${i + 1}',
              sectionId: 'scripture_$i',
              sectionTitle: 'Scripture Title $i',
              itemIndex: i,
              primaryTheme: 'sacraments.confirmation',
              keyExcerpt: 'Curated Scripture verse $i.',
              oneSentenceSummary: 'Summary $i.',
              fullText: 'Curated Scripture verse $i.',
              bibleLink: BiblePassageLink(
                bookName: 'Acts',
                chapter: 1,
                startVerse: i + 1,
              ),
            ),
        ];

        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'on_the_mysteries',
            bookTitle: 'On the Mysteries',
            author: 'St. Ambrose',
            sectionId: 'ch7',
            sectionTitle: 'The Seal',
            itemIndex: 0,
            primaryTheme: 'sacraments.confirmation',
            keyExcerpt: 'Ambrose patristic seal.',
            oneSentenceSummary: 'Patristic reflection.',
            fullText: 'Ambrose patristic seal.',
          ),
          ThematicPassage(
            bookId: 'summa_theologiae_iii',
            bookTitle: 'Summa Theologiae',
            author: 'St. Thomas Aquinas',
            sectionId: 'q72',
            sectionTitle: 'Confirmation',
            itemIndex: 1,
            primaryTheme: 'sacraments.confirmation',
            keyExcerpt: 'Aquinas confirmation quote.',
            oneSentenceSummary: 'Scholastic reflection.',
            fullText: 'Aquinas confirmation quote.',
          ),
        ];
        ThematicHelper.mockRandom = Random(7);
        addTearDown(() => ThematicHelper.mockRandom = null);

        await tester.pumpWidget(
          MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.confirmation',
              curatedPassages: buildCurated(),
              customStreamTitle: 'Confirmation: Scripture & Fathers',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initial page 0 is curated[0], total count is 6 curated + 2 patristic = 8
        expect(find.text('1 / 8'), findsOneWidget);
        expect(find.text('Acts 1:1'), findsOneWidget);

        // Swipe to page 1 (patristic) and rebuild parent with freshly constructed
        // value-equal curatedPassages list — page index must NOT reset to 0!
        await tester.drag(find.byType(PageView), const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(find.text('2 / 8'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            home: ThematicQuoteBrowserScreen(
              initialThemeId: 'sacraments.confirmation',
              curatedPassages: buildCurated(),
              customStreamTitle: 'Confirmation: Scripture & Fathers',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('2 / 8'), findsOneWidget);

        // Open theme picker: curated stream tile is shown with accurate count (8)
        // and highlighted; switching away & returning restores the curated stream.
        await tester.tap(find.byKey(const Key('thematic_stream_selector')));
        await tester.pumpAndSettle();
        final curatedTile = find.byKey(
          const Key('theme_picker_curated_stream'),
        );
        expect(curatedTile, findsOneWidget);
        expect(tester.widget<ListTile>(curatedTile).selected, isTrue);

        // Switch to All Passages (leaving curated stream)
        await tester.tap(find.byKey(const Key('theme_picker_all_passages')));
        await tester.pumpAndSettle();
        expect(find.text('All Passages'), findsOneWidget);
        expect(find.text('1 / 2'), findsOneWidget);

        // Re-open picker and return cleanly to curated stream!
        await tester.tap(find.byKey(const Key('thematic_stream_selector')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('theme_picker_curated_stream')));
        await tester.pumpAndSettle();
        expect(find.text('Confirmation: Scripture & Fathers'), findsOneWidget);
        expect(find.text('1 / 8'), findsOneWidget);

        // Tapping manual Reshuffle shuffles curatedPassages too so card 0 changes
        // (guaranteed across at most a few shuffles with 6 curated passages).
        final initialFirst = find.text('Acts 1:1').evaluate().isNotEmpty;
        expect(initialFirst, isTrue);
        bool cardZeroChanged = false;
        for (int attempt = 0; attempt < 4; attempt++) {
          await tester.tap(find.byTooltip('Reshuffle Passages'));
          await tester.pumpAndSettle();
          if (find.text('Acts 1:1').evaluate().isEmpty) {
            cardZeroChanged = true;
            break;
          }
        }
        expect(
          cardZeroChanged,
          isTrue,
          reason:
              'Reshuffle must shuffle curatedPassages in interleaved streams',
        );
      },
    );
  });

  group('Direct SQLite SearchDatabase Thematic Queries (Uncached)', () {
    test(
      'exercises total count, O(1) offset daily query, pillar dedup, and multi-volume book queries directly against SQLite',
      () async {
        ThematicHelper.mockPassages = null;
        ThematicHelper.clearCache();

        final total = await SearchDatabase.getTotalThematicPassageCount();
        expect(total, greaterThan(10000));

        // O(1) offset fetch matches ThematicHelper.getDailyFeaturedPassage
        final firstPassage = await SearchDatabase.getThematicPassageAtOffset(0);
        expect(firstPassage, isNotNull);
        expect(firstPassage!.keyExcerpt, isNotEmpty);

        final daily = await ThematicHelper.getDailyFeaturedPassage(
          DateTime(2026, 12, 25),
        );
        expect(daily, isNotNull);

        // Pillar SQL query deduplicates passages belonging to multiple themes
        final sacramentsThemes = ThematicHelper.categoryGroups
            .firstWhere((g) => g.id == 'sacraments')
            .themes
            .keys
            .toList();
        final pillarRows = await SearchDatabase.getThematicPassagesForThemes(
          sacramentsThemes,
        );
        expect(pillarRows, isNotEmpty);
        final themeCounts = await SearchDatabase.getThematicCounts();
        final rawThemeSum = sacramentsThemes.fold<int>(
          0,
          (sum, id) => sum + (themeCounts[id] ?? 0),
        );
        expect(pillarRows.length, lessThan(rawThemeSum));

        // Multi-volume canonical book ID expands to all volume book_ids in SQLite
        final aquinas = LibraryCatalog.findBookById(
          'aquinas_catechetical_instructions',
        )!;
        final aquinasCount = await ThematicHelper.getPassageCountForBook(
          aquinas,
        );
        expect(aquinasCount, greaterThan(50));

        final aquinasPassages = await ThematicHelper.getPassagesForStream(
          ThematicHelper.bookStreamId('aquinas_catechetical_instructions'),
          shuffle: false,
        );
        expect(aquinasPassages.length, equals(aquinasCount));

        // Empty / invalid stream IDs fail safely without spurious matches
        expect(
          ThematicHelper.getStreamTitle('book:'),
          isNot(equals('Baltimore Catechism')),
        );
        expect(
          await ThematicHelper.getPassagesForStream('book:', shuffle: false),
          isEmpty,
        );
        expect(
          ThematicHelper.getStreamTitle('pillar:unknown'),
          isNot(startsWith('pillar:')),
        );
      },
    );
  });
}
