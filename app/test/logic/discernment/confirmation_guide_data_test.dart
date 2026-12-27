import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/thematic_models.dart';
import 'package:twelve_stars/routing/app_router.dart';

void main() {
  group('ConfirmationGuideData', () {
    test(
      'provides all 7 distinct Gifts of the Holy Spirit with non-empty copy',
      () {
        expect(ConfirmationGuideData.sevenGifts.length, equals(7));
        final ids = ConfirmationGuideData.sevenGifts.map((g) => g.id).toSet();
        expect(ids.length, equals(7));
        for (final gift in ConfirmationGuideData.sevenGifts) {
          expect(gift.name.trim(), isNotEmpty);
          expect(gift.latinName.trim(), isNotEmpty);
          expect(gift.summary.trim(), isNotEmpty);
          expect(gift.prayerPrompt.trim(), isNotEmpty);
        }
      },
    );

    test(
      'all curated Scripture passages resolve cleanly to valid catholicBooks & Bible paths',
      () {
        expect(ConfirmationGuideData.scripturePassages.length, equals(12));
        final bookByName = {
          for (final b in catholicBooks) b.bookName.toLowerCase(): b,
        };

        void verifyLink(BiblePassageLink link) {
          final book = bookByName[link.bookName.toLowerCase()];
          expect(
            book,
            isNotNull,
            reason: 'Unknown Bible book: ${link.bookName}',
          );
          expect(link.chapter, greaterThanOrEqualTo(1));
          expect(link.chapter, lessThanOrEqualTo(book!.chaptersCount));
          expect(link.startVerse, greaterThanOrEqualTo(1));
          if (link.endVerse != null) {
            expect(link.endVerse!, greaterThanOrEqualTo(link.startVerse));
          }
          final path = AppRoutes.biblePath(
            bookSlug: AppRoutes.bookSlug(book),
            chapter: link.chapter,
            verse: link.startVerse,
            endVerse: link.endVerse,
          );
          expect(path, startsWith('/bible/'));
        }

        verifyLink(ConfirmationGuideData.sevenGiftsScriptureLink);
        for (final p in ConfirmationGuideData.scripturePassages) {
          expect(p.isScripturePassage, isTrue);
          expect(p.bibleLink, isNotNull);
          expect(p.keyExcerpt.trim(), isNotEmpty);
          expect(p.oneSentenceSummary.trim(), isNotEmpty);
          verifyLink(p.bibleLink!);
        }
      },
    );

    test(
      'interleavePassages weaves 1 Scripture per 2 Patristic quotes and handles empty inputs',
      () {
        ThematicPassage makePassage(String id, {bool scripture = false}) =>
            ThematicPassage(
              bookId: scripture ? 'bible' : 'on_the_mysteries',
              bookTitle: scripture ? 'Sacred Scripture' : 'On the Mysteries',
              author: scripture ? 'Acts 1:8' : 'St. Ambrose',
              sectionId: id,
              sectionTitle: id,
              itemIndex: 0,
              primaryTheme: 'sacraments.confirmation',
              keyExcerpt: 'Excerpt $id',
              oneSentenceSummary: 'Summary $id',
              fullText: 'Full $id',
              bibleLink: scripture
                  ? const BiblePassageLink(
                      bookName: 'Acts',
                      chapter: 1,
                      startVerse: 8,
                    )
                  : null,
            );

        final s = [
          makePassage('s1', scripture: true),
          makePassage('s2', scripture: true),
        ];
        final p = [
          makePassage('p1'),
          makePassage('p2'),
          makePassage('p3'),
          makePassage('p4'),
          makePassage('p5'),
        ];

        final interleaved = ConfirmationGuideData.interleavePassages(
          scripture: s,
          patristic: p,
        );
        expect(
          interleaved.map((e) => e.sectionId).toList(),
          equals(['s1', 'p1', 'p2', 's2', 'p3', 'p4', 'p5']),
        );

        expect(
          ConfirmationGuideData.interleavePassages(
            scripture: const [],
            patristic: p,
          ).map((e) => e.sectionId).toList(),
          equals(['p1', 'p2', 'p3', 'p4', 'p5']),
        );
        expect(
          ConfirmationGuideData.interleavePassages(
            scripture: s,
            patristic: const [],
          ).map((e) => e.sectionId).toList(),
          equals(['s1', 's2']),
        );
      },
    );
  });
}
