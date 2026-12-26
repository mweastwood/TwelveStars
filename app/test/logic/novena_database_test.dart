import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/notification_service.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/saint_database.dart';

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
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Bundled assets/novenas.json integrity', () {
    tearDown(NovenaDatabase.resetCache);

    test(
      'loads all 155+ novenas with 12 complete 9-day classics and valid assets',
      () async {
        final novenas = await NovenaDatabase.loadNovenas();
        final saints = await SaintDatabase.loadSaints();
        final saintIds = saints.map((s) => s.id).toSet();

        expect(novenas.length, greaterThanOrEqualTo(150));

        final classics = novenas.where((n) => n.isClassic).toList();
        final webEntries = novenas.where((n) => n.isWeb).toList();
        expect(classics.length, 12);
        expect(webEntries.length, greaterThanOrEqualTo(135));

        final seenIds = <String>{};
        for (final n in novenas) {
          expect(
            seenIds.add(n.id),
            isTrue,
            reason: 'Duplicate novena ID ${n.id}',
          );
          expect(n.title, isNotEmpty);
          expect(n.feastLabel, isNotEmpty);

          if (n.saintId != null) {
            expect(
              saintIds.contains(n.saintId),
              isTrue,
              reason: '${n.id} references unknown saintId ${n.saintId}',
            );
          }

          if (n.spriteAssetPath != null) {
            expect(
              File(n.spriteAssetPath!).existsSync(),
              isTrue,
              reason: 'Missing sprite asset ${n.spriteAssetPath} for ${n.id}',
            );
          }

          if (n.isClassic) {
            expect(n.origin, isNotNull, reason: '${n.id} missing origin');
            expect(n.origin!.author, isNotEmpty);
            expect(n.origin!.story, isNotEmpty);
            expect(n.days.length, 9, reason: '${n.id} must have 9 days');
            for (int d = 1; d <= 9; d++) {
              final day = n.dayContent(d)!;
              expect(day.day, d);
              expect(day.title, isNotEmpty);
              expect(day.title.contains('\u2010'), isFalse);
              expect(day.meditation.length, greaterThan(40));
              expect(day.prayer.length, greaterThan(40));
              for (final field in [
                day.title,
                day.meditation,
                day.prayer,
                day.practice ?? '',
                day.aspiration ?? '',
              ]) {
                expect(
                  field.toLowerCase().contains('etc.'),
                  isFalse,
                  reason: '${n.id} day $d contains abbreviated "etc.": $field',
                );
              }
            }
          } else {
            expect(n.webUrl, startsWith('https://www.praymorenovenas.com/'));
            expect(n.urlForDay(4), contains('#'));
            expect(n.urlForDay(4), endsWith('-day-4'));
          }
        }

        // Built-in classics take precedence for St. Joseph, St. Francis Xavier, St. Thérèse.
        expect(
          (await NovenaDatabase.findForSaint('joseph'))?.isClassic,
          isTrue,
        );
        expect(
          (await NovenaDatabase.findForSaint('francis-xavier'))?.isClassic,
          isTrue,
        );
        expect(
          (await NovenaDatabase.findForSaint('therese-of-lisieux'))?.isClassic,
          isTrue,
        );
        // Modern saints link cleanly to Pray More Novenas.
        final carlo = await NovenaDatabase.findForSaint('carlo-acutis');
        expect(carlo, isNotNull);
        expect(carlo!.isWeb, isTrue);
        expect(
          carlo.urlForDay(3),
          'https://www.praymorenovenas.com/carlo-acutis-novena#carlo-acutis-novena-day-3',
        );
      },
    );
  });

  group('NovenaTrackerController persistence', () {
    late BibleDatabase db;

    setUp(() {
      NotificationService.mockPlugin = _NoopNotificationsPlugin();
      NotificationService.isInitialized = false;
      db = BibleDatabase(NativeDatabase.memory());
      BibleDatabaseHelper.db = db;
      NovenaTrackerController.instance.resetForTesting();
    });

    tearDown(() async {
      NovenaTrackerController.instance.resetForTesting();
      await db.close();
      BibleDatabaseHelper.db = null;
      NotificationService.mockPlugin = null;
      NotificationService.isInitialized = false;
    });

    test(
      'persists intention, flexible day completion, completion state, and restart',
      () async {
        final ctrl = NovenaTrackerController.instance;
        await ctrl.startOrUpdateIntention(
          'novena-of-grace',
          intention: 'For family peace',
        );
        expect(ctrl.activeCount, 1);
        expect(
          ctrl.progressFor('novena-of-grace')?.intention,
          'For family peace',
        );

        // Flexible completion: user can complete Day 3 out of order.
        final p1 = await ctrl.toggleDayComplete('novena-of-grace', 3);
        expect(p1.completedDays, {3});
        expect(p1.currentDay, 4);
        expect(p1.isComplete, isFalse);

        // Complete all 9 days.
        for (final d in [1, 2, 4, 5, 6, 7, 8, 9]) {
          await ctrl.toggleDayComplete('novena-of-grace', d);
        }
        final done = ctrl.progressFor('novena-of-grace')!;
        expect(done.isComplete, isTrue);
        expect(done.completedAt, isNotNull);
        expect(ctrl.activeCount, 0);

        // Updating intention also trims whitespace.
        await ctrl.startOrUpdateIntention(
          'novena-of-grace',
          intention: '  For family peace  ',
        );
        expect(
          ctrl.progressFor('novena-of-grace')?.intention,
          'For family peace',
        );

        // Uncompleting a completed day clears completedAt and restores active state.
        final reopened = await ctrl.toggleDayComplete('novena-of-grace', 9);
        expect(reopened.isComplete, isFalse);
        expect(reopened.completedAt, isNull);
        expect(ctrl.activeCount, 1);
        await ctrl.toggleDayComplete('novena-of-grace', 9);

        // Reload from fresh SQLite read verifies persistence.
        ctrl.resetForTesting();
        await ctrl.load(force: true);
        expect(ctrl.progressFor('novena-of-grace')?.completedCount, 9);
        expect(
          ctrl.progressFor('novena-of-grace')?.intention,
          'For family peace',
        );

        // Restart preserves intention by default.
        final restarted = await ctrl.restart('novena-of-grace');
        expect(restarted.completedDays, isEmpty);
        expect(restarted.currentDay, 1);
        expect(restarted.intention, 'For family peace');
        expect(ctrl.activeCount, 1);

        // Remove deletes row completely.
        await ctrl.remove('novena-of-grace');
        expect(ctrl.progressFor('novena-of-grace'), isNull);
        expect(ctrl.activeCount, 0);
      },
    );

    test(
      'serializes overlapping mutations without losing writes and deduplicates loads',
      () async {
        final ctrl = NovenaTrackerController.instance;
        await Future.wait([
          ctrl.load(),
          ctrl.toggleDayComplete('st-joseph', 1),
          ctrl.toggleDayComplete('st-joseph', 2),
          ctrl.toggleDayComplete('st-joseph', 3),
          ctrl.startOrUpdateIntention('st-joseph', intention: '  For work  '),
        ]);

        final progress = ctrl.progressFor('st-joseph');
        expect(progress, isNotNull);
        expect(progress!.completedDays, {1, 2, 3});
        expect(progress.intention, 'For work');

        ctrl.resetForTesting();
        await ctrl.load(force: true);
        expect(ctrl.progressFor('st-joseph')?.completedDays, {1, 2, 3});
        expect(ctrl.progressFor('st-joseph')?.intention, 'For work');
      },
    );

    test('sanitizes malformed completedDays strings cleanly', () {
      expect(NovenaProgress.parseCompletedDays('1,abc,0,10,3,3, ,9'), {
        1,
        3,
        9,
      });
      expect(NovenaProgress.parseCompletedDays(''), isEmpty);
    });
  });
}
