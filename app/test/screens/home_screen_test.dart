import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/missal_tab.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/library_tab.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:drift/native.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import '../test_helper.dart';

void main() {
  group('HomeScreen Widget', () {
    final mockPrayers = [
      Prayer.mock(
        id: 'sign_of_the_cross',
        defaultTitle: 'Sign of the Cross',
        hasAmen: true,
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Sign of the Cross',
              subtitle: 'Signum Crucis',
              text:
                  'In the name of the Father, and of the Son, and of the Holy Spirit.',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'our_father',
        defaultTitle: 'Our Father',
        hasAmen: true,
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Our Father',
              subtitle: "The Lord's Prayer (Traditional)",
              text:
                  'Our Father, who art in heaven,\nhallowed be thy name;\nthy kingdom come;\nthy will be done\non earth as it is in heaven.\n\nGive us this day our daily bread;\nand forgive us our trespasses\nas we forgive those who trespass against us;\nand lead us not into temptation,\nbut deliver us from evil.',
              sourceName:
                  'Compendium of the Catechism of the Catholic Church (Vatican)',
              sourceUrl: 'https://vatican.va',
            ),
            PrayerTranslation.mock(
              title: 'Our Father (Modern)',
              subtitle: "The Lord's Prayer (Modern)",
              text: 'Our Father in heaven, hallowed be your name...',
              sourceName: 'Vatican Modern',
              sourceUrl: 'https://vatican.va',
            ),
          ],
          PrayerLanguage.traditionalChinese: [
            PrayerTranslation.mock(
              title: '天主經',
              subtitle: 'Lord’s Prayer',
              text:
                  '我們的天父，願祢的名受顯揚；願祢的國來臨；願祢的旨意奉行在人間，如同在天上。求祢今天賞給我們日用的食糧；求祢寬恕我們的罪過，如同我們寬恕別人一樣；不要讓我們陷於誘惑；但救我們免於凶惡。',
              sourceName: 'Wikipedia',
              sourceUrl: 'https://wikipedia.org',
              chineseLines: [
                [
                  ChineseChar('我', 'wǒ'),
                  ChineseChar('們', 'men'),
                  ChineseChar('的', 'de'),
                  ChineseChar('天', 'tiān'),
                  ChineseChar('父', 'fù'),
                  ChineseChar('，', ''),
                ],
              ],
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'hail_mary',
        defaultTitle: 'Hail Mary',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Hail Mary',
              subtitle: 'Angelic Salutation',
              text: 'Hail Mary, full of grace...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'glory_be',
        defaultTitle: 'Glory Be',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Glory Be',
              subtitle: 'Doxology',
              text: 'Glory be to the Father...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'apostles_creed',
        defaultTitle: 'Apostles\' Creed',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Apostles\' Creed',
              subtitle: 'Profession of Faith',
              text: 'I believe in God, the Father almighty...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'fatima_prayer',
        defaultTitle: 'Fatima Prayer',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Fatima Prayer',
              subtitle: 'Decade Prayer',
              text: 'O my Jesus, forgive us our sins...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'hail_holy_queen',
        defaultTitle: 'Hail Holy Queen',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Hail Holy Queen',
              subtitle: 'Salve Regina',
              text: 'Hail, holy Queen, Mother of mercy...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'final_prayer_rosary',
        defaultTitle: 'Final Prayer',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Final Prayer',
              subtitle: 'Rosary Closing Prayer',
              text: 'O God, whose only begotten Son...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'confiteor',
        defaultTitle: 'Confiteor',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Confiteor',
              subtitle: 'I confess to almighty God',
              text: 'I confess to almighty God...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'gloria',
        defaultTitle: 'Gloria',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Gloria',
              subtitle: 'Glory to God in the Highest',
              text: 'Glory to God in the highest...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'nicene_creed',
        defaultTitle: 'Nicene Creed',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Nicene Creed',
              subtitle: 'Symbol of Faith',
              text: 'I believe in one God, the Father almighty...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'mass_greeting',
        defaultTitle: 'Greeting',
        category: 'liturgy',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Greeting',
              text:
                  'Priest: In the name of the Father...\nPeople: Amen.\n\nPriest: The Lord be with you.\nPeople: And with your spirit.',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'kyrie_eleison',
        defaultTitle: 'Kyrie Eleison',
        category: 'liturgy',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Kyrie Eleison',
              subtitle: 'Lord, Have Mercy',
              text: 'Lord, have mercy. Christ, have mercy. Lord, have mercy.',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'sanctus',
        defaultTitle: 'Sanctus',
        category: 'liturgy',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Sanctus',
              subtitle: 'Holy, Holy, Holy',
              text: 'Holy, Holy, Holy Lord God of hosts...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'sign_of_peace',
        defaultTitle: 'Sign of Peace',
        category: 'liturgy',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Sign of Peace',
              text:
                  'Priest: The peace of the Lord be with you always.\nPeople: And with your spirit.',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'agnus_dei',
        defaultTitle: 'Agnus Dei',
        category: 'liturgy',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Agnus Dei',
              subtitle: 'Lamb of God',
              text: 'Lamb of God, you take away the sins of the world...',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
      Prayer.mock(
        id: 'dismissal',
        defaultTitle: 'Blessing & Dismissal',
        category: 'liturgy',
        translations: {
          PrayerLanguage.english: [
            PrayerTranslation.mock(
              title: 'Concluding Blessing & Dismissal',
              text: 'Go forth, the Mass is ended.\nPeople: Thanks be to God.',
              sourceName: 'Vatican',
              sourceUrl: 'https://vatican.va',
            ),
          ],
        },
      ),
    ];

    late BibleDatabase testDb;

    setUp(() async {
      testDb = BibleDatabase(NativeDatabase.memory());
      BibleDatabaseHelper.db = testDb;
      await testDb.ensurePopulated();
      PrayerDatabase.mockPrayers = mockPrayers;
      PrayerDatabase.mockSettings = null;
      PrayerDatabase.resetCache();
    });

    tearDown(() async {
      TimeHelper.setCustomTime(null);
      PrayerDatabase.mockPrayers = null;
      PrayerDatabase.mockSettings = null;
      PrayerDatabase.resetCache();
      await testDb.close();
    });

    testWidgets('HomeScreen drawer opens and navigates to settings', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
        ),
      );
      await tester.pumpAndSettle();

      // Verify drawer is closed initially
      expect(find.byType(Drawer), findsNothing);

      // Open drawer using the menu icon
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      // Verify drawer is open
      expect(find.byType(Drawer), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Drawer), matching: find.text('Menu')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('drawer_search_tile')), findsOneWidget);
      expect(find.text('SACRAMENTS'), findsOneWidget);
      expect(find.text('DATABASES'), findsOneWidget);
      expect(find.text('Communion of Saints'), findsOneWidget);
      expect(find.text('Notes and Favorites'), findsOneWidget);
      expect(find.byKey(const Key('drawer_saints_tile')), findsOneWidget);
      expect(find.byKey(const Key('drawer_examination_tile')), findsOneWidget);
      expect(find.byKey(const Key('drawer_confirmation_tile')), findsOneWidget);
      expect(find.byKey(const Key('drawer_bible_notes_tile')), findsOneWidget);
      expect(find.byKey(const Key('drawer_settings_tile')), findsOneWidget);
      expect(find.byKey(const Key('drawer_version_tile')), findsOneWidget);

      // Verify exact top-to-bottom section ordering:
      // Search -> SACRAMENTS (Examination of Conscience, Confirmation Discernment)
      // -> DATABASES (Communion of Saints, Notes and Favorites) -> Settings
      final searchY = tester
          .getTopLeft(find.byKey(const Key('drawer_search_tile')))
          .dy;
      final sacramentsY = tester.getTopLeft(find.text('SACRAMENTS')).dy;
      final examinationY = tester
          .getTopLeft(find.byKey(const Key('drawer_examination_tile')))
          .dy;
      final confirmationY = tester
          .getTopLeft(find.byKey(const Key('drawer_confirmation_tile')))
          .dy;
      final databasesY = tester.getTopLeft(find.text('DATABASES')).dy;
      final saintsY = tester
          .getTopLeft(find.byKey(const Key('drawer_saints_tile')))
          .dy;
      final notesY = tester
          .getTopLeft(find.byKey(const Key('drawer_bible_notes_tile')))
          .dy;
      final settingsY = tester
          .getTopLeft(find.byKey(const Key('drawer_settings_tile')))
          .dy;
      expect(searchY, lessThan(sacramentsY));
      expect(sacramentsY, lessThan(examinationY));
      expect(examinationY, lessThan(confirmationY));
      expect(confirmationY, lessThan(databasesY));
      expect(databasesY, lessThan(saintsY));
      expect(saintsY, lessThan(notesY));
      expect(notesY, lessThan(settingsY));

      expect(
        find.descendant(
          of: find.byKey(const Key('drawer_version_tile')),
          matching: find.text('v0.0.0-dev'),
        ),
        findsOneWidget,
      );

      // Tap settings tile
      await tester.tap(find.byKey(const Key('drawer_settings_tile')));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byKey(const Key('settings_haptics_tile')), findsOneWidget);
    });

    testWidgets(
      'HomeScreen drawer Notes and Favorites tile navigates to unified BibleNotesScreen',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('drawer_bible_notes_tile')),
          findsOneWidget,
        );
        expect(find.text('Notes and Favorites'), findsOneWidget);

        await tester.tap(find.byKey(const Key('drawer_bible_notes_tile')));
        await tester.pumpAndSettle();

        expect(find.byType(BibleNotesScreen), findsOneWidget);
        expect(find.text('Notes & Favorites'), findsOneWidget);
      },
    );

    testWidgets(
      'Bible and Library tabs share standardized AppBar Notes & Favorites button without duplicate body button or FAB',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(
              initialDate: DateTime(2026, 7, 6),
              selectedTab: 2,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Bible tab: AppBar Notes & Favorites button, no floating FAB
        final bibleAppBarBtn = find.byKey(
          const Key('bible_notes_appbar_button'),
        );
        expect(bibleAppBarBtn, findsOneWidget);
        expect(find.byKey(const Key('bible_notes_fab')), findsNothing);
        expect(
          tester.widget<IconButton>(bibleAppBarBtn).tooltip,
          'Notes & Favorites',
        );

        await tester.tap(bibleAppBarBtn);
        await tester.pumpAndSettle();
        expect(find.byType(BibleNotesScreen), findsOneWidget);
        expect(find.text('Notes & Favorites'), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);

        // Pop back and switch to Library tab
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Library'));
        await tester.pumpAndSettle();

        // Library tab: single AppBar Notes & Favorites button, no duplicate body button
        final libAppBarBtn = find.byKey(
          const Key('library_saved_appbar_button'),
        );
        expect(libAppBarBtn, findsOneWidget);
        expect(find.byKey(const Key('library_saved_button')), findsNothing);
        expect(
          tester.widget<IconButton>(libAppBarBtn).tooltip,
          'Notes & Favorites',
        );

        await tester.tap(libAppBarBtn);
        await tester.pumpAndSettle();
        expect(find.byType(BibleNotesScreen), findsOneWidget);
        expect(find.byKey(const Key('breadcrumb_library')), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen drawer examination tile navigates to ExaminationOfConscienceScreen',
      (tester) async {
        ExaminationDraftController.skipPersistenceForTesting = true;
        ExaminationDraftController.instance.resetForTesting();
        addTearDown(() {
          ExaminationDraftController.skipPersistenceForTesting = false;
          ExaminationDraftController.instance.resetForTesting();
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('drawer_examination_tile')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('drawer_examination_tile')));
        await tester.pumpAndSettle();

        expect(find.byType(ExaminationOfConscienceScreen), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen drawer confirmation tile navigates to ConfirmationDiscernmentScreen',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('drawer_confirmation_tile')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('drawer_confirmation_tile')));
        await tester.pumpAndSettle();

        expect(find.byType(ConfirmationDiscernmentScreen), findsOneWidget);
      },
    );

    testWidgets(
      'renders initial tab (Missal), launches Rosary via FAB on Prayers tab, and navigates tabs',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle(); // Let database load

        // Verify app bar and header are present
        expect(find.text('Twelve Stars'), findsOneWidget);

        // Verify initial tab is Missal
        expect(find.text('Mass Missal'), findsOneWidget);

        // Verify navigation items
        expect(find.text('Missal'), findsWidgets);
        expect(find.text('Prayers'), findsWidgets);
        expect(find.text('Bible'), findsWidgets);
        expect(find.text('Library'), findsWidgets);

        // Switch to the Prayers tab
        await tester.tap(find.text('Prayers').last);
        await tester.pumpAndSettle();

        // Verify default prayers are loaded in English initially
        expect(find.text('Our Father'), findsOneWidget);
        expect(find.text('Hail Mary', skipOffstage: false), findsOneWidget);

        // Verify Devotions speed-dial FAB is present on Prayers tab
        expect(find.text('Devotions'), findsOneWidget);

        // Expand Devotions FAB to reveal Novenas and Start Rosary
        await tester.tap(find.text('Devotions'));
        await tester.pumpAndSettle();
        expect(find.text('Novenas'), findsOneWidget);
        expect(find.text('Start Rosary'), findsOneWidget);

        // Tap Start Rosary from the speed-dial menu
        await tester.tap(find.text('Start Rosary'));
        await tester.pumpAndSettle();

        // We should now be on the Rosary Screen
        expect(find.text('Select Mysteries'), findsOneWidget);
        expect(find.text('Sign of the Cross'), findsWidgets);

        // Tap the back arrow in the AppBar to pop the Rosary Screen
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // We should be back on the Home/Prayers screen
        expect(find.text('Devotions'), findsOneWidget);
        expect(find.text('Our Father'), findsOneWidget);

        // Switch to the Missal tab
        await tester.tap(find.text('Missal').last);
        await tester.pumpAndSettle();
        expect(find.text('Mass Missal'), findsOneWidget);

        // Switch to the Bible tab
        await tester.tap(find.text('Bible').last);
        await tester.pumpAndSettle();
        expect(find.textContaining('In the beginning'), findsOneWidget);
      },
    );

    testWidgets('changes language of prayer in dropdown', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
        ),
      );
      await tester.pumpAndSettle(); // Let database load

      // Switch to Prayers tab
      await tester.tap(find.text('Prayers').last);
      await tester.pumpAndSettle();

      // Tap title bar translate button to expand language selector
      await tester.tap(find.byIcon(Icons.translate_outlined));
      await tester.pumpAndSettle();

      // Select dropdown for Our Father
      final dropdownFinder = find.byType(DropdownButton<PrayerLanguage>).first;
      await tester.tap(dropdownFinder);
      await tester.pumpAndSettle();

      // Tap Traditional Chinese (nativeName '繁體中文')
      final chineseItemFinder = find.text('繁體中文').last;
      await tester.tap(chineseItemFinder);
      await tester.pumpAndSettle();

      // Title should change to '天主經'
      expect(find.text('天主經'), findsOneWidget);
      expect(find.text('wǒ'), findsWidgets);
    });

    testWidgets(
      'global search button appears on all tabs and opens unified SearchScreen pre-filtered to active tab',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        // Missal tab has global search button
        expect(
          find.byKey(const Key('global_search_appbar_button')),
          findsOneWidget,
        );

        // Switch to Prayers tab -> tapping search opens SearchScreen pre-filtered to Prayers
        await tester.tap(find.text('Prayers').last);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('global_search_appbar_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('global_search_appbar_button')));
        await tester.pumpAndSettle();

        expect(find.byType(SearchScreen), findsOneWidget);
        expect(find.byKey(const Key('unified_search_field')), findsOneWidget);
        final prayersChip = tester.widget<FilterChip>(
          find.byKey(const Key('search_corpus_prayer_chip')),
        );
        expect(prayersChip.selected, isTrue);

        // Navigate back to HomeScreen
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.byType(SearchScreen), findsNothing);
        expect(find.text('Twelve Stars'), findsOneWidget);

        // Switch to Bible tab -> search opens pre-filtered to Bible
        await tester.tap(find.text('Bible').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('global_search_appbar_button')));
        await tester.pumpAndSettle();
        final bibleChip = tester.widget<FilterChip>(
          find.byKey(const Key('search_corpus_bible_chip')),
        );
        expect(bibleChip.selected, isTrue);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Switch to Library tab -> search opens pre-filtered to Library
        await tester.tap(find.text('Library').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('global_search_appbar_button')));
        await tester.pumpAndSettle();
        final libraryChip = tester.widget<FilterChip>(
          find.byKey(const Key('search_corpus_library_chip')),
        );
        expect(libraryChip.selected, isTrue);
      },
    );

    testWidgets('toggles language selector widget via title bar button', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
        ),
      );
      await tester.pumpAndSettle();

      // Initially, language selector is hidden
      expect(find.text('Primary Language'), findsNothing);
      expect(find.text('Secondary Language'), findsNothing);

      // Tap title bar translate button to show language selectors
      await tester.tap(find.byIcon(Icons.translate_outlined));
      await tester.pumpAndSettle();

      // Language selector should now be visible
      expect(find.text('Primary Language'), findsOneWidget);
      expect(find.text('Secondary Language'), findsOneWidget);

      // Tap title bar translate button again to hide language selectors
      await tester.tap(find.byIcon(Icons.translate));
      await tester.pumpAndSettle();

      // Language selector should be hidden again
      expect(find.text('Primary Language'), findsNothing);
      expect(find.text('Secondary Language'), findsNothing);
    });

    testWidgets(
      'pushes content down when at top of page and preserves scroll viewport when scrolled down',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Prayers tab
        await tester.tap(find.text('Prayers').last);
        await tester.pumpAndSettle();

        final scrollableFinder = find.byType(Scrollable).first;
        final scrollState = tester.state<ScrollableState>(scrollableFinder);

        // 1. At top of page: initial scroll offset is 0.0
        expect(scrollState.position.pixels, equals(0.0));

        // Tap translate button to expand language selector while at top
        await tester.tap(find.byIcon(Icons.translate_outlined));
        await tester.pumpAndSettle();

        // Language selector is visible at top of scroll view and scroll offset stays at 0.0 (pushing prayers down)
        expect(find.text('Primary Language'), findsOneWidget);
        expect(scrollState.position.pixels, equals(0.0));

        // Close language selector
        await tester.tap(find.byIcon(Icons.translate));
        await tester.pumpAndSettle();
        expect(find.text('Primary Language'), findsNothing);

        // 2. Scroll down by 200px
        await tester.drag(scrollableFinder, const Offset(0, -200));
        await tester.pumpAndSettle();
        final offsetBefore = scrollState.position.pixels;
        expect(offsetBefore, greaterThan(5.0));

        // Tap translate button to open selector while scrolled down
        await tester.tap(find.byIcon(Icons.translate_outlined));
        await tester.pumpAndSettle();

        // Language selector space created at top, scroll offset increased to preserve viewport contents
        final offsetAfter = scrollState.position.pixels;
        expect(offsetAfter, greaterThan(offsetBefore));

        // Scroll back to top (0.0) -> language selector is sitting at top of page
        await tester.drag(scrollableFinder, const Offset(0, 500));
        await tester.pumpAndSettle();
        expect(scrollState.position.pixels, equals(0.0));
        expect(find.text('Primary Language'), findsOneWidget);
      },
    );

    testWidgets('persists primary/compare languages and version selections', (
      tester,
    ) async {
      final initialSettings = UserSettings(
        primaryLanguageCode: 'english',
        compareLanguageCode: 'latin',
        preferredVersions: [],
      );
      PrayerDatabase.mockSettings = initialSettings;

      await tester.pumpWidget(
        buildTestableWidget(
          child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Prayers tab
      await tester.tap(find.text('Prayers').last);
      await tester.pumpAndSettle();

      // Tap title bar translate button to expand language selector
      await tester.tap(find.byIcon(Icons.translate_outlined));
      await tester.pumpAndSettle();

      // 1. Verify dropdown selects Traditional Chinese and saves to mockSettings
      final dropdownFinder = find.byType(DropdownButton<PrayerLanguage>).first;
      await tester.tap(dropdownFinder);
      await tester.pumpAndSettle();

      final chineseItemFinder = find.text('繁體中文').last;
      await tester.tap(chineseItemFinder);
      await tester.pumpAndSettle();

      expect(
        PrayerDatabase.mockSettings?.primaryLanguageCode,
        'traditionalChinese',
      );

      // 2. Load settings with an existing version preference and verify it is rendered
      final persistedSettings = UserSettings(
        primaryLanguageCode: 'english',
        compareLanguageCode: 'latin',
        preferredVersions: [PrayerVersionPreference('our_father_english', 1)],
      );
      PrayerDatabase.mockSettings = persistedSettings;

      await tester.pumpWidget(
        buildTestableWidget(
          child: HomeScreen(
            key: const Key('persisted'),
            initialDate: DateTime(2026, 7, 6),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Prayers tab
      await tester.tap(find.text('Prayers').last);
      await tester.pumpAndSettle();

      expect(find.text('Our Father (Modern)'), findsOneWidget);

      // 3. Swipe left to change version back to index 0, and verify it updates the persisted preference
      await tester.fling(
        find.text('Our Father (Modern)'),
        const Offset(-400.0, 0.0),
        1000.0,
      );
      await tester.pumpAndSettle();

      final pref = PrayerDatabase.mockSettings?.preferredVersions?.firstWhere(
        (p) => p.key == 'our_father_english',
      );
      expect(pref?.versionIndex, 0);
    });

    testWidgets(
      'clears secondary language via X clear button and None dropdown option',
      (tester) async {
        final initialSettings = UserSettings(
          primaryLanguageCode: 'english',
          compareLanguageCode: 'latin',
        );
        PrayerDatabase.mockSettings = initialSettings;

        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        // Tap title bar translate button to expand language selector
        await tester.tap(find.byIcon(Icons.translate_outlined));
        await tester.pumpAndSettle();

        // Verify clear button is visible
        final clearButtonFinder = find.byKey(
          const ValueKey('clear_secondary_language'),
        );
        expect(clearButtonFinder, findsOneWidget);

        // Tap clear button
        await tester.tap(clearButtonFinder);
        await tester.pumpAndSettle();

        expect(PrayerDatabase.mockSettings?.compareLanguageCode, 'none');

        // Select Spanish in secondary dropdown
        final secondaryDropdownFinder = find
            .byType(DropdownButton<PrayerLanguage?>)
            .last;
        await tester.tap(secondaryDropdownFinder);
        await tester.pumpAndSettle();

        final spanishItemFinder = find.text('Español').last;
        await tester.tap(spanishItemFinder);
        await tester.pumpAndSettle();

        expect(PrayerDatabase.mockSettings?.compareLanguageCode, 'spanish');
      },
    );

    testWidgets('swaps primary and secondary languages via swap button', (
      tester,
    ) async {
      final initialSettings = UserSettings(
        primaryLanguageCode: 'english',
        compareLanguageCode: 'latin',
      );
      PrayerDatabase.mockSettings = initialSettings;

      await tester.pumpWidget(
        buildTestableWidget(
          child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
        ),
      );
      await tester.pumpAndSettle();

      // Tap title bar translate button to expand language selector
      await tester.tap(find.byIcon(Icons.translate_outlined));
      await tester.pumpAndSettle();

      // Tap swap button
      await tester.tap(find.byIcon(Icons.swap_horiz));
      await tester.pumpAndSettle();

      expect(PrayerDatabase.mockSettings?.primaryLanguageCode, 'latin');
      expect(PrayerDatabase.mockSettings?.compareLanguageCode, 'english');
    });

    testGoldens(
      'HomeScreen language selector floating card maintains constant size when secondary language is set vs None',
      (tester) async {
        TimeHelper.setCustomTime(DateTime(2026, 7, 6));

        await tester.pumpWidgetBuilder(
          HomeScreen(initialDate: DateTime(2026, 7, 6)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(400, 800),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        // Tap title bar translate button to expand language selector card
        await tester.tap(find.byIcon(Icons.translate_outlined));
        await tester.pumpAndSettle();

        // Golden 1: Language selector card expanded with Secondary Language (Latin)
        await screenMatchesGolden(
          tester,
          'home_screen_language_selector_expanded_golden',
        );

        // Tap clear button to clear Secondary Language
        await tester.tap(
          find.byKey(const ValueKey('clear_secondary_language')),
        );
        await tester.pumpAndSettle();

        // Golden 2: Language selector card expanded with Secondary Language set to None (verifies constant card size!)
        await screenMatchesGolden(
          tester,
          'home_screen_language_selector_none_golden',
        );
      },
    );

    testGoldens('HomeScreen renders correctly in all tabs', (tester) async {
      TimeHelper.setCustomTime(DateTime(2026, 7, 6));
      // 1. Initial Missal tab golden
      await tester.pumpWidgetBuilder(
        HomeScreen(initialDate: DateTime(2026, 7, 6)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(400, 800),
      );
      await tester.pump(); // Start database loading
      await tester.pumpAndSettle(); // Let database load
      await screenMatchesGolden(tester, 'home_screen_missal_tab_golden');

      // 2. Missal tab with Language Selector expanded golden
      await tester.tap(find.byIcon(Icons.translate_outlined));
      await tester.pumpAndSettle();
      await screenMatchesGolden(
        tester,
        'home_screen_missal_tab_language_selector_golden',
      );
      // Close language selector for subsequent steps
      await tester.tap(find.byIcon(Icons.translate));
      await tester.pumpAndSettle();

      // 3. Prayers tab golden (with Start Rosary FAB!)
      await tester.tap(find.text('Prayers').last);
      await tester.pumpAndSettle();
      await screenMatchesGolden(tester, 'home_screen_prayers_tab_golden');

      // 4. Search active golden
      // Tap search button to open search
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await screenMatchesGolden(tester, 'home_screen_search_active_golden');

      // 5. Search empty state golden
      // Enter search query with no results
      await tester.enterText(find.byType(TextField), 'nonexistentprayer');
      await tester.pumpAndSettle();
      await screenMatchesGolden(tester, 'home_screen_search_empty_golden');
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
    });

    testGoldens('HomeScreen drawer menu renders correctly', (tester) async {
      TimeHelper.setCustomTime(DateTime(2026, 7, 6));
      await tester.pumpWidgetBuilder(
        HomeScreen(initialDate: DateTime(2026, 7, 6)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(400, 800),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      // Open drawer using the menu icon
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      // Verify drawer is open with expected items
      expect(find.byType(Drawer), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Drawer), matching: find.text('Menu')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('drawer_saints_tile')), findsOneWidget);
      expect(find.byKey(const Key('drawer_settings_tile')), findsOneWidget);
      expect(find.byKey(const Key('drawer_version_tile')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('drawer_version_tile')),
          matching: find.text('v0.0.0-dev'),
        ),
        findsOneWidget,
      );

      // Golden: Drawer / Hamburger menu open state
      await screenMatchesGolden(tester, 'home_screen_drawer_golden');
    });

    testWidgets('HomeScreen opens font size options modal and adjusts slider', (
      tester,
    ) async {
      TimeHelper.setCustomTime(DateTime(2026, 7, 6));
      await tester.pumpWidget(
        buildTestableWidget(
          child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
        ),
      );
      await tester.pumpAndSettle();

      // Tap text_fields icon in title bar
      await tester.tap(find.byIcon(Icons.text_fields));
      await tester.pumpAndSettle();

      // Modal should display 'Reading Options' and 'Font Size: 16 pt'
      expect(find.text('Reading Options'), findsOneWidget);
      expect(find.text('Font Size: 16 pt'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);

      // Close modal
      Navigator.of(tester.element(find.text('Reading Options'))).pop();
      await tester.pumpAndSettle();
    });

    testGoldens(
      'widescreen layout renders NavigationRail and double-column prayer masonry list',
      (tester) async {
        TimeHelper.setCustomTime(DateTime(2026, 7, 6));
        await tester.pumpWidgetBuilder(
          HomeScreen(initialDate: DateTime(2026, 7, 6)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(1024, 768),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        // On widescreen (width >= 600):
        // 1. NavigationRail should be present, NavigationBar at bottom should not be present
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        // Golden: widescreen Missal tab (default tab) via NavigationRail
        expect(find.text('Mass Missal'), findsOneWidget);
        await screenMatchesGolden(
          tester,
          'home_screen_widescreen_missal_tab_golden',
        );

        // 2. Switch to Prayers tab
        await tester.tap(find.text('Prayers').last);
        await tester.pumpAndSettle();

        expect(find.byType(SliverCrossAxisGroup), findsOneWidget);

        // Double column prayer list should be present with correct column placement
        expect(find.text('Sign of the Cross'), findsOneWidget);
        expect(find.text('Our Father'), findsOneWidget);
        expect(find.text('Hail Mary', skipOffstage: false), findsOneWidget);

        // Verify left column items have a smaller X offset than right column items
        final signCrossOffset = tester.getTopLeft(
          find.text('Sign of the Cross'),
        );
        final ourFatherOffset = tester.getTopLeft(find.text('Our Father'));
        expect(signCrossOffset.dx, lessThan(ourFatherOffset.dx));

        // Golden: widescreen Prayers tab with NavigationRail and double-column layout
        await screenMatchesGolden(
          tester,
          'home_screen_widescreen_prayers_tab_golden',
        );
      },
    );

    testWidgets(
      'HomeScreen dynamically adapts between narrow and widescreen layouts on resize',
      (tester) async {
        TimeHelper.setCustomTime(DateTime(2026, 7, 6));

        // 1. Start with wide layout (>= 600px)
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Prayers tab to verify prayer masonry grid dynamic adaptation
        await tester.tap(find.text('Prayers').last);
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byType(SliverCrossAxisGroup), findsOneWidget);

        // 2. Resize dynamically to narrow layout (< 600px)
        tester.view.physicalSize = const Size(400, 800);
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsNothing);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(SliverCrossAxisGroup), findsNothing);

        // 3. Resize back to wide layout (>= 600px)
        tester.view.physicalSize = const Size(1024, 768);
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byType(SliverCrossAxisGroup), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen lazily evaluates tabs and only builds the active tab',
      (tester) async {
        TimeHelper.setCustomTime(DateTime(2026, 7, 6));

        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Initial active tab: Missal (tab 0)
        expect(find.byType(MissalTab), findsOneWidget);
        expect(find.byType(BibleTab), findsNothing);
        expect(find.byType(LibraryTab), findsNothing);
        expect(find.text('Sign of the Cross'), findsNothing);

        // Rebuild while on Missal tab
        await tester.pump();
        expect(find.byType(MissalTab), findsOneWidget);
        expect(find.byType(BibleTab), findsNothing);
        expect(find.byType(LibraryTab), findsNothing);
        expect(find.text('Sign of the Cross'), findsNothing);

        // 2. Switch to Prayers tab (tab 1)
        await tester.tap(find.text('Prayers').last);
        await tester.pumpAndSettle();

        expect(find.byType(MissalTab), findsNothing);
        expect(find.byType(BibleTab), findsNothing);
        expect(find.byType(LibraryTab), findsNothing);
        expect(find.text('Sign of the Cross'), findsOneWidget);

        // 3. Switch to Bible tab (tab 2)
        await tester.tap(find.text('Bible').last);
        await tester.pumpAndSettle();

        expect(find.byType(BibleTab), findsOneWidget);
        expect(find.byType(MissalTab), findsNothing);
        expect(find.byType(LibraryTab), findsNothing);
        expect(find.text('Sign of the Cross'), findsNothing);

        // 4. Switch to Library tab (tab 3)
        await tester.tap(find.text('Library').last);
        await tester.pumpAndSettle();

        expect(find.byType(LibraryTab), findsOneWidget);
        expect(find.byType(MissalTab), findsNothing);
        expect(find.byType(BibleTab), findsNothing);
        expect(find.text('Sign of the Cross'), findsNothing);
      },
    );
  });
}
