import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/widgets/library/library_book_cover.dart';
import 'package:twelve_stars/widgets/library/library_book_spine.dart';
import 'package:twelve_stars/widgets/library/library_catalog_view.dart';
import '../../test_helper.dart';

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

  testWidgets(
    'renders 5 consolidated bookshelves with spines, header banner, zero segmented button, and optional trailingAction',
    (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryCatalogView(
              header: const Text('Mock Daily Folio Banner'),
              trailingAction: const IconButton(
                key: Key('custom_trailing_action'),
                icon: Icon(Icons.bookmarks_outlined),
                onPressed: null,
              ),
              onOpenReader:
                  (
                    book, {
                    volumeKey,
                    assetPath,
                    sectionId,
                    sectionIndex,
                    questionNumber,
                    itemIndex,
                    subIndex,
                  }) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      expect(find.byType(SegmentedButton), findsNothing);
      expect(find.byKey(const Key('library_mode_toggle')), findsNothing);
      expect(find.text('Mock Daily Folio Banner'), findsOneWidget);
      expect(find.byKey(const Key('custom_trailing_action')), findsOneWidget);
      expect(find.text('SPIRITUAL CLASSICS'), findsOneWidget);
      expect(find.text('CATECHISMS'), findsOneWidget);
      expect(find.text('COUNCILS & MAGISTERIUM'), findsOneWidget);
      expect(find.text('CHURCH FATHERS'), findsOneWidget);
      expect(find.text('DOCTORS OF THE CHURCH'), findsOneWidget);
      // Reading Desk is hidden when empty
      expect(find.byKey(const Key('library_reading_desk_shelf')), findsNothing);
      expect(find.byType(LibraryBookSpine), findsWidgets);
    },
  );

  testWidgets(
    'Book Detail Sheet shows Swipe Passages action when onSwipeBookPassages is provided',
    (tester) async {
      LibraryBookItem? swipedBook;

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryCatalogView(
              hasPassagesForBook: (_) async => true,
              onSwipeBookPassages: (book) => swipedBook = book,
              onOpenReader:
                  (
                    book, {
                    volumeKey,
                    assetPath,
                    sectionId,
                    sectionIndex,
                    questionNumber,
                    itemIndex,
                    subIndex,
                  }) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final spine = find.byKey(const ValueKey('book_spine_didache_lightfoot'));
      await tester.ensureVisible(spine);
      await tester.tap(spine);
      await tester.pumpAndSettle();

      final swipeBtn = find.byKey(const Key('book_sheet_swipe_passages'));
      expect(swipeBtn, findsOneWidget);
      await tester.tap(swipeBtn);
      await tester.pumpAndSettle();

      expect(swipedBook?.id, equals('didache_lightfoot'));
    },
  );

  testWidgets(
    'tapping a spine always opens Book Detail Sheet first and Read Book calls onOpenReader',
    (tester) async {
      LibraryBookItem? openedBook;

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryCatalogView(
              onOpenReader:
                  (
                    book, {
                    volumeKey,
                    assetPath,
                    sectionId,
                    sectionIndex,
                    questionNumber,
                    itemIndex,
                    subIndex,
                  }) {
                    openedBook = book;
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final spine = find.byKey(const ValueKey('book_spine_didache_lightfoot'));
      await tester.ensureVisible(spine);
      await tester.tap(spine);
      await tester.pumpAndSettle();

      // Book sheet opens first without immediately navigating
      expect(openedBook, isNull);
      expect(
        find.byKey(const Key('library_book_detail_sheet')),
        findsOneWidget,
      );
      expect(find.text('The Didache'), findsOneWidget);

      await tester.tap(find.byKey(const Key('book_sheet_read_button')));
      await tester.pumpAndSettle();

      expect(openedBook?.id, equals('didache_lightfoot'));
    },
  );

  testWidgets(
    'tapping Browse All in Book Detail Sheet opens volume picker and selects a volume',
    (tester) async {
      LibraryBookItem? openedBook;
      String? openedVolKey;
      String? openedAsset;

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryCatalogView(
              onOpenReader:
                  (
                    book, {
                    volumeKey,
                    assetPath,
                    sectionId,
                    sectionIndex,
                    questionNumber,
                    itemIndex,
                    subIndex,
                  }) {
                    openedBook = book;
                    openedVolKey = volumeKey;
                    openedAsset = assetPath;
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final baltimoreSpine = find.byKey(
        const ValueKey('book_spine_baltimore_catechism'),
      );
      await tester.ensureVisible(baltimoreSpine);
      await tester.tap(baltimoreSpine);
      await tester.pumpAndSettle();

      final browseBtn = find.byKey(const Key('book_sheet_browse_all_volumes'));
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Select from'), findsOneWidget);

      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();

      expect(openedBook?.id, equals('baltimore_catechism'));
      expect(openedVolKey, isNotNull);
      expect(openedAsset, isNotNull);
    },
  );

  testWidgets(
    'renders On Your Desk shelf only when deskBooks is non-empty and opens Book Sheet with Resume on tap',
    (tester) async {
      final pos = BookReadingPosition(
        bookId: 'didache_lightfoot',
        sectionIndex: 2,
        sectionId: 'ch3',
        updatedAt: DateTime(2026, 12, 25),
      );
      final deskEntry = LibraryDeskBook(
        bookId: 'didache_lightfoot',
        addedAt: DateTime(2026, 12, 25),
      );
      int? resumedSectionIndex;

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryCatalogView(
              deskBooks: [deskEntry],
              readingPositionsByBook: {'didache_lightfoot': pos},
              onOpenReader:
                  (
                    book, {
                    volumeKey,
                    assetPath,
                    sectionId,
                    sectionIndex,
                    questionNumber,
                    itemIndex,
                    subIndex,
                  }) {
                    resumedSectionIndex = sectionIndex;
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('library_reading_desk_shelf')),
        findsOneWidget,
      );
      expect(find.text('ON YOUR DESK'), findsOneWidget);
      expect(find.byType(LibraryBookCover), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('desk_book_cover_didache_lightfoot')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('library_book_detail_sheet')),
        findsOneWidget,
      );
      expect(find.text('Resume Reading'), findsOneWidget);

      await tester.tap(find.byKey(const Key('book_sheet_read_button')));
      await tester.pumpAndSettle();
      expect(resumedSectionIndex, equals(2));
    },
  );

  testWidgets('renders injected custom catalog books and opens Book Sheet', (
    tester,
  ) async {
    const customBook = LibraryBookItem(
      id: 'custom_book_1',
      title: 'Custom Injected Book',
      subtitle: 'A custom book subtitle',
      category: 'Custom Category',
      author: 'Author Name',
      description: 'Custom description for book',
    );

    await tester.pumpWidget(
      buildTestableWidget(
        child: Scaffold(
          body: LibraryCatalogView(
            catalog: const [customBook],
            onOpenReader:
                (
                  book, {
                  volumeKey,
                  assetPath,
                  sectionId,
                  sectionIndex,
                  questionNumber,
                  itemIndex,
                  subIndex,
                }) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('book_spine_custom_book_1')),
      findsOneWidget,
    );
    expect(find.text('1 WORK'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('book_spine_custom_book_1')));
    await tester.pumpAndSettle();

    expect(find.text('Custom Injected Book'), findsOneWidget);
    expect(find.text('Custom description for book'), findsOneWidget);
    expect(find.text('Custom Category'), findsOneWidget);
  });

  testWidgets(
    'opens Book Sheet with Open Web Edition button for isWeb items and triggers onOpenReader',
    (tester) async {
      const webBook = LibraryBookItem(
        id: 'web_book_1',
        title: 'Web Catechism Test',
        subtitle: 'A web book subtitle',
        category: 'Catechisms',
        author: 'Online Author',
        description: 'An online resource description',
        webUrl: 'https://example.com/catechism',
      );

      LibraryBookItem? openedBook;

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryCatalogView(
              catalog: const [webBook],
              onOpenReader:
                  (
                    book, {
                    volumeKey,
                    assetPath,
                    sectionId,
                    sectionIndex,
                    questionNumber,
                    itemIndex,
                    subIndex,
                  }) {
                    openedBook = book;
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('book_spine_web_book_1')));
      await tester.pumpAndSettle();

      expect(find.text('Open Web Edition'), findsOneWidget);
      await tester.tap(find.byKey(const Key('book_sheet_read_button')));
      await tester.pumpAndSettle();

      expect(openedBook?.id, equals('web_book_1'));
      expect(openedBook?.webUrl, equals('https://example.com/catechism'));
    },
  );
}
