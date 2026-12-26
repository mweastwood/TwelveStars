import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/notification_service.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/novena_detail_screen.dart';
import 'package:twelve_stars/screens/novenas_screen.dart';
import 'package:twelve_stars/widgets/prayers/devotions_speed_dial_fab.dart';
import '../test_helper.dart';

class _GoldenNoopNotificationsPlugin extends Fake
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
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibleDatabase testDb;
  late List<Saint> realSaints;

  setUpAll(() async {
    await loadAppFonts();
    await NovenaDatabase.loadNovenas();
    realSaints = await SaintDatabase.loadSaints();
  });

  setUp(() async {
    NotificationService.mockPlugin = _GoldenNoopNotificationsPlugin();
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
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    NovenaTrackerController.instance.resetForTesting();
    UserSettingsController.instance.resetForTesting();
  });

  tearDown(() async {
    NovenaTrackerController.instance.resetForTesting();
    UserSettingsController.instance.resetForTesting();
    await testDb.close();
    BibleDatabaseHelper.db = null;
    SaintDatabase.mockSaints = null;
    PrayerDatabase.mockPrayers = null;
    NotificationService.mockPlugin = null;
    NotificationService.isInitialized = false;
  });

  group('Novenas Golden Tests', () {
    testGoldens('NovenasScreen Hub light theme', (tester) async {
      await NovenaTrackerController.instance.startOrUpdateIntention(
        'novena-of-grace',
        intention: 'For peace and guidance in our family',
      );
      await NovenaTrackerController.instance.toggleDayComplete(
        'novena-of-grace',
        1,
      );
      await NovenaTrackerController.instance.toggleDayComplete(
        'novena-of-grace',
        2,
      );

      await tester.pumpWidgetBuilder(
        NovenasScreen(referenceDate: DateTime(2026, 3, 10)),
        wrapper: materialAppWrapper(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E3A8A),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
        ),
        surfaceSize: const Size(420, 840),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'novenas_hub_light_golden');
    });

    testGoldens('NovenasScreen Hub dark theme', (tester) async {
      await NovenaTrackerController.instance.startOrUpdateIntention(
        'novena-of-grace',
        intention: 'For peace and guidance in our family',
      );
      await NovenaTrackerController.instance.toggleDayComplete(
        'novena-of-grace',
        1,
      );

      await tester.pumpWidgetBuilder(
        NovenasScreen(referenceDate: DateTime(2026, 3, 10)),
        wrapper: materialAppWrapper(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E3A8A),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
        ),
        surfaceSize: const Size(420, 840),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'novenas_hub_dark_golden');
    });

    testGoldens('NovenaDetailScreen Classic with Historical Origin', (
      tester,
    ) async {
      final novena = await NovenaDatabase.findById('novena-of-grace');
      expect(novena, isNotNull);

      await tester.pumpWidgetBuilder(
        NovenaDetailScreen(novena: novena),
        wrapper: materialAppWrapper(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E3A8A),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
        ),
        surfaceSize: const Size(420, 860),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'novena_detail_classic_light_golden');
    });

    testGoldens('NovenaDetailScreen Pray More Novenas entry', (tester) async {
      final dm = await NovenaDatabase.findById('divine-mercy');
      expect(dm, isNotNull);
      await NovenaTrackerController.instance.startOrUpdateIntention(
        'divine-mercy',
        intention: 'For mercy on the whole world',
      );

      await tester.pumpWidgetBuilder(
        NovenaDetailScreen(novena: dm),
        wrapper: materialAppWrapper(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E3A8A),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
        ),
        surfaceSize: const Size(420, 840),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'novena_detail_pmn_light_golden');
    });

    testGoldens('DevotionsSpeedDialFab expanded with active count', (
      tester,
    ) async {
      await NovenaTrackerController.instance.startOrUpdateIntention(
        'st-joseph',
        intention: 'For faithful work',
      );

      await tester.pumpWidgetBuilder(
        Scaffold(
          appBar: AppBar(title: const Text('Prayers')),
          body: const Center(child: Text('Daily Catholic Prayers')),
          floatingActionButton: DevotionsSpeedDialFab(
            onOpenRosary: () {},
            onOpenNovenas: () {},
          ),
        ),
        wrapper: materialAppWrapper(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E3A8A),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
        ),
        surfaceSize: const Size(420, 620),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('devotions_speed_dial_fab')));
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'devotions_speed_dial_expanded_golden');
    });
  });
}
