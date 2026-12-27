import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import '../test_helper.dart';

Prayer _goldenActOfContrition() {
  return Prayer.mock(
    id: 'act_of_contrition',
    defaultTitle: 'Act of Contrition',
    hasAmen: true,
    translations: {
      PrayerLanguage.english: [
        PrayerTranslation(
          title: 'Act of Contrition',
          text:
              'O my God, I am heartily sorry for having offended Thee, and I detest all my sins because of Thy just punishments, but most of all because they offend Thee, my God, who art all good and deserving of all my love. I firmly resolve with the help of Thy grace to sin no more and to avoid the near occasion of sin.',
        ),
      ],
      PrayerLanguage.latin: [
        PrayerTranslation(
          title: 'Actus Contritionis',
          text:
              'Deus meus, ex toto corde paenitet me omnium meorum peccatorum, eaque detestor.',
        ),
      ],
    },
  );
}

ThemeData _testTheme(Brightness brightness) {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1E3A8A),
      brightness: brightness,
    ),
    useMaterial3: true,
  );
}

void main() {
  setUp(() {
    PrayerDatabase.mockPrayers = [_goldenActOfContrition()];
    PrayerDatabase.mockSettings = UserSettings();
    UserSettingsController.instance.resetForTesting();
    ExaminationDraftController.skipPersistenceForTesting = true;
    ExaminationDraftController.mockDraft = null;
    ExaminationDraftController.instance.resetForTesting();
  });

  tearDown(() {
    ExaminationDraftController.instance.resetForTesting();
    ExaminationDraftController.mockDraft = null;
    ExaminationDraftController.skipPersistenceForTesting = false;
    PrayerDatabase.mockPrayers = null;
    PrayerDatabase.mockSettings = null;
    UserSettingsController.instance.resetForTesting();
  });

  testGoldens('Examination of Conscience Hub renders cleanly in light mode', (
    tester,
  ) async {
    await tester.pumpWidgetBuilder(
      const ExaminationOfConscienceScreen(),
      wrapper: materialAppWrapper(theme: _testTheme(Brightness.light)),
      surfaceSize: const Size(430, 932),
    );
    await tester.pumpAndSettle();

    await screenMatchesGolden(tester, 'examination_hub_light_golden');
  });

  testGoldens('Examination of Conscience Hub renders cleanly in dark mode', (
    tester,
  ) async {
    await tester.pumpWidgetBuilder(
      const ExaminationOfConscienceScreen(),
      wrapper: materialAppWrapper(theme: _testTheme(Brightness.dark)),
      surfaceSize: const Size(430, 932),
    );
    await tester.pumpAndSettle();

    await screenMatchesGolden(tester, 'examination_hub_dark_golden');
  });

  testGoldens('Guided Confession Walkthrough renders cleanly in light mode', (
    tester,
  ) async {
    ExaminationDraftController.mockDraft = const ExaminationDraft(
      guideId: ExaminationGuideId.tenCommandments,
      timeSinceConfession: '1 month',
      responses: {
        'tc_1_prayer': ExaminationResponse(
          status: ExaminationResponseStatus.confess,
          count: 2,
          note: 'Skipped evening prayer',
        ),
        'tc_5_anger': ExaminationResponse(
          status: ExaminationResponseStatus.confess,
          count: 1,
        ),
      },
      penanceNote: '3 Hail Marys',
    );

    await tester.pumpWidgetBuilder(
      const ExaminationOfConscienceScreen(
        initialStage: ExaminationStage.confess,
      ),
      wrapper: materialAppWrapper(theme: _testTheme(Brightness.light)),
      surfaceSize: const Size(430, 932),
    );
    await tester.pumpAndSettle();

    await screenMatchesGolden(tester, 'confession_guide_light_golden');
  });

  testGoldens('Guided Confession Walkthrough renders cleanly in dark mode', (
    tester,
  ) async {
    ExaminationDraftController.mockDraft = const ExaminationDraft(
      guideId: ExaminationGuideId.tenCommandments,
      timeSinceConfession: '1 month',
      responses: {
        'tc_1_prayer': ExaminationResponse(
          status: ExaminationResponseStatus.confess,
          count: 2,
          note: 'Skipped evening prayer',
        ),
        'tc_5_anger': ExaminationResponse(
          status: ExaminationResponseStatus.confess,
          count: 1,
        ),
      },
      penanceNote: '3 Hail Marys',
    );

    await tester.pumpWidgetBuilder(
      const ExaminationOfConscienceScreen(
        initialStage: ExaminationStage.confess,
      ),
      wrapper: materialAppWrapper(theme: _testTheme(Brightness.dark)),
      surfaceSize: const Size(430, 932),
    );
    await tester.pumpAndSettle();

    await screenMatchesGolden(tester, 'confession_guide_dark_golden');
  });
}
