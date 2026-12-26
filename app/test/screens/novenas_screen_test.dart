import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/notification_service.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/novena_detail_screen.dart';
import 'package:twelve_stars/screens/novenas_screen.dart';
import 'package:twelve_stars/widgets/prayers/devotions_speed_dial_fab.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';

class _NoopNotificationsPlugin extends Fake
    implements FlutterLocalNotificationsPlugin {
  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async => true;

  @override
  Future<void> cancel({required int id, String? tag}) async {}

  @override
  Future<void> zonedSchedule({
    required int id,
    String? title,
    String? body,
    required dynamic scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
    bool uiLocalNotificationDateInterpretation = true,
  }) async {}
}

void main() {
  late BibleDatabase db;
  late List<Saint> realSaints;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Pre-populate asset caches outside FakeAsync so rootBundle I/O does not
    // stall widget tests.
    await NovenaDatabase.loadNovenas();
    realSaints = await SaintDatabase.loadSaints();
  });

  setUp(() async {
    NotificationService.mockPlugin = _NoopNotificationsPlugin();
    NotificationService.isInitialized = false;
    SaintDatabase.mockSaints = realSaints;
    PrayerDatabase.mockPrayers = [
      Prayer(
        prayerId: 'our_father',
        defaultTitle: 'Our Father',
        category: 'Basic',
        localizedTranslations: [
          LocalizedTranslations(
            languageCode: 'english',
            list: [
              PrayerTranslation(
                title: 'Our Father',
                text: 'Our Father, who art in heaven...',
              ),
            ],
          ),
        ],
      ),
      Prayer(
        prayerId: 'hail_mary',
        defaultTitle: 'Hail Mary',
        category: 'Marian',
        localizedTranslations: [
          LocalizedTranslations(
            languageCode: 'english',
            list: [
              PrayerTranslation(
                title: 'Hail Mary',
                text: 'Hail Mary, full of grace...',
              ),
            ],
          ),
        ],
      ),
      Prayer(
        prayerId: 'glory_be',
        defaultTitle: 'Glory Be',
        category: 'Basic',
        localizedTranslations: [
          LocalizedTranslations(
            languageCode: 'english',
            list: [
              PrayerTranslation(
                title: 'Glory Be',
                text: 'Glory be to the Father...',
              ),
            ],
          ),
        ],
      ),
    ];
    db = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = db;
    NovenaTrackerController.instance.resetForTesting();
    UserSettingsController.instance.resetForTesting();
  });

  tearDown(() async {
    NovenaTrackerController.instance.resetForTesting();
    UserSettingsController.instance.resetForTesting();
    await db.close();
    BibleDatabaseHelper.db = null;
    SaintDatabase.mockSaints = null;
    PrayerDatabase.mockPrayers = null;
    NotificationService.mockPlugin = null;
    NotificationService.isInitialized = false;
  });

  Widget wrap(Widget child, {Brightness brightness = Brightness.light}) {
    return MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF203A6B),
        brightness: brightness,
      ),
      home: child,
    );
  }

  group('DevotionsSpeedDialFab', () {
    testWidgets('expands to show Novenas with active count and Start Rosary', (
      tester,
    ) async {
      await NovenaTrackerController.instance.startOrUpdateIntention(
        'novena-of-grace',
        intention: 'For courage',
      );
      bool openedNovenas = false;
      bool openedRosary = false;

      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: const SizedBox.expand(),
            floatingActionButton: DevotionsSpeedDialFab(
              onOpenRosary: () => openedRosary = true,
              onOpenNovenas: () => openedNovenas = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Devotions'), findsOneWidget);
      expect(find.byKey(const Key('devotions_fab_active_dot')), findsOneWidget);

      await tester.tap(find.byKey(const Key('devotions_speed_dial_fab')));
      await tester.pumpAndSettle();

      expect(find.text('Novenas'), findsOneWidget);
      expect(find.text('1 active'), findsOneWidget);
      expect(find.text('Start Rosary'), findsOneWidget);

      await tester.tap(find.byKey(const Key('devotions_fab_novenas_action')));
      await tester.pumpAndSettle();
      expect(openedNovenas, isTrue);

      await tester.tap(find.byKey(const Key('devotions_speed_dial_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('devotions_fab_rosary_action')));
      await tester.pumpAndSettle();
      expect(openedRosary, isTrue);
    });
  });

  group('NovenasScreen Hub', () {
    testWidgets(
      'shows active novenas, liturgical shelf, patronage search, and no Built-in chip',
      (tester) async {
        await NovenaTrackerController.instance.startOrUpdateIntention(
          'novena-of-grace',
          intention: 'For family wisdom',
        );
        await NovenaTrackerController.instance.toggleDayComplete(
          'novena-of-grace',
          1,
        );

        await tester.pumpWidget(
          wrap(NovenasScreen(referenceDate: DateTime(2026, 3, 10))),
        );
        await tester.pumpAndSettle();

        expect(find.text('ACTIVE NOVENAS (1)'), findsOneWidget);
        expect(
          find.byKey(const Key('active_novena_card_novena-of-grace')),
          findsOneWidget,
        );
        expect(find.text('1 of 9 days prayed'), findsOneWidget);
        expect(find.text('Built-in'), findsNothing);
        expect(find.byKey(const Key('novenas_upcoming_strip')), findsOneWidget);

        // Filter by Classics
        await tester.tap(find.byKey(const Key('novenas_filter_classics')));
        await tester.pumpAndSettle();
        expect(find.text('Novena to St. Joseph'), findsOneWidget);

        // Reset to All and search by saint patronage ("programmers" -> St. Carlo Acutis)
        await tester.tap(find.byKey(const Key('novenas_filter_all')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('novenas_search_field')),
          'programmers',
        );
        await tester.pumpAndSettle();
        expect(find.text('St. Carlo Acutis Novena'), findsOneWidget);
      },
    );
  });

  group('NovenaDetailScreen', () {
    testWidgets(
      'displays Historical Origin, edits intention, and completes days for Classic novena',
      (tester) async {
        final novena = await NovenaDatabase.findById('novena-of-grace');
        expect(novena, isNotNull);

        await tester.pumpWidget(wrap(NovenaDetailScreen(novena: novena)));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('novena_origin_card')), findsOneWidget);
        expect(find.text('HISTORICAL ORIGIN & CONTEXT'), findsOneWidget);
        expect(find.textContaining('Naples'), findsWidgets);

        // Edit intention
        await tester.tap(find.byKey(const Key('novena_edit_intention_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('novena_intention_text_field')),
          'For guidance at work',
        );
        await tester.tap(find.byKey(const Key('novena_intention_save_button')));
        await tester.pumpAndSettle();
        expect(find.text('For guidance at work'), findsOneWidget);

        // Mark Day 1 complete -> auto-advances to Day 2
        await tester.tap(find.byKey(const Key('novena_complete_day_button')));
        await tester.pumpAndSettle();
        expect(find.text('Mark Day 2 Complete'), findsOneWidget);
        expect(
          NovenaTrackerController.instance
              .progressFor('novena-of-grace')
              ?.completedDays,
          {1},
        );
      },
    );

    testWidgets(
      'shows clean Pray More Novenas link without copyright or browser jargon',
      (tester) async {
        final dm = await NovenaDatabase.findById('divine-mercy');
        expect(dm, isNotNull);

        await tester.pumpWidget(wrap(NovenaDetailScreen(novena: dm)));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('novena_pmn_card')), findsOneWidget);
        expect(find.text('Pray Day 1 on Pray More Novenas'), findsOneWidget);
        expect(find.textContaining('copyright'), findsNothing);
        expect(find.textContaining('in-app browser'), findsNothing);
      },
    );
  });

  group('SaintDetailsSheet Novena integration', () {
    testWidgets('shows Pray Novena card for matched saints', (tester) async {
      await NovenaDatabase.loadNovenas();
      final saints = await SaintDatabase.loadSaints();
      final carlo = saints.firstWhere((s) => s.id == 'carlo-acutis');

      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => SaintDetailsSheet.show(context, carlo),
                child: const Text('Open Saint'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Saint'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('saint_novena_action_card')), findsOneWidget);
      expect(find.text('Pray St. Carlo Acutis Novena'), findsOneWidget);
    });
  });

  group('NotificationService.computeNovenaContent', () {
    test('formats single and multiple active novenas cleanly', () {
      final novena = Novena(
        id: 'novena-of-grace',
        title: 'Novena of Grace',
        subtitle: '',
        category: NovenaCategory.saints,
        feastLabel: 'Dec 3',
        sourceLabel: 'The Raccolta',
      );
      final p1 = NovenaProgress(
        novenaId: 'novena-of-grace',
        intention: '',
        completedDays: const {1, 2, 3},
        currentDay: 4,
        startedAt: DateTime(2026, 3, 4),
        updatedAt: DateTime(2026, 3, 7),
      );
      final single = NotificationService.computeNovenaContent([p1], [novena]);
      expect(single.$1, 'Novena Reminder');
      expect(single.$2, 'Day 4 of Novena of Grace');

      final p2 = p1.copyWith(completedDays: const {1});
      final multi = NotificationService.computeNovenaContent(
        [p1, p2],
        [novena],
      );
      expect(multi.$2, contains('2 active novenas'));
    });
  });
}
