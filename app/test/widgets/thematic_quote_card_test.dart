import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/widgets/thematic_quote_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testPassage = ThematicPassage(
    bookId: 'aquinas_catechetical_sacraments',
    bookTitle: 'The Catechetical Instructions: Part II',
    author: 'St. Thomas Aquinas (Trans. Joseph B. Collins)',
    authorSaintId: 'thomas-aquinas',
    sectionId: 'sec_aquinas_catechetical_sacraments_1',
    sectionTitle: 'Chapter 1: The Sacraments of the Church',
    itemIndex: 0,
    primaryTheme: 'sacraments.eucharist',
    secondaryThemes: const ['theology.holy_spirit_grace'],
    keyExcerpt:
        'A sacrament is a visible sign of invisible grace, instituted by Jesus Christ.',
    oneSentenceSummary:
        'St. Thomas defines a sacrament as an efficacious outward sign.',
    fullText: 'Full text of the sacrament definition.',
  );

  group('ThematicQuoteCard Widget Tests (Illuminated Folio)', () {
    testWidgets('renders folio metadata, illuminated quote, reflection, and rail', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: testPassage,
              isBookmarked: false,
              onToggleBookmark: () {},
              onOpenReaderContext: () {},
              onShowSaintDetails: (_) {},
              onOpenBookSheet: () {},
              onOpenNotes: () {},
              onShare: () {},
              onSelectTheme: (_) {},
            ),
          ),
        ),
      );

      // Section header uppercase
      expect(
        find.text('CHAPTER 1: THE SACRAMENTS OF THE CHURCH'),
        findsOneWidget,
      );
      // Quote text (Text.rich with illuminated initial concatenates to full excerpt)
      expect(
        find.text(
          'A sacrament is a visible sign of invisible grace, instituted by Jesus Christ.',
        ),
        findsOneWidget,
      );
      // Reflection insight
      expect(find.text('REFLECTION'), findsOneWidget);
      expect(
        find.text(
          'St. Thomas defines a sacrament as an efficacious outward sign.',
        ),
        findsOneWidget,
      );
      // Book title and cleaned author (without parenthetical translator clutter)
      expect(
        find.text('The Catechetical Instructions: Part II'),
        findsOneWidget,
      );
      expect(find.text('St. Thomas Aquinas'), findsOneWidget);
      final authorText = tester.widget<Text>(find.text('St. Thomas Aquinas'));
      expect(authorText.style?.decoration, TextDecoration.underline);
      // Read in Context CTA
      expect(find.text('Read in Context'), findsOneWidget);
      // Unified Star icon (not legacy heart)
      expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      expect(find.byTooltip('Save to favorites'), findsOneWidget);
      // Right rail actions: mini cover, Note, Copy
      expect(find.byKey(const Key('folio_rail_book_cover')), findsOneWidget);
      expect(find.byKey(const Key('folio_rail_note_button')), findsOneWidget);
      expect(find.byKey(const Key('folio_rail_share_button')), findsOneWidget);
    });

    testWidgets('falls back to fullText when keyExcerpt is empty', (
      tester,
    ) async {
      final passageWithNoExcerpt = ThematicPassage(
        bookId: 'test_book',
        bookTitle: 'Test Book Title',
        author: 'Test Author',
        sectionId: 'sec_1',
        sectionTitle: 'Section 1',
        itemIndex: 0,
        primaryTheme: 'theology.trinity',
        keyExcerpt: '',
        oneSentenceSummary: 'Summary of the full text passage.',
        fullText: 'This is the complete full text being displayed.',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: passageWithNoExcerpt,
              isBookmarked: false,
              onToggleBookmark: () {},
              onOpenReaderContext: () {},
            ),
          ),
        ),
      );

      expect(
        find.text('This is the complete full text being displayed.'),
        findsOneWidget,
      );
    });

    testWidgets('toggles bookmark callback on star icon tap', (tester) async {
      bool toggleCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: testPassage,
              isBookmarked: true,
              onToggleBookmark: () => toggleCalled = true,
              onOpenReaderContext: () {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.byIcon(Icons.star_border_rounded), findsNothing);
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.star_rounded));
      await tester.pump();

      expect(toggleCalled, isTrue);
    });

    testWidgets('double-tapping unstarred card triggers bookmark toggle', (
      tester,
    ) async {
      var toggleCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: testPassage,
              isBookmarked: false,
              onToggleBookmark: () => toggleCount++,
              onOpenReaderContext: () {},
            ),
          ),
        ),
      );

      final quoteFinder = find.text(
        'A sacrament is a visible sign of invisible grace, instituted by Jesus Christ.',
      );
      await tester.tap(quoteFinder);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(quoteFinder);
      await tester.pumpAndSettle();

      expect(toggleCount, equals(1));
    });

    testWidgets('reflection section collapses and expands on tap', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: testPassage,
              isBookmarked: false,
              onToggleBookmark: () {},
              onOpenReaderContext: () {},
            ),
          ),
        ),
      );

      expect(
        find.text(
          'St. Thomas defines a sacrament as an efficacious outward sign.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('folio_reflection_toggle')));
      await tester.pump();

      expect(
        find.text(
          'St. Thomas defines a sacrament as an efficacious outward sign.',
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('folio_reflection_toggle')));
      await tester.pump();

      expect(
        find.text(
          'St. Thomas defines a sacrament as an efficacious outward sign.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'triggers rail callbacks (book cover, note, share, theme chip) and shows On Desk / note count',
      (tester) async {
        var openedBookSheet = false;
        var openedNotes = false;
        var shared = false;
        String? selectedTheme;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ThematicQuoteCard(
                passage: testPassage,
                isBookmarked: false,
                isOnDesk: true,
                noteCount: 2,
                onToggleBookmark: () {},
                onOpenReaderContext: () {},
                onOpenBookSheet: () => openedBookSheet = true,
                onOpenNotes: () => openedNotes = true,
                onShare: () => shared = true,
                onSelectTheme: (id) => selectedTheme = id,
              ),
            ),
          ),
        );

        expect(find.text('On Desk'), findsOneWidget);
        expect(find.text('2 Notes'), findsOneWidget);

        await tester.tap(find.byKey(const Key('folio_rail_book_cover')));
        await tester.tap(find.byKey(const Key('folio_rail_note_button')));
        await tester.tap(find.byKey(const Key('folio_rail_share_button')));
        await tester.tap(find.textContaining('#Holy Spirit'));
        await tester.pump();

        expect(openedBookSheet, isTrue);
        expect(openedNotes, isTrue);
        expect(shared, isTrue);
        expect(selectedTheme, equals('theology.holy_spirit_grace'));
      },
    );

    testWidgets('triggers onShowSaintDetails callback when saint is tapped', (
      tester,
    ) async {
      String? tappedSaintId;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: testPassage,
              isBookmarked: false,
              onToggleBookmark: () {},
              onOpenReaderContext: () {},
              onShowSaintDetails: (saintId) => tappedSaintId = saintId,
            ),
          ),
        ),
      );

      await tester.tap(find.text('St. Thomas Aquinas'));
      await tester.pump();

      expect(tappedSaintId, 'thomas-aquinas');
    });

    testWidgets(
      'does not trigger onShowSaintDetails when author has no authorSaintId',
      (tester) async {
        final nonSaintPassage = ThematicPassage(
          bookId: 'didache_lightfoot',
          bookTitle: 'The Didache',
          author: 'Apostolic Fathers',
          authorSaintId: null,
          sectionId: 'ch7',
          sectionTitle: 'Chapter 7: Concerning Baptism',
          itemIndex: 0,
          primaryTheme: 'sacraments.baptism',
          keyExcerpt: 'Baptize into the name of the Father.',
          oneSentenceSummary: 'The Didache prescribes baptism.',
          fullText: 'Baptize into the name of the Father.',
        );

        String? tappedSaintId;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ThematicQuoteCard(
                passage: nonSaintPassage,
                isBookmarked: false,
                onToggleBookmark: () {},
                onOpenReaderContext: () {},
                onShowSaintDetails: (saintId) => tappedSaintId = saintId,
              ),
            ),
          ),
        );

        await tester.tap(find.text('Apostolic Fathers'));
        await tester.pump();

        expect(tappedSaintId, isNull);
      },
    );

    testWidgets('triggers onOpenReaderContext callback when button is tapped', (
      tester,
    ) async {
      bool readerContextCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: testPassage,
              isBookmarked: false,
              onToggleBookmark: () {},
              onOpenReaderContext: () => readerContextCalled = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Read in Context'));
      await tester.pump();

      expect(readerContextCalled, isTrue);
    });

    testWidgets(
      'does not underline saint author when onShowSaintDetails is null',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ThematicQuoteCard(
                passage: testPassage,
                isBookmarked: false,
                onToggleBookmark: () {},
                onOpenReaderContext: () {},
                onShowSaintDetails: null,
              ),
            ),
          ),
        );

        final textWidget = tester.widget<Text>(find.text('St. Thomas Aquinas'));
        expect(textWidget.style?.decoration, isNot(TextDecoration.underline));
      },
    );

    testWidgets(
      'does not trigger onShowSaintDetails or underline when authorSaintId is empty',
      (tester) async {
        final emptySaintPassage = ThematicPassage(
          bookId: 'test_book',
          bookTitle: 'Test Book Title',
          author: 'Test Author',
          authorSaintId: '',
          sectionId: 'sec_1',
          sectionTitle: 'Section 1',
          itemIndex: 0,
          primaryTheme: 'theology.trinity',
          keyExcerpt: 'Some excerpt.',
          oneSentenceSummary: 'Some summary.',
          fullText: 'Some full text.',
        );

        String? tappedSaintId;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ThematicQuoteCard(
                passage: emptySaintPassage,
                isBookmarked: false,
                onToggleBookmark: () {},
                onOpenReaderContext: () {},
                onShowSaintDetails: (saintId) => tappedSaintId = saintId,
              ),
            ),
          ),
        );

        final textWidget = tester.widget<Text>(find.text('Test Author'));
        expect(textWidget.style?.decoration, isNot(TextDecoration.underline));

        await tester.tap(find.text('Test Author'));
        await tester.pump();

        expect(tappedSaintId, isNull);
      },
    );

    testWidgets(
      'renders cleanly without overflow at 320x568 @ 2.0x and landscape 844x390 @ 1.5x',
      (tester) async {
        Future<void> pumpAt(Size size, double scale) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: ThematicQuoteCard(
                    passage: testPassage,
                    isBookmarked: true,
                    isOnDesk: true,
                    noteCount: 3,
                    progressFraction: 0.5,
                    onToggleBookmark: () {},
                    onOpenReaderContext: () {},
                    onShowSaintDetails: (_) {},
                    onOpenBookSheet: () {},
                    onOpenNotes: () {},
                    onShare: () {},
                    onSelectTheme: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await pumpAt(const Size(320, 568), 2.0);
        await pumpAt(const Size(844, 390), 1.5);
      },
    );

    testWidgets(
      'illuminates first Unicode letter even when passage begins with quote marks',
      (tester) async {
        final quotedPassage = ThematicPassage(
          bookId: 'didache_lightfoot',
          bookTitle: 'The Didache',
          author: 'Apostolic Fathers',
          sectionId: 'ch1',
          sectionTitle: 'Chapter 1',
          itemIndex: 0,
          primaryTheme: 'virtues.faith_hope_charity',
          keyExcerpt: '“Love God who made you.”',
          oneSentenceSummary: 'First way of life.',
          fullText: '“Love God who made you.”',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ThematicQuoteCard(
                passage: quotedPassage,
                isBookmarked: false,
                onToggleBookmark: () {},
                onOpenReaderContext: () {},
              ),
            ),
          ),
        );

        final richText = tester.widget<Text>(
          find.text('“Love God who made you.”'),
        );
        final rootSpan = richText.textSpan as TextSpan;
        final children = rootSpan.children!.cast<TextSpan>();
        expect(children.length, equals(3));
        expect(children[0].text, equals('“'));
        expect(children[1].text, equals('L'));
        expect(children[1].style?.fontFamily, equals('CinzelDecorative'));
        expect(children[2].text, equals('ove God who made you.”'));
      },
    );

    testWidgets('resets collapsed reflection state when passage changes', (
      tester,
    ) async {
      final secondPassage = ThematicPassage(
        bookId: 'didache_lightfoot',
        bookTitle: 'The Didache',
        author: 'Apostolic Fathers',
        sectionId: 'ch2',
        sectionTitle: 'Chapter 2',
        itemIndex: 0,
        primaryTheme: 'virtues.humility_meekness',
        keyExcerpt: 'Do not be double-minded.',
        oneSentenceSummary: 'Second reflection summary.',
        fullText: 'Do not be double-minded.',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: testPassage,
              isBookmarked: false,
              onToggleBookmark: () {},
              onOpenReaderContext: () {},
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('folio_reflection_toggle')));
      await tester.pump();
      expect(
        find.text(
          'St. Thomas defines a sacrament as an efficacious outward sign.',
        ),
        findsNothing,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ThematicQuoteCard(
              passage: secondPassage,
              isBookmarked: false,
              onToggleBookmark: () {},
              onOpenReaderContext: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Second reflection summary.'), findsOneWidget);
    });

    testWidgets(
      'Scripture passage renders Read in Bible CTA, omits Library-only rail controls, ignores double-tap, and fits 320px/2.0x cleanly',
      (tester) async {
        final scripturePassage = ThematicPassage(
          bookId: 'bible',
          bookTitle: 'Sacred Scripture',
          author: 'Isaiah 11:1–3',
          sectionId: 'confirmation_scripture_isaiah_11',
          sectionTitle: 'The Seven Gifts of the Spirit',
          itemIndex: 0,
          primaryTheme: 'sacraments.confirmation',
          keyExcerpt:
              'And there shall come forth a rod out of the root of Jesse.',
          oneSentenceSummary: 'Isaiah foretells the sevenfold Spirit.',
          fullText:
              'And there shall come forth a rod out of the root of Jesse.',
          bibleLink: const BiblePassageLink(
            bookName: 'Isaiah',
            chapter: 11,
            startVerse: 1,
            endVerse: 3,
          ),
        );

        bool bookmarkCalled = false;
        bool openReaderCalled = false;
        bool shareCalled = false;

        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() async => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
              child: Scaffold(
                body: ThematicQuoteCard(
                  passage: scripturePassage,
                  isBookmarked: false,
                  onToggleBookmark: () => bookmarkCalled = true,
                  onOpenReaderContext: () => openReaderCalled = true,
                  onShare: () => shareCalled = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Read in Bible'), findsOneWidget);
        expect(find.text('Read in Context'), findsNothing);
        expect(
          find.byKey(const Key('folio_rail_bible_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('folio_rail_book_cover')), findsNothing);
        expect(find.byKey(const Key('folio_rail_star_button')), findsNothing);

        // Double-tap on Scripture text must NOT call onToggleBookmark.
        final quoteTextFinder = find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('rod out of the root of Jesse'),
        );
        await tester.tap(quoteTextFinder);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(quoteTextFinder);
        await tester.pumpAndSettle();
        expect(bookmarkCalled, isFalse);

        // Tapping Read in Bible triggers onOpenReaderContext.
        await tester.tap(find.byKey(const Key('folio_read_context_button')));
        await tester.pump();
        expect(openReaderCalled, isTrue);

        // Tapping Copy triggers onShare.
        await tester.tap(find.byKey(const Key('folio_rail_share_button')));
        await tester.pump();
        expect(shareCalled, isTrue);
      },
    );
  });
}
