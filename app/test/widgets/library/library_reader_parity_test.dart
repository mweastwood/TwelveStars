import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_citation_parser.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/reader/library_reader_adapter.dart';
import 'package:twelve_stars/logic/reader/reader_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/rosary_screen.dart';
import 'package:twelve_stars/widgets/library/library_reader_modals.dart';
import 'package:twelve_stars/widgets/library_section_view.dart';
import 'package:twelve_stars/widgets/prayer_card.dart';
import 'package:twelve_stars/widgets/reader/reader_annotation_chip.dart';
import 'package:twelve_stars/widgets/reader/reader_selection_action_bar.dart';
import 'package:twelve_stars/widgets/reader/reader_text_options_sheet.dart';

void main() {
  late BibleDatabase testDb;

  setUpAll(() async {
    await loadAppFonts();
  });

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    PrayerDatabase.mockSettings = null;
    UserSettingsController.instance.resetForTesting();
  });

  tearDown(() async {
    UserSettingsController.instance.resetForTesting();
    PrayerDatabase.mockSettings = null;
    BibleDatabaseHelper.db = null;
    await testDb.close();
  });

  final clementBook = LibraryHelper.getCatalog().firstWhere(
    (b) => b.id == 'first_clement_lightfoot',
  );
  final confessionsBook = LibraryHelper.getCatalog().firstWhere(
    (b) => b.id == 'augustine_confessions',
  );

  group('Reader Parity Polish (All 5 Issues)', () {
    testWidgets(
      '1. LibrarySectionView renders chapter title in CinzelDecorative while subtitle keeps default font',
      (tester) async {
        final section = BookSection(
          id: 'sec_1',
          title: 'Chapter 1',
          subtitle: 'Salutation and Praise (Λόγος)',
          content: [ContentItem(type: 'text', text: 'Grace to you and peace.')],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: Scaffold(
              body: LibrarySectionView(
                section: section,
                fontSize: 16.0,
                verseSystem: 'vulgate',
                onShowCrossRefModal: (_) {},
                onShowScriptureModal: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final titleText = tester.widget<Text>(find.text('Chapter 1'));
        expect(titleText.style?.fontFamily, equals('CinzelDecorative'));
        expect(titleText.style?.fontWeight, equals(FontWeight.bold));

        final subtitleText = tester.widget<Text>(
          find.text('Salutation and Praise (Λόγος)'),
        );
        expect(
          subtitleText.style?.fontFamily,
          isNot(equals('CinzelDecorative')),
        );
      },
    );

    testWidgets(
      '2. Tapping favorite star chip opens favorites modal, confirms deletion, removes from DB, and clears star chip',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(clementBook.defaultAssetPath!);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 1, // Chapter 2
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Long-press passage 1 and save as favorite
        final firstRow = find
            .descendant(
              of: find.byType(LibrarySectionView),
              matching: find.byType(AnimatedContainer),
            )
            .first;
        await tester.longPress(firstRow);
        await tester.pump();
        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);

        await tester.tap(find.byTooltip('Save'));
        await tester.pumpAndSettle();

        // Favorite star chip should appear and be tappable
        expect(find.byType(ReaderAnnotationChip), findsOneWidget);
        await tester.tap(find.byType(ReaderAnnotationChip));
        await tester.pumpAndSettle();

        // Favorites modal displays saved passage and delete icon
        expect(find.byTooltip('Remove Favorite'), findsOneWidget);

        // Cancel deletion first -> favorite stays
        await tester.tap(find.byTooltip('Remove Favorite'));
        await tester.pumpAndSettle();
        expect(find.text('Remove Favorite'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Remove Favorite'), findsOneWidget);

        // Confirm deletion -> modal auto-closes, DB emptied, chip disappears
        await tester.tap(find.byTooltip('Remove Favorite'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Remove Favorite'), findsNothing);
        expect(find.byType(ReaderAnnotationChip), findsNothing);
        final remaining = await tester.runAsync(
          () => testDb.getLibraryBookmarks(documentId: clementBook.id),
        );
        expect(remaining, isEmpty);
      },
    );

    testWidgets(
      '3a. Tapping center of ReaderSectionNavigationBar opens Table of Contents and jumps sections',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(clementBook.defaultAssetPath!);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byKey(const Key('section_nav_toc_button')), findsOneWidget);
        expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);

        await tester.tap(find.byKey(const Key('section_nav_toc_button')));
        await tester.pumpAndSettle();

        expect(find.text('Table of Contents'), findsOneWidget);
        await tester.tap(find.text('Chapter 3'));
        await tester.pumpAndSettle();

        expect(find.text('Chapter 3'), findsOneWidget);
        expect(find.text('Section 3 of 65'), findsOneWidget);
      },
    );

    testWidgets(
      '3b. Reader uses AppBar Notes & Favorites button (no FAB), opens book-scoped unified screen without leaking other books, and jumps in-place',
      (tester) async {
        late String clementCh3Id;
        await tester.runAsync(() async {
          final clementData = await LibraryHelper.loadBookData(
            clementBook.defaultAssetPath!,
          );
          clementCh3Id = clementData.sections[2].id;
          // Save 2 favorites for 1 Clement (Ch. 1 & Ch. 3) + 1 for Confessions
          await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: clementBook.id,
              sectionIndex: 0,
              nodeId: '${clementData.sections[0].id}_0',
              textPreview: 'Chapter 1, §1\nClement Ch1 favorite snippet',
              createdAt: DateTime(2026, 1, 1),
            ),
          );
          await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: clementBook.id,
              sectionIndex: 2,
              nodeId: '${clementCh3Id}_0',
              textPreview: 'Chapter 3, §1\nClement Ch3 favorite snippet',
              createdAt: DateTime(2026, 1, 2),
            ),
          );
          await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: confessionsBook.id,
              sectionIndex: 0,
              nodeId: 'book8:sec_conf_8_1_0',
              textPreview: 'Book VIII, Chapter 1\nOther book secret favorite',
              createdAt: DateTime(2026, 1, 3),
            ),
          );
          // Save 1 comment for 1 Clement and 1 for Confessions
          await testDb.saveComment(
            UserCommentsCompanion.insert(
              documentId: clementBook.id,
              sectionIndex: 0,
              nodeId: '${clementData.sections[0].id}_0',
              commentText: 'My Clement reflection',
              createdAt: DateTime(2026, 1, 1),
            ),
          );
          await testDb.saveComment(
            UserCommentsCompanion.insert(
              documentId: confessionsBook.id,
              sectionIndex: 0,
              nodeId: 'book8:sec_conf_8_1_0',
              commentText: 'Other book secret comment',
              createdAt: DateTime(2026, 1, 2),
            ),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Floating FAB is removed; AppBar Notes & Favorites button is present
        expect(find.byKey(const Key('library_notes_fab')), findsNothing);
        final notesBtn = find.byKey(const Key('library_reader_notes_button'));
        expect(notesBtn, findsOneWidget);

        // Open Notes & Favorites -> shows ONLY 1 Clement items, NOT Confessions
        await tester.tap(notesBtn);
        await tester.pumpAndSettle();

        expect(find.byType(BibleNotesScreen), findsOneWidget);
        expect(find.text('Notes & Favorites'), findsOneWidget);
        expect(
          find.textContaining('Clement Ch1 favorite snippet'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Clement Ch3 favorite snippet'),
          findsOneWidget,
        );
        expect(find.text('My Clement reflection'), findsOneWidget);
        expect(find.textContaining('Other book secret favorite'), findsNothing);
        expect(find.text('Other book secret comment'), findsNothing);

        // Deleting Ch. 1 favorite shows confirmation dialog and must NOT leak Confessions!
        final ch1DeleteButton = find.descendant(
          of: find
              .ancestor(
                of: find.textContaining('Clement Ch1 favorite snippet'),
                matching: find.byType(Card),
              )
              .first,
          matching: find.byIcon(Icons.delete_outline),
        );
        await tester.ensureVisible(ch1DeleteButton);
        await tester.tap(ch1DeleteButton);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Clement Ch1 favorite snippet'),
          findsNothing,
        );
        expect(find.textContaining('Other book secret favorite'), findsNothing);

        // Notes filter chip shows ONLY 1 Clement comment, NOT Confessions
        await tester.tap(find.byKey(const Key('filter_notes_chip')));
        await tester.pumpAndSettle();
        expect(find.text('My Clement reflection'), findsOneWidget);
        expect(find.text('Other book secret comment'), findsNothing);

        // Switch to Favorites filter chip and tap Ch. 3 favorite -> jumps IN-PLACE
        await tester.tap(find.byKey(const Key('filter_favorites_chip')));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Clement Ch3 favorite snippet'));
        await tester.pumpAndSettle();

        expect(find.text('Chapter 3'), findsOneWidget);
        expect(find.text('Section 3 of 65'), findsOneWidget);
        // Must still have only 1 LibraryReaderScreen on the navigator stack
        expect(find.byType(LibraryReaderScreen), findsOneWidget);
      },
    );

    testWidgets(
      '5. Font size adjusted in LibraryReaderScreen persists via UserSettings and restores on reopen; out-of-range values clamp safely',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(clementBook.defaultAssetPath!);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Open Text Options sheet and drag slider to increase fontSize
        await tester.tap(find.byTooltip('Text Options'));
        await tester.pumpAndSettle();
        expect(find.text('Font Size: 16 pt'), findsOneWidget);

        final slider = tester.widget<Slider>(find.byType(Slider));
        slider.onChanged!(22.0);
        await tester.pumpAndSettle();
        expect(find.text('Font Size: 22 pt'), findsOneWidget);

        // Close sheet and verify UserSettingsController + DB persisted 22.0
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(UserSettingsController.instance.value.fontSize, equals(22.0));
        final savedSettings = await tester.runAsync(
          () => testDb.getUserSettings(),
        );
        expect(savedSettings?.fontSize, equals(22.0));

        // Dispose and reopen LibraryReaderScreen -> restores persisted 22.0
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        UserSettingsController.instance.resetForTesting();

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final sectionView = tester.widget<LibrarySectionView>(
          find.byType(LibrarySectionView),
        );
        expect(sectionView.fontSize, equals(22.0));

        // ReaderTextOptionsSheet clamps out-of-range persisted fontSize safely
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ReaderTextOptionsSheet(
                fontSize: 48.0,
                onFontSizeChanged: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Font Size: 28 pt'), findsOneWidget);
      },
    );

    testWidgets(
      '6. showLibraryReaderFavoritesModal keeps modal open on partial delete, auto-closes on last delete, guards non-numeric IDs, and falls back header on leading newline',
      (tester) async {
        late int id1;
        late int id2;
        await tester.runAsync(() async {
          id1 = await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: clementBook.id,
              sectionIndex: 0,
              nodeId: 'sec_1_0',
              textPreview: 'First Header\nFirst saved snippet',
              createdAt: DateTime(2026, 1, 1),
            ),
          );
          id2 = await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: clementBook.id,
              sectionIndex: 0,
              nodeId: 'sec_1_0',
              textPreview: '\nLeading newline snippet',
              createdAt: DateTime(2026, 1, 2),
            ),
          );
        });

        int changedCalls = 0;
        final bookmarks = [
          ReaderBookmark(
            id: id1.toString(),
            documentId: clementBook.id,
            sectionIndex: 0,
            nodeId: 'sec_1_0',
            textPreview: 'First Header\nFirst saved snippet',
            timestamp: DateTime(2026, 1, 1),
          ),
          ReaderBookmark(
            id: id2.toString(),
            documentId: clementBook.id,
            sectionIndex: 0,
            nodeId: 'sec_1_0',
            textPreview: '\nLeading newline snippet',
            timestamp: DateTime(2026, 1, 2),
          ),
          ReaderBookmark(
            id: 'not-a-number',
            documentId: clementBook.id,
            sectionIndex: 0,
            nodeId: 'sec_1_0',
            textPreview: 'Corrupt ID Header\nNon-numeric snippet',
            timestamp: DateTime(2026, 1, 3),
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => showLibraryReaderFavoritesModal(
                    context: ctx,
                    title: 'Passage Fallback Title',
                    bookmarks: bookmarks,
                    onFavoritesChanged: () {
                      changedCalls++;
                    },
                  ),
                  child: const Text('Open Favorites'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Favorites'));
        await tester.pumpAndSettle();

        // Leading-newline item should fall back to modal title instead of blank header
        expect(find.text('Passage Fallback Title'), findsNWidgets(2));
        expect(find.text('First saved snippet'), findsOneWidget);
        expect(find.text('Leading newline snippet'), findsOneWidget);
        expect(find.text('Non-numeric snippet'), findsOneWidget);

        // Attempt deleting non-numeric ID -> safely ignored (item remains, callback not called)
        await tester.tap(find.byTooltip('Remove Favorite').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect(changedCalls, equals(0));
        expect(find.text('Non-numeric snippet'), findsOneWidget);

        // Delete first numeric bookmark -> modal stays open with remaining items
        await tester.tap(find.byTooltip('Remove Favorite').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect(changedCalls, equals(1));
        expect(find.text('First saved snippet'), findsNothing);
        expect(find.text('Leading newline snippet'), findsOneWidget);

        // Delete second numeric bookmark -> still 1 non-numeric item remains
        await tester.tap(find.byTooltip('Remove Favorite').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect(changedCalls, equals(2));
        expect(find.text('Leading newline snippet'), findsNothing);
        expect(find.text('Non-numeric snippet'), findsOneWidget);

        // Close modal via close icon and verify single-item auto-close
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(find.text('Non-numeric snippet'), findsNothing);
      },
    );

    testWidgets(
      '7. Rapid double-tap on Notes FAB opens single sheet and Notes sheet jumps across volumes and legacy volume-less series annotations',
      (tester) async {
        final vol1 = confessionsBook.volumes!.first;
        final vol8 = confessionsBook.volumes![7];
        late String vol1Sec0Id;
        late String vol8Sec1Id;

        await tester.runAsync(() async {
          final vol8Data = await LibraryHelper.loadBookData(vol8.assetPath);
          final vol1Data = await LibraryHelper.loadBookData(vol1.assetPath);
          vol1Sec0Id = vol1Data.sections[0].id;
          vol8Sec1Id = vol8Data.sections[1].id;

          // Legacy volume-less favorite (no ':' prefix) targeting default volume (Book I), Section 0
          await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: confessionsBook.id,
              sectionIndex: 0,
              nodeId: '${vol1Sec0Id}_0',
              textPreview: 'Book I, Ch 1\nLegacy volume-less snippet',
              createdAt: DateTime(2026, 1, 2),
            ),
          );
          // Explicit cross-volume favorite targeting Book VIII, Section 1
          await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: confessionsBook.id,
              sectionIndex: 1,
              nodeId: '${vol8.volumeKey}:${vol8Sec1Id}_0',
              textPreview: 'Book VIII, Ch 2\nCross-volume favorite snippet',
              createdAt: DateTime(2026, 1, 1),
            ),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: confessionsBook,
              initialAssetPath: vol8.assetPath,
              initialVolumeKey: vol8.volumeKey,
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Verify we start on Book VIII
        expect(find.textContaining('Book VIII'), findsWidgets);

        // Rapid double-tap on AppBar Notes button -> only 1 BibleNotesScreen should mount
        final notesBtn = find.byKey(const Key('library_reader_notes_button'));
        expect(notesBtn, findsOneWidget);
        await tester.tap(notesBtn);
        await tester.tap(notesBtn, warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(find.byType(BibleNotesScreen), findsOneWidget);

        // Tap legacy volume-less favorite while on Book VIII -> switches back to default volume (Book I)
        await tester.tap(find.textContaining('Legacy volume-less snippet'));
        await tester.pumpAndSettle();
        expect(find.byType(BibleNotesScreen), findsNothing);
        expect(find.textContaining('Book I'), findsWidgets);
        expect(find.textContaining('Section 1 of'), findsOneWidget);

        // Now jump from Book I -> Book VIII, Section 2 via explicit volume-prefixed favorite
        await tester.tap(find.byKey(const Key('library_reader_notes_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Cross-volume favorite snippet'));
        await tester.pumpAndSettle();
        expect(find.byType(BibleNotesScreen), findsNothing);
        expect(find.textContaining('Book VIII'), findsWidgets);
        expect(find.textContaining('Section 2 of'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '8. ReaderTextOptionsSheet handles NaN/didUpdateWidget safely and LibraryReaderScreen syncs live UserSettingsController fontSize updates',
      (tester) async {
        // Part A: NaN & didUpdateWidget clamping on ReaderTextOptionsSheet
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ReaderTextOptionsSheet(
                fontSize: double.nan,
                onFontSizeChanged: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Font Size: 16 pt'), findsOneWidget);

        // Update widget with a narrower maxFontSize -> must re-clamp cleanly
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ReaderTextOptionsSheet(
                fontSize: 24.0,
                minFontSize: 12.0,
                maxFontSize: 20.0,
                onFontSizeChanged: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Font Size: 20 pt'), findsOneWidget);

        // Part B: Live UserSettingsController update propagates to LibraryReaderScreen
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(clementBook.defaultAssetPath!);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          tester
              .widget<LibrarySectionView>(find.byType(LibrarySectionView))
              .fontSize,
          equals(16.0),
        );

        await tester.runAsync(() async {
          await UserSettingsController.instance.mutate((s) {
            s.fontSize = 24.0;
          });
        });
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<LibrarySectionView>(find.byType(LibrarySectionView))
              .fontSize,
          equals(24.0),
        );
      },
    );

    testWidgets(
      '9. Legacy volume-less series bookmarks appear on default volume (Baltimore No. 1) and do not leak onto other volumes sharing section IDs (No. 2)',
      (tester) async {
        final baltimoreBook = LibraryHelper.getCatalog().firstWhere(
          (b) => b.id == 'baltimore_catechism',
        );
        final vol1 = baltimoreBook.volumes![0];
        final vol2 = baltimoreBook.volumes![1];
        late int vol1Idx;
        late int vol2Idx;

        await tester.runAsync(() async {
          final v1Data = await LibraryHelper.loadBookData(vol1.assetPath);
          final v2Data = await LibraryHelper.loadBookData(vol2.assetPath);
          final v2Ids = {
            for (var i = 0; i < v2Data.sections.length; i++)
              v2Data.sections[i].id: i,
          };
          String? sharedSecId;
          for (var i = 0; i < v1Data.sections.length; i++) {
            final secId = v1Data.sections[i].id;
            if (v2Ids.containsKey(secId) &&
                v1Data.sections[i].content.isNotEmpty) {
              sharedSecId = secId;
              vol1Idx = i;
              vol2Idx = v2Ids[secId]!;
              break;
            }
          }
          expect(sharedSecId, isNotNull);

          // Save legacy volume-less bookmark (no volumeKey prefix)
          await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: baltimoreBook.id,
              sectionIndex: vol1Idx,
              nodeId: '${sharedSecId}_0',
              textPreview: 'Legacy Baltimore No. 1 favorite',
              createdAt: DateTime(2026, 1, 1),
            ),
          );
        });

        // Open Volume 2 on the shared section -> legacy bookmark must NOT leak here
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              key: ValueKey(vol2.volumeKey),
              bookItem: baltimoreBook,
              initialAssetPath: vol2.assetPath,
              initialVolumeKey: vol2.volumeKey,
              initialSectionIndex: vol2Idx,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(ReaderAnnotationChip), findsNothing);

        // Open Volume 1 (default volume) on the same section -> legacy bookmark MUST appear
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              key: ValueKey(vol1.volumeKey),
              bookItem: baltimoreBook,
              initialAssetPath: vol1.assetPath,
              initialVolumeKey: vol1.volumeKey,
              initialSectionIndex: vol1Idx,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(ReaderAnnotationChip), findsOneWidget);
      },
    );

    testWidgets(
      '10. RosaryScreen deep link (null fontSize) loads persisted fontSize asynchronously and syncs live updates',
      (tester) async {
        // Persist fontSize = 23.0 in DB while UserSettingsController is uninitialized (defaults to 16.0)
        await tester.runAsync(() async {
          await testDb.saveUserSettings(UserSettings(fontSize: 23.0));
        });
        UserSettingsController.instance.resetForTesting();

        final testPrayers = [
          Prayer.mock(
            id: 'sign_of_the_cross',
            defaultTitle: 'Sign of the Cross',
            translations: {
              PrayerLanguage.english: [
                PrayerTranslation(
                  title: 'Sign of the Cross',
                  subtitle: 'Standard',
                  text: 'In the name of the Father...',
                  sourceName: 'Test',
                  sourceUrl: 'https://example.com',
                ),
              ],
            },
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: RosaryScreen(
              prayers: testPrayers,
              primaryLanguage: PrayerLanguage.english,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<PrayerCard>(find.byType(PrayerCard)).fontSize,
          equals(23.0),
        );

        // Live update via UserSettingsController propagates to mounted RosaryScreen
        await tester.runAsync(() async {
          await UserSettingsController.instance.mutate((s) {
            s.fontSize = 26.0;
          });
        });
        await tester.pumpAndSettle();

        expect(
          tester.widget<PrayerCard>(find.byType(PrayerCard)).fontSize,
          equals(26.0),
        );
      },
    );

    testWidgets(
      '11. Book-scoped Notes & Favorites shows book-specific empty state when only other books have annotations and widens via breadcrumb',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(clementBook.defaultAssetPath!);
          await testDb.saveLibraryBookmark(
            LibraryBookmarksCompanion.insert(
              documentId: confessionsBook.id,
              sectionIndex: 0,
              nodeId: 'book8:sec_conf_8_1_0',
              textPreview: 'Confessions only favorite',
              createdAt: DateTime(2026, 1, 1),
            ),
          );
          await testDb.saveComment(
            UserCommentsCompanion.insert(
              documentId: confessionsBook.id,
              sectionIndex: 0,
              nodeId: 'book8:sec_conf_8_1_0',
              commentText: 'Confessions only comment',
              createdAt: DateTime(2026, 1, 1),
            ),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.byKey(const Key('library_reader_notes_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('No notes or favorites in ${clementBook.title}.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('filter_notes_chip')));
        await tester.pumpAndSettle();
        expect(find.text('No notes in ${clementBook.title}.'), findsOneWidget);

        // Tapping the Library breadcrumb widens scope to All Library
        await tester.tap(find.byKey(const Key('breadcrumb_library')));
        await tester.pumpAndSettle();
        expect(find.text('Confessions only comment'), findsOneWidget);
      },
    );

    testWidgets(
      '12. LibrarySectionView styles scholastic lead-ins, preserves interactive Scripture chips, and omits Q. N on Summa headings',
      (tester) async {
        final summaSection = BookSection(
          id: 'q_2',
          title: 'Question 2 — The Existence of God',
          subtitle: 'Treatise on the One God',
          content: [
            ContentItem(
              type: 'heading',
              articleNumber: 3,
              text: 'Article 3 — Whether God exists?',
            ),
            ContentItem(
              type: 'text',
              text: 'Objection 1: It seems that God does not exist.',
            ),
            ContentItem(
              type: 'text',
              text:
                  'On the contrary, It is said in the person of God: "I am Who am" (Ex. 3:14).',
            ),
            ContentItem(
              type: 'text',
              text:
                  'I answer that, The existence of God can be proved in five ways.',
            ),
            ContentItem(
              type: 'text',
              text:
                  'Reply to Objections 1 and 2: As Augustine says, God is supreme good.',
            ),
          ],
        );

        // Selection citation formatting must NOT inject `Q. 3` for Summa headings
        final secSelection = LibraryReaderAdapter.formatSectionSelection(
          section: summaSection,
          startIndex: 0,
          endIndex: 0,
          volumeTitle: 'Summa Theologiae (Prima Pars)',
        );
        expect(secSelection.citation, isNot(contains('Q. 3')));

        final segmented = LibraryPassageSegmenter.segmentSection(summaSection);
        final dispSelection = LibraryReaderAdapter.formatDisplayRowSelection(
          segmentedSection: segmented,
          startDisplayIndex: 0,
          endDisplayIndex: 0,
          volumeTitle: 'Summa Theologiae (Prima Pars)',
        );
        expect(dispSelection.citation, isNot(contains('Q. 3')));

        BibleCitation? tappedCitation;
        final theme = ThemeData.light(useMaterial3: true);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: LibrarySectionView(
                  section: summaSection,
                  fontSize: 16,
                  verseSystem: 'vulgate',
                  onShowCrossRefModal: (_) {},
                  onShowScriptureModal: (c) => tappedCitation = c,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify bold colored scholastic lead-in TextSpans
        final richTexts = tester
            .widgetList<Text>(find.byType(Text))
            .where((t) => t.textSpan != null)
            .toList();
        bool hasLeadIn(String prefix, Color expectedColor) {
          for (final rt in richTexts) {
            final root = rt.textSpan;
            if (root is TextSpan && root.children != null) {
              for (final child in root.children!) {
                if (child is TextSpan &&
                    (child.text ?? '').startsWith(prefix) &&
                    child.style?.fontWeight == FontWeight.w700 &&
                    child.style?.color == expectedColor) {
                  return true;
                }
              }
            }
          }
          return false;
        }

        expect(hasLeadIn('Objection 1:', theme.colorScheme.secondary), isTrue);
        expect(
          hasLeadIn('On the contrary,', theme.colorScheme.primary),
          isTrue,
        );
        expect(hasLeadIn('I answer that,', theme.colorScheme.primary), isTrue);
        expect(
          hasLeadIn(
            'Reply to Objections 1 and 2:',
            theme.colorScheme.secondary,
          ),
          isTrue,
        );

        // Verify inline Scripture chip inside On the contrary is tappable
        final exChip = find.text('Exodus 3:14');
        expect(exChip, findsOneWidget);
        await tester.tap(exChip);
        await tester.pumpAndSettle();
        expect(tappedCitation, isNotNull);
        expect(tappedCitation!.bookName, equals('Exodus'));
        expect(tappedCitation!.chapter, equals(3));
        expect(tappedCitation!.verse, equals(14));
      },
    );
  });
}
