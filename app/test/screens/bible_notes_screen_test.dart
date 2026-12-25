import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import '../test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BibleDatabase testDb;

  setUp(() async {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    PrayerDatabase.mockSettings = UserSettings();
    UserSettingsController.instance.resetForTesting();
    await testDb.ensurePopulated();
  });

  tearDown(() async {
    UserSettingsController.instance.resetForTesting();
    PrayerDatabase.mockSettings = null;
    await testDb.close();
  });

  final List<FavoritePassage> mockFavorites = [
    const FavoritePassage(
      id: 1,
      bookNumber: 1, // Genesis
      bookName: 'Genesis',
      chapter: 1,
      startVerse: 1,
      endVerse: 3,
      textPreview:
          'In the beginning God created heaven, and earth. And God said: Be light made. And light was made.',
    ),
    const FavoritePassage(
      id: 2,
      bookNumber: 49, // Matthew
      bookName: 'Matthew',
      chapter: 5,
      startVerse: 3,
      endVerse: 5,
      textPreview:
          'Blessed are the poor in spirit, for theirs is the kingdom of heaven.',
    ),
    const FavoritePassage(
      id: 3,
      bookNumber: 73, // Revelation
      bookName: 'Revelation',
      chapter: 21,
      startVerse: 4,
      endVerse: 4,
      textPreview:
          'And God shall wipe away all tears from their eyes: and there shall be no more death.',
    ),
  ];

  final List<UserComment> mockComments = [
    UserComment(
      id: 101,
      documentId: 'psa', // Psalms (bookNumber 21)
      sectionIndex: 23,
      nodeId: 'psa_23_1',
      commentText: 'The Lord is my shepherd: powerful psalm of divine trust.',
      textPreview: 'The Lord is my shepherd; I shall not want.',
      createdAt: DateTime(2026, 1, 10),
    ),
    UserComment(
      id: 102,
      documentId: 'mat', // Matthew (bookNumber 49)
      sectionIndex: 5,
      nodeId: 'mat_5_3',
      commentText:
          'St. Augustine reflects that poverty in spirit is humility and reverence.',
      textPreview:
          'Blessed are the poor in spirit, for theirs is the kingdom of heaven.',
      createdAt: DateTime(2026, 1, 11),
    ),
    UserComment(
      id: 103,
      documentId: 'rom', // Romans (bookNumber 54)
      sectionIndex: 8,
      nodeId: 'rom_8_28',
      commentText: 'All things work together for good to them that love God.',
      textPreview:
          'And we know that to them that love God, all things work together unto good.',
      createdAt: DateTime(2026, 1, 12),
    ),
  ];

  group('BibleNotesScreen Unit & Widget Tests', () {
    testWidgets(
      'renders all favorites and comments in canonical biblical order',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: mockFavorites,
              initialComments: mockComments,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Notes & Favorites'), findsOneWidget);
        expect(find.text('Favorites (3)'), findsOneWidget);
        expect(find.text('Notes (3)'), findsOneWidget);

        // Verify citations are rendered in biblical order:
        // Genesis 1 (OT, #1) -> Psalms 23 (OT, #21) -> Matthew 5 (NT, #49) -> Romans 8 (NT, #54) -> Revelation 21 (NT, #73)
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Psalms 23:1'), findsOneWidget);
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Romans 8:28'), findsOneWidget);
        expect(find.text('Revelation 21:4'), findsOneWidget);
      },
    );

    testWidgets('filter chips filter favorites and comments', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BibleNotesScreen(
            initialFavorites: mockFavorites,
            initialComments: mockComments,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially both favorites and notes are shown (3 favs + 3 notes).
      // Neither chip is selected.
      expect(find.text('Genesis 1:1-3'), findsOneWidget); // Fav
      expect(find.text('Psalms 23:1'), findsOneWidget); // Note
      expect(find.text('Favorites (3)'), findsOneWidget);
      expect(find.text('Notes (3)'), findsOneWidget);

      // Tap Favorites chip -> only favorites shown; Favorites chip is selected.
      await tester.tap(find.byKey(const Key('filter_favorites_chip')));
      await tester.pumpAndSettle();

      expect(find.text('Genesis 1:1-3'), findsOneWidget);
      expect(find.text('Revelation 21:4'), findsOneWidget);
      expect(find.text('Psalms 23:1'), findsNothing);
      expect(find.text('Romans 8:28'), findsNothing);

      // Tap Notes chip -> switches to only notes shown; Notes chip is selected.
      await tester.tap(find.byKey(const Key('filter_notes_chip')));
      await tester.pumpAndSettle();

      expect(find.text('Psalms 23:1'), findsOneWidget);
      expect(find.text('Romans 8:28'), findsOneWidget);
      expect(find.text('Genesis 1:1-3'), findsNothing);
      expect(find.text('Revelation 21:4'), findsNothing);

      // Tap Notes chip again -> reverts to showing both; neither chip selected.
      await tester.tap(find.byKey(const Key('filter_notes_chip')));
      await tester.pumpAndSettle();

      expect(find.text('Genesis 1:1-3'), findsOneWidget);
      expect(find.text('Psalms 23:1'), findsOneWidget);
      expect(find.text('Revelation 21:4'), findsOneWidget);
      expect(find.text('Romans 8:28'), findsOneWidget);

      // Tap Favorites chip -> only favorites; then tap Favorites again -> both shown.
      await tester.tap(find.byKey(const Key('filter_favorites_chip')));
      await tester.pumpAndSettle();

      expect(find.text('Genesis 1:1-3'), findsOneWidget);
      expect(find.text('Psalms 23:1'), findsNothing);

      await tester.tap(find.byKey(const Key('filter_favorites_chip')));
      await tester.pumpAndSettle();

      expect(find.text('Genesis 1:1-3'), findsOneWidget);
      expect(find.text('Psalms 23:1'), findsOneWidget);
    });

    testWidgets(
      'search bar filters by book, citation, note text, and verse preview',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: mockFavorites,
              initialComments: mockComments,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Search for "Augustine"
        await tester.enterText(
          find.byKey(const Key('bible_notes_search_field')),
          'Augustine',
        );
        await tester.pumpAndSettle();

        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Genesis 1:1-3'), findsNothing);
        expect(find.text('Psalms 23:1'), findsNothing);

        // Search for "shepherd" (verse preview match)
        await tester.enterText(
          find.byKey(const Key('bible_notes_search_field')),
          'shepherd',
        );
        await tester.pumpAndSettle();

        expect(find.text('Psalms 23:1'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsNothing);

        // Clear search
        await tester.enterText(
          find.byKey(const Key('bible_notes_search_field')),
          '',
        );
        await tester.pumpAndSettle();
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
      },
    );

    testWidgets('triggers onSelectFavorite and onSelectComment callbacks', (
      tester,
    ) async {
      FavoritePassage? selectedFav;
      UserComment? selectedComment;

      await tester.pumpWidget(
        MaterialApp(
          home: BibleNotesScreen(
            initialFavorites: mockFavorites,
            initialComments: mockComments,
            onSelectFavorite: (fav) => selectedFav = fav,
            onSelectComment: (comment) => selectedComment = comment,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Genesis favorite card
      await tester.tap(
        find.byKey(const Key('bible_annotation_favorite_1_1_1')),
      );
      await tester.pumpAndSettle();
      expect(selectedFav?.id, equals(1));

      // Tap Psalms comment card
      await tester.tap(
        find.byKey(const Key('bible_annotation_comment_21_23_1')),
      );
      await tester.pumpAndSettle();
      expect(selectedComment?.id, equals(101));
    });

    testWidgets(
      'tapping delete favorite shows confirmation dialog; cancel retains item, confirm deletes item',
      (tester) async {
        // Save initial favorite to testDb
        await testDb.saveFavorite(
          FavoritePassagesCompanion.insert(
            bookNumber: 1,
            bookName: 'Genesis',
            chapter: 1,
            startVerse: 1,
            endVerse: 3,
            textPreview: 'In the beginning God created heaven, and earth.',
          ),
        );
        final initialFavs = await testDb.getFavorites();
        expect(initialFavs.length, equals(1));

        bool changedCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              onFavoritesOrCommentsChanged: () {
                changedCalled = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Genesis 1:1-3'), findsOneWidget);

        // Tap delete button on favorite card
        await tester.tap(find.byTooltip('Delete'));
        await tester.pumpAndSettle();

        // Confirmation dialog is shown
        expect(find.text('Remove Favorite'), findsOneWidget);
        expect(
          find.text(
            'Are you sure you want to remove "Genesis 1:1-3" from your favorites?',
          ),
          findsOneWidget,
        );

        // Tap Cancel
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(changedCalled, isFalse);
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect((await testDb.getFavorites()).length, equals(1));

        // Tap delete again and confirm
        await tester.tap(find.byTooltip('Delete'));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(changedCalled, isTrue);
        expect(find.text('Genesis 1:1-3'), findsNothing);
        expect((await testDb.getFavorites()), isEmpty);
        expect(
          find.text('Removed Genesis 1:1-3 from Favorites'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tapping delete comment shows confirmation dialog; cancel retains item, confirm deletes item',
      (tester) async {
        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'GEN',
            sectionIndex: 1,
            nodeId: '1_1_1',
            commentText: 'Creation note.',
            textPreview: const Value('In the beginning God created heaven...'),
            createdAt: DateTime.now(),
          ),
        );
        final initialComments = await testDb.getComments();
        expect(initialComments.length, equals(1));

        bool changedCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              onFavoritesOrCommentsChanged: () {
                changedCalled = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Genesis 1:1'), findsOneWidget);
        expect(find.text('Creation note.'), findsOneWidget);

        // Tap delete button on comment card
        await tester.tap(find.byTooltip('Delete'));
        await tester.pumpAndSettle();

        // Confirmation dialog is shown
        expect(find.text('Delete Comment'), findsOneWidget);
        expect(
          find.text(
            'Are you sure you want to delete your note on Genesis 1:1?',
          ),
          findsOneWidget,
        );

        // Tap Cancel
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(changedCalled, isFalse);
        expect(find.text('Genesis 1:1'), findsOneWidget);
        expect((await testDb.getComments()).length, equals(1));

        // Tap delete again and confirm
        await tester.tap(find.byTooltip('Delete'));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();

        expect(changedCalled, isTrue);
        expect(find.text('Genesis 1:1'), findsNothing);
        expect((await testDb.getComments()), isEmpty);
        expect(find.text('Deleted note on Genesis 1:1'), findsOneWidget);
      },
    );

    testWidgets('BibleTab opens unified Notes & Favorites screen without FAB', (
      tester,
    ) async {
      final bibleKey = GlobalKey<BibleTabState>();
      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(body: BibleTab(key: bibleKey)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bible_notes_fab')), findsNothing);

      bibleKey.currentState!.openNotesScreen();
      await tester.pumpAndSettle();

      expect(find.byType(BibleNotesScreen), findsOneWidget);
      expect(find.text('Notes & Favorites'), findsOneWidget);
      expect(find.byType(SegmentedButton<NotesCorpus>), findsNothing);
      expect(find.byKey(const Key('filter_bible_chip')), findsOneWidget);
      expect(find.byKey(const Key('filter_library_chip')), findsOneWidget);
      expect(
        find.byKey(const Key('bible_notes_scope_segmented_button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);
      expect(find.byKey(const Key('breadcrumb_book')), findsOneWidget);
      expect(find.byKey(const Key('breadcrumb_chapter')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('breadcrumb_bible')),
          matching: find.text('Bible'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('breadcrumb_book')),
          matching: find.text('Genesis'),
        ),
        findsOneWidget,
      );
      expect(find.text('Chapter 1'), findsOneWidget);
    });

    testWidgets(
      'scopes annotations to current chapter and book, and walks back out via breadcrumbs',
      (tester) async {
        final matthew = catholicBooks.firstWhere((b) => b.bookNumber == 49);
        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: mockFavorites,
              initialComments: mockComments,
              currentBook: matthew,
              currentChapter: 5,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Should default to Chapter scope: Bible > Matthew > Chapter 5
        expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_book')), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_chapter')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('breadcrumb_bible')),
            matching: find.text('Bible'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('breadcrumb_book')),
            matching: find.text('Matthew'),
          ),
          findsOneWidget,
        );
        expect(find.text('Chapter 5'), findsOneWidget);

        // Only Matthew 5 annotations should be visible
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Genesis 1:1-3'), findsNothing);
        expect(find.text('Psalms 23:1'), findsNothing);

        // Favorites and Notes counts should reflect active chapter scope
        expect(find.text('Favorites (1)'), findsOneWidget);
        expect(find.text('Notes (1)'), findsOneWidget);

        // Walk back out to Book scope by tapping "Matthew"
        await tester.tap(find.byKey(const Key('breadcrumb_book')));
        await tester.pumpAndSettle();

        // Path is now Bible > Matthew > Favorites / Notes
        expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_book')), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_chapter')), findsNothing);
        expect(find.text('Chapter 5'), findsNothing);

        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Genesis 1:1-3'), findsNothing);

        // Walk back out to All Bible by tapping "Bible"
        await tester.tap(find.byKey(const Key('breadcrumb_bible')));
        await tester.pumpAndSettle();

        // Path is now Bible > Favorites / Notes
        expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_book')), findsNothing);
        expect(find.byKey(const Key('breadcrumb_chapter')), findsNothing);

        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Psalms 23:1'), findsOneWidget);
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Romans 8:28'), findsOneWidget);
        expect(find.text('Revelation 21:4'), findsOneWidget);
        expect(find.text('Favorites (3)'), findsOneWidget);
        expect(find.text('Notes (3)'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping breadcrumb keeps book and chapter dropdown pickers in sync',
      (tester) async {
        final matthew = catholicBooks.firstWhere((b) => b.bookNumber == 49);
        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: mockFavorites,
              initialComments: mockComments,
              currentBook: matthew,
              currentChapter: 5,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bookDropdownFinder = find.byKey(
          const Key('bible_notes_book_dropdown'),
        );
        final chapterDropdownFinder = find.byKey(
          const Key('bible_notes_chapter_dropdown'),
        );

        // 1. Starts in Chapter scope with currentBook: matthew, currentChapter: 5
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          matthew,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          5,
        );

        // 2. Taps 'Matthew' on the breadcrumb
        await tester.tap(find.byKey(const Key('breadcrumb_book')));
        await tester.pumpAndSettle();

        // 3. Asserts the chapter dropdown clears and all Matthew annotations (not just chapter 5) are visible
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          matthew,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          isNull,
        );
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Genesis 1:1-3'), findsNothing);

        // 4. Taps 'Bible' on the breadcrumb directly
        await tester.tap(find.byKey(const Key('breadcrumb_bible')));
        await tester.pumpAndSettle();

        // 5. Asserts the book dropdown resets to 'All Books' and all 6 annotations are visible
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          isNull,
        );
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Psalms 23:1'), findsOneWidget);
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Romans 8:28'), findsOneWidget);
        expect(find.text('Revelation 21:4'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Bible breadcrumb resets book dropdown from Chapter scope',
      (tester) async {
        final matthew = catholicBooks.firstWhere((b) => b.bookNumber == 49);
        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: mockFavorites,
              initialComments: mockComments,
              currentBook: matthew,
              currentChapter: 5,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bookDropdownFinder = find.byKey(
          const Key('bible_notes_book_dropdown'),
        );
        final chapterDropdownFinder = find.byKey(
          const Key('bible_notes_chapter_dropdown'),
        );

        // Opens in Chapter scope with currentBook: matthew, currentChapter: 5
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          matthew,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          5,
        );

        // Taps 'Bible' on the breadcrumb directly
        await tester.tap(find.byKey(const Key('breadcrumb_bible')));
        await tester.pumpAndSettle();

        // Asserts the book dropdown resets to 'All Books', chapter dropdown is disabled, and all 6 annotations are visible
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).items,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).onChanged,
          isNull,
        );
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Psalms 23:1'), findsOneWidget);
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);
        expect(find.text('Romans 8:28'), findsOneWidget);
        expect(find.text('Revelation 21:4'), findsOneWidget);
      },
    );

    testWidgets(
      'initializing with currentBook and null currentChapter defaults to Book scope, displays book annotations, and shows book in breadcrumb',
      (tester) async {
        final matthew = catholicBooks.firstWhere((b) => b.bookNumber == 49);
        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: mockFavorites,
              initialComments: mockComments,
              currentBook: matthew,
              currentChapter: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bookDropdownFinder = find.byKey(
          const Key('bible_notes_book_dropdown'),
        );
        final chapterDropdownFinder = find.byKey(
          const Key('bible_notes_chapter_dropdown'),
        );

        expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_book')), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_chapter')), findsNothing);

        // Dropdowns reflect active book and all chapters enabled
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          matthew,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).items,
          isNotNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).onChanged,
          isNotNull,
        );

        // Displays all annotations for that book
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Matthew 5:3'), findsOneWidget);

        // Does not display annotations from other books
        expect(find.text('Genesis 1:1-3'), findsNothing);
        expect(find.text('Psalms 23:1'), findsNothing);
        expect(find.text('Romans 8:28'), findsNothing);
        expect(find.text('Revelation 21:4'), findsNothing);
      },
    );

    testWidgets(
      'round-trip walking on breadcrumbs and dropdowns preserves reading context',
      (tester) async {
        final matthew = catholicBooks.firstWhere((b) => b.bookNumber == 49);
        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: mockFavorites,
              initialComments: mockComments,
              currentBook: matthew,
              currentChapter: 5,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bookDropdownFinder = find.byKey(
          const Key('bible_notes_book_dropdown'),
        );
        final chapterDropdownFinder = find.byKey(
          const Key('bible_notes_chapter_dropdown'),
        );

        // 1. Initially on Chapter scope (Matthew 5)
        expect(find.byKey(const Key('breadcrumb_chapter')), findsOneWidget);
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          matthew,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          5,
        );
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Genesis 1:1-3'), findsNothing);

        // 2. Walk to Book: Chapter -> Book by clicking Matthew
        await tester.tap(find.byKey(const Key('breadcrumb_book')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('breadcrumb_chapter')), findsNothing);
        expect(find.byKey(const Key('breadcrumb_book')), findsOneWidget);
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          matthew,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).items,
          isNotNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).onChanged,
          isNotNull,
        );
        expect(find.text('Matthew 5:3-5'), findsOneWidget);
        expect(find.text('Genesis 1:1-3'), findsNothing);

        // 3. Walk to All Bible: Book -> All Bible by clicking Bible
        await tester.tap(find.byKey(const Key('breadcrumb_bible')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('breadcrumb_book')), findsNothing);
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).items,
          isNull,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).onChanged,
          isNull,
        );
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Matthew 5:3-5'), findsOneWidget);

        // 4. Select Book again via dropdown
        final genesis = catholicBooks.firstWhere((b) => b.bookNumber == 1);
        await tester.tap(bookDropdownFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Genesis').last);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('breadcrumb_book')), findsOneWidget);
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          genesis,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          isNull,
        );
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Matthew 5:3-5'), findsNothing);

        // 5. Select Chapter again via dropdown
        await tester.tap(chapterDropdownFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ch. 1').last);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('breadcrumb_chapter')), findsOneWidget);
        expect(
          tester.widget<DropdownButton<BibleBook?>>(bookDropdownFinder).value,
          genesis,
        );
        expect(
          tester.widget<DropdownButton<int?>>(chapterDropdownFinder).value,
          1,
        );
        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Matthew 5:3-5'), findsNothing);
      },
    );

    testWidgets('filters annotations by book and chapter using dropdowns', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BibleNotesScreen(
            initialCorpus: NotesCorpus.bible,
            initialFavorites: mockFavorites,
            initialComments: mockComments,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Starts with All Bible
      expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);
      expect(find.text('Genesis 1:1-3'), findsOneWidget);

      // Tap book dropdown to select Genesis
      await tester.tap(find.byKey(const Key('bible_notes_book_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Genesis').last);
      await tester.pumpAndSettle();

      // Genesis has 1 annotation (in chapter 1)
      expect(find.byKey(const Key('breadcrumb_book')), findsOneWidget);
      expect(find.text('Genesis 1:1-3'), findsOneWidget);
      expect(find.text('Matthew 5:3-5'), findsNothing);
      expect(find.text('Psalms 23:1'), findsNothing);

      // Chapter dropdown displays 'All Chapters' by default on book selection
      expect(
        tester
            .widget<DropdownButton<int?>>(
              find.byKey(const Key('bible_notes_chapter_dropdown')),
            )
            .value,
        isNull,
      );

      // Switch chapter to chapter 2 (which has no notes in Genesis)
      await tester.tap(find.byKey(const Key('bible_notes_chapter_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ch. 2').last);
      await tester.pumpAndSettle();

      expect(find.text('No notes or favorites in Genesis 2.'), findsOneWidget);
      expect(find.text('Genesis 1:1-3'), findsNothing);

      // Switch back to chapter 1
      await tester.tap(find.byKey(const Key('bible_notes_chapter_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ch. 1').last);
      await tester.pumpAndSettle();

      expect(find.text('Genesis 1:1-3'), findsOneWidget);

      // Clear chapter scoping directly via 'All Chapters' option in chapter dropdown
      await tester.tap(find.byKey(const Key('bible_notes_chapter_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('All Chapters').last);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<DropdownButton<int?>>(
              find.byKey(const Key('bible_notes_chapter_dropdown')),
            )
            .value,
        isNull,
      );
      expect(find.text('Genesis 1:1-3'), findsOneWidget);

      // Switch to "All Books" in book dropdown
      await tester.tap(find.byKey(const Key('bible_notes_book_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('All Books').last);
      await tester.pumpAndSettle();

      expect(find.text('Genesis 1:1-3'), findsOneWidget);
      expect(find.text('Matthew 5:3'), findsOneWidget);
      expect(find.text('Psalms 23:1'), findsOneWidget);
    });

    testWidgets(
      'deleting or editing items when initialFavorites and initialComments are provided updates list and increments annotationsRevision',
      (tester) async {
        final initialRevision = BibleNotesScreen.annotationsRevision.value;

        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialCorpus: NotesCorpus.bible,
              initialFavorites: mockFavorites,
              initialComments: mockComments,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Genesis 1:1-3'), findsOneWidget);
        expect(find.text('Favorites (3)'), findsOneWidget);

        // Delete the first item (Genesis 1:1-3 favorite)
        await tester.tap(find.byTooltip('Delete').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();

        // Genesis 1:1-3 should be removed and not restored from stale widget.initialFavorites
        expect(find.text('Genesis 1:1-3'), findsNothing);
        expect(find.text('Favorites (2)'), findsOneWidget);
        expect(
          BibleNotesScreen.annotationsRevision.value,
          greaterThan(initialRevision),
        );

        // Edit the Psalms 23:1 comment
        final revAfterDelete = BibleNotesScreen.annotationsRevision.value;
        await tester.tap(find.byTooltip('Edit note').first);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).last,
          'Updated shepherd reflection.',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        expect(find.text('Updated shepherd reflection.'), findsOneWidget);
        expect(
          BibleNotesScreen.annotationsRevision.value,
          greaterThan(revAfterDelete),
        );
      },
    );

    testWidgets(
      'formats citations, breadcrumbs, empty states, and search queries across BibleNumberingSystem modes',
      (tester) async {
        final psalmsBook = catholicBooksByNumber[21]!;
        const psalm22Fav = FavoritePassage(
          id: 10,
          bookNumber: 21,
          bookName: 'Psalms',
          chapter: 22,
          startVerse: 1,
          endVerse: 2,
          textPreview: 'The Lord ruleth me: and I shall want nothing.',
        );

        await UserSettingsController.instance.mutate((s) {
          s.bibleNumberingSystem = BibleNumberingSystem.modern;
        });

        await tester.pumpWidget(
          MaterialApp(
            home: BibleNotesScreen(
              initialFavorites: [psalm22Fav],
              initialComments: const [],
              currentBook: psalmsBook,
              currentChapter: 22,
              initialScope: BibleNotesScope.chapter,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Modern mode: Vulgate Psalm 22:1-2 renders as Psalms 23:1-2 and breadcrumb shows Chapter 23
        expect(find.text('Psalms 23:1-2'), findsOneWidget);
        expect(find.text('Chapter 23'), findsOneWidget);

        // Search by either Vulgate ("Psalms 22:1") or Modern ("Psalms 23:1") matches the item
        await tester.enterText(
          find.byKey(const Key('bible_notes_search_field')),
          'Psalms 22:1',
        );
        await tester.pumpAndSettle();
        expect(find.text('Psalms 23:1-2'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('bible_notes_search_field')),
          '',
        );
        await tester.pumpAndSettle();

        // Switch to Dual mode dynamically -> updates card citation and breadcrumb immediately
        await UserSettingsController.instance.mutate((s) {
          s.bibleNumberingSystem = BibleNumberingSystem.dual;
        });
        await tester.pumpAndSettle();

        expect(find.text('Psalms 22:1-2 (Modern 23:1-2)'), findsOneWidget);
        expect(find.text('Chapter 22 (23)'), findsOneWidget);
      },
    );

    testWidgets(
      'merges Bible and Library annotations by default, filters cleanly via FilterChips (no SegmentedButton), edits Library notes, and renders cleanly at 320px with 2.0x text scale',
      (tester) async {
        await testDb.saveLibraryBookmark(
          LibraryBookmarksCompanion.insert(
            documentId: 'didache_lightfoot',
            sectionIndex: 0,
            nodeId: 'ch1_0',
            textPreview:
                'The Didache, Chapter 1\nThere are two ways, one of life and one of death.',
            createdAt: DateTime(2026, 2, 1),
          ),
        );
        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'baltimore_catechism',
            sectionIndex: 0,
            nodeId: 'no1:lesson_01_1',
            commentText: 'Original Baltimore note',
            textPreview: const Value('Who made the world? God made the world.'),
            createdAt: DateTime(2026, 2, 2),
          ),
        );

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
              child: BibleNotesScreen(
                initialFavorites: mockFavorites,
                initialComments: mockComments,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SegmentedButton<NotesCorpus>), findsNothing);
        expect(find.byKey(const Key('filter_bible_chip')), findsOneWidget);
        expect(find.byKey(const Key('filter_library_chip')), findsOneWidget);

        // Merged All view displays BOTH Library and Bible items together
        expect(find.text('Original Baltimore note'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Romans 8:28'),
          200,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('Romans 8:28'), findsOneWidget);

        // Filter to Library only via FilterChip
        await tester.tap(find.byKey(const Key('filter_library_chip')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Original Baltimore note'), findsOneWidget);
        expect(find.text('Romans 8:28'), findsNothing);
        await tester.scrollUntilVisible(
          find.text('The Didache, Chapter 1'),
          200,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('The Didache, Chapter 1'), findsOneWidget);

        // Search filters Library annotations
        await tester.enterText(
          find.byKey(const Key('bible_notes_search_field')),
          'Baltimore',
        );
        await tester.pumpAndSettle();
        expect(find.text('Original Baltimore note'), findsOneWidget);
        expect(find.text('The Didache, Chapter 1'), findsNothing);

        // Edit Library note via shared edit dialog
        await tester.tap(find.byTooltip('Edit note'));
        await tester.pumpAndSettle();
        final dialogField = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(dialogField, 'Updated Baltimore reflection');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        expect(find.text('Updated Baltimore reflection'), findsOneWidget);
        expect(find.text('Original Baltimore note'), findsNothing);

        // Tapping Library chip again clears source filter back to merged All view
        await tester.enterText(
          find.byKey(const Key('bible_notes_search_field')),
          '',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('filter_library_chip')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('breadcrumb_library')), findsNothing);
      },
    );
  });

  group('BibleNotesScreen Golden Tests', () {
    testGoldens('renders default unified annotations list (Light Theme)', (
      tester,
    ) async {
      await tester.pumpWidgetBuilder(
        BibleNotesScreen(
          initialFavorites: mockFavorites,
          initialComments: mockComments,
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(
        tester,
        'bible_notes_screen_default_light_golden',
      );
    });

    testGoldens('renders default unified annotations list (Dark Theme)', (
      tester,
    ) async {
      final darkTheme = ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      );

      await tester.pumpWidgetBuilder(
        BibleNotesScreen(
          initialFavorites: mockFavorites,
          initialComments: mockComments,
        ),
        wrapper: materialAppWrapper(theme: darkTheme),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(
        tester,
        'bible_notes_screen_default_dark_golden',
      );
    });

    testGoldens('renders filtered notes only with search query', (
      tester,
    ) async {
      await tester.pumpWidgetBuilder(
        BibleNotesScreen(
          initialFavorites: mockFavorites,
          initialComments: mockComments,
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      // Enter search text
      await tester.enterText(
        find.byKey(const Key('bible_notes_search_field')),
        'God',
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(
        tester,
        'bible_notes_screen_search_active_golden',
      );
    });

    testGoldens('renders empty state when no annotations exist', (
      tester,
    ) async {
      await tester.pumpWidgetBuilder(
        const BibleNotesScreen(initialFavorites: [], initialComments: []),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(tester, 'bible_notes_screen_empty_golden');
    });

    testGoldens('renders widescreen two-column masonry layout', (tester) async {
      await tester.pumpWidgetBuilder(
        BibleNotesScreen(
          initialFavorites: mockFavorites,
          initialComments: mockComments,
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(900, 700),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(
        tester,
        'bible_notes_screen_widescreen_masonry_golden',
      );
    });
  });
}
