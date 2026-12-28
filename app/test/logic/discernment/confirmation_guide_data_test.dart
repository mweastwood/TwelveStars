import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/library_database.dart';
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
      'provides all 5 chronological Confirmation Mass walkthrough steps with essential Chrism dialogue',
      () {
        final steps = ConfirmationGuideData.massWalkthroughSteps;
        expect(steps.length, equals(5));
        for (var i = 0; i < steps.length; i++) {
          expect(steps[i].stepNumber, equals(i + 1));
          expect(steps[i].shortLabel.trim(), isNotEmpty);
          expect(steps[i].title.trim(), isNotEmpty);
          expect(steps[i].timing.trim(), isNotEmpty);
          expect(steps[i].description.trim(), isNotEmpty);
        }
        expect(
          steps[3].dialogue,
          contains('be sealed with the Gift of the Holy Spirit'),
        );
        expect(steps[3].dialogue, isNot(contains('→')));
      },
    );

    test(
      'provides 8 Catholic voices (15 arguments) with summaries, takeaways, and exact on-disk Library targets',
      () {
        final thinkers = ConfirmationGuideData.godExistenceThinkers;
        expect(thinkers.length, equals(8));
        expect(thinkers.first.id, equals('aquinas'));
        expect(thinkers.first.arguments.length, equals(5));
        expect(thinkers.first.subArgumentsHeading, equals('THE FIVE WAYS'));
        expect(thinkers.last.id, equals('chesterton'));
        expect(thinkers.last.arguments.length, equals(3));

        // Verify CCC Confirmation web deep link points directly to Vatican.va §1286
        final cccLink = ConfirmationGuideData.sacramentLibraryLinks.firstWhere(
          (l) => l.id == 'ccc_confirmation',
        );
        expect(
          cccLink.webUrl,
          equals('https://www.vatican.va/archive/ENG0015/__P3Q.HTM'),
        );
        expect(cccLink.webParagraph, equals('1286'));

        final catalogById = {
          for (final book in LibraryHelper.getCatalog()) book.id: book,
        };

        String? verifyLibraryLink(ConfirmationLibraryLink link) {
          expect(link.label.trim(), isNotEmpty);
          expect(link.subtitle.trim(), isNotEmpty);
          final book = catalogById[link.bookId];
          expect(
            book,
            isNotNull,
            reason: 'Unknown Library bookId: ${link.bookId}',
          );

          final vol = book!.resolveVolume(volumeKey: link.volumeKey);
          if (link.volumeKey != null) {
            expect(
              vol,
              isNotNull,
              reason:
                  'Unknown volumeKey ${link.volumeKey} on book ${link.bookId}',
            );
          }

          final assetPath = vol?.assetPath ?? book.defaultAssetPath;
          if (assetPath != null && link.sectionId != null) {
            final file = File(assetPath);
            expect(
              file.existsSync(),
              isTrue,
              reason: 'Missing bundled Library asset: $assetPath',
            );
            final rawBytes = file.readAsBytesSync();
            final jsonText = assetPath.endsWith('.gz')
                ? utf8.decode(gzip.decode(rawBytes))
                : utf8.decode(rawBytes);
            final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
            final sections = decoded['sections'] as List<dynamic>;
            final matchedSection = sections
                .cast<Map<String, dynamic>>()
                .where((s) => s['id'] == link.sectionId)
                .toList();
            expect(
              matchedSection,
              isNotEmpty,
              reason: 'Section ${link.sectionId} not found in $assetPath',
            );
            if (link.itemIndex != null) {
              final content = matchedSection.first['content'] as List<dynamic>?;
              expect(content, isNotNull);
              expect(
                link.itemIndex!,
                inInclusiveRange(0, content!.length - 1),
                reason:
                    'itemIndex ${link.itemIndex} out of bounds in ${link.sectionId}',
              );
              final item = content[link.itemIndex!] as Map<String, dynamic>;
              return (item['text'] as String?) ?? '';
            }
          }
          return null;
        }

        for (final link in ConfirmationGuideData.sacramentLibraryLinks) {
          verifyLibraryLink(link);
        }

        const expectedAnchorKeywords = <String, String>{
          'aquinas_motion': 'first',
          'aquinas_cause': 'second',
          'aquinas_contingency': 'third',
          'aquinas_perfection': 'fourth',
          'aquinas_design': 'fifth',
          'bonaventure_vestiges': 'vestiges',
          'bonaventure_being': 'non-being',
          'gregory_lute': 'lute',
          'vatican_i_natural_reason': 'natural light of human reason',
          'chesterton_humanity': 'signature of man',
        };
        var totalArguments = 0;
        final thinkerIds = <String>{};
        final argumentIds = <String>{};
        final libraryLinkIds = <String>{};
        for (final thinker in thinkers) {
          expect(
            thinkerIds.add(thinker.id),
            isTrue,
            reason: 'Duplicate thinker.id: ${thinker.id}',
          );
          expect(thinker.tabLabel.trim(), isNotEmpty);
          expect(thinker.author.trim(), isNotEmpty);
          expect(thinker.workTitle.trim(), isNotEmpty);
          expect(thinker.arguments, isNotEmpty);
          for (final arg in thinker.arguments) {
            totalArguments++;
            expect(
              argumentIds.add(arg.id),
              isTrue,
              reason: 'Duplicate arg.id: ${arg.id}',
            );
            expect(
              libraryLinkIds.add(arg.libraryLink.id),
              isTrue,
              reason: 'Duplicate libraryLink.id: ${arg.libraryLink.id}',
            );
            expect(arg.shortLabel.trim(), isNotEmpty);
            expect(arg.title.trim(), isNotEmpty);
            expect(arg.summary.trim(), isNotEmpty);
            expect(arg.whatWeLearn.trim(), isNotEmpty);
            final anchoredText = verifyLibraryLink(arg.libraryLink);
            final expectedKeyword = expectedAnchorKeywords[arg.id];
            if (expectedKeyword != null) {
              expect(
                anchoredText?.toLowerCase(),
                contains(expectedKeyword),
                reason:
                    'Argument ${arg.id} itemIndex ${arg.libraryLink.itemIndex} '
                    'should land directly on "$expectedKeyword"',
              );
            }
          }
        }
        expect(totalArguments, equals(15));
      },
    );

    test(
      'all curated Scripture passages and Bible links resolve cleanly to valid catholicBooks & Bible paths',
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
        for (final item in ConfirmationGuideData.sacramentBibleLinks) {
          verifyLink(item.link);
        }
        for (final item in ConfirmationGuideData.godExistenceBibleLinks) {
          verifyLink(item.link);
        }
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
