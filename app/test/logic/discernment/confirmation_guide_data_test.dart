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
          } else {
            // Web-backed Library link: must resolve cleanly to an HTTPS URL
            final effectiveUrl =
                (link.webUrl != null && link.webUrl!.isNotEmpty)
                ? link.webUrl
                : book
                      .resolveWebTarget(
                        volumeKey: vol?.volumeKey ?? link.volumeKey,
                        assetPath: assetPath,
                      )
                      ?.url;
            expect(
              effectiveUrl,
              isNotNull,
              reason: 'Unresolved web target for Library link ${link.id}',
            );
            expect(
              effectiveUrl,
              startsWith('https://'),
              reason: 'Non-HTTPS web target for Library link ${link.id}',
            );
          }
          return null;
        }

        for (final link in ConfirmationGuideData.sacramentLibraryLinks) {
          verifyLibraryLink(link);
        }

        const expectedAnchorKeywords = <String, String>{
          // Step 1: Does God Exist?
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
          // Step 2: Why Is Christianity True?
          'christ_josephus_tacitus': 'now there was about this time jesus',
          'christ_resurrection': 'death',
          'christ_trilemma': 'before abraham was, i am',
          'christ_incarnation_cross': 'god-man',
          'christ_world_converted': 'countless multitude',
          // Step 3: Why the Catholic Church?
          'catholic_peter_keys': 'bishops and deacons',
          'catholic_irenaeus_succession': 'rome',
          'catholic_four_marks': 'universal church',
          'catholic_real_presence': 'eucharist',
          'catholic_scripture_tradition': 'everywhere',
          'miracle_lanciano': 'since he is the truth, he lieth not',
        };

        final saintsRaw =
            jsonDecode(File('assets/saints.json').readAsStringSync())
                as List<dynamic>;
        final validSaintIds = {
          for (final item in saintsRaw.cast<Map<String, dynamic>>())
            item['id'] as String,
        };

        // Verify all 3 stages have distinct group/argument/library IDs,
        // verbatim primary quotes, exact on-disk Library targets, web URLs,
        // and Saint IDs.
        final groupIds = <String>{};
        final argumentIds = <String>{};
        final libraryLinkIds = <String>{};
        final stageArgCounts = <ConfirmationApologeticStage, int>{};

        for (final stage in ConfirmationApologeticStage.values) {
          final groups = ConfirmationGuideData.apologeticGroupsForStage(stage);
          expect(groups, isNotEmpty);
          var stageArgs = 0;

          for (final group in groups) {
            expect(
              groupIds.add(group.id),
              isTrue,
              reason:
                  'Duplicate apologetic group.id across stages: ${group.id}',
            );
            expect(group.tabLabel.trim(), isNotEmpty);
            expect(group.author.trim(), isNotEmpty);
            expect(group.workTitle.trim(), isNotEmpty);
            expect(group.arguments, isNotEmpty);

            for (final arg in group.arguments) {
              stageArgs++;
              expect(
                argumentIds.add(arg.id),
                isTrue,
                reason: 'Duplicate arg.id across stages: ${arg.id}',
              );
              expect(
                libraryLinkIds.add(arg.libraryLink.id),
                isTrue,
                reason:
                    'Duplicate libraryLink.id across stages: ${arg.libraryLink.id}',
              );
              expect(arg.shortLabel.trim(), isNotEmpty);
              expect(arg.title.trim(), isNotEmpty);
              expect(
                arg.primaryQuote?.trim(),
                isNotEmpty,
                reason: 'Missing primaryQuote on ${arg.id}',
              );
              expect(
                arg.primaryQuoteAttribution?.trim(),
                isNotEmpty,
                reason: 'Missing primaryQuoteAttribution on ${arg.id}',
              );
              expect(arg.summary.trim(), isNotEmpty);
              expect(arg.whatWeLearn.trim(), isNotEmpty);
              if (arg.bibleLink != null) {
                expect(
                  arg.bibleLabel?.trim(),
                  isNotEmpty,
                  reason: 'Missing bibleLabel for ${arg.id}',
                );
              }
              if (arg.saintId != null) {
                expect(
                  validSaintIds,
                  contains(arg.saintId),
                  reason:
                      'Unknown saintId "${arg.saintId}" on ${arg.id} (not in assets/saints.json)',
                );
                expect(
                  arg.saintActionLabel?.trim(),
                  isNotEmpty,
                  reason: 'Missing saintActionLabel for ${arg.id}',
                );
              }
              if (arg.libraryLink.webUrl != null) {
                expect(arg.libraryLink.webUrl, startsWith('https://'));
                expect(arg.libraryLink.webParagraph?.trim(), isNotEmpty);
              }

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
          stageArgCounts[stage] = stageArgs;
        }

        expect(
          stageArgCounts[ConfirmationApologeticStage.godExists],
          equals(15),
        );
        expect(ConfirmationGuideData.christianityPillars.length, equals(6));
        expect(
          stageArgCounts[ConfirmationApologeticStage.whyChristianity],
          equals(6),
        );
        expect(ConfirmationGuideData.catholicismPillars.length, equals(7));
        expect(
          stageArgCounts[ConfirmationApologeticStage.whyCatholicism],
          equals(10),
        );

        // Explicitly confirm key user-requested topics are present
        expect(
          ConfirmationGuideData.christianityPillars.map((g) => g.id),
          containsAll(['josephus_tacitus', 'dead_sea_scrolls', 'resurrection']),
        );
        final miraclesGroup = ConfirmationGuideData.catholicismPillars
            .firstWhere((g) => g.id == 'miracles_and_signs');
        expect(
          miraclesGroup.arguments.map((a) => a.id).toList(),
          equals([
            'miracle_fatima',
            'miracle_lourdes',
            'miracle_lanciano',
            'miracle_padre_pio',
          ]),
        );
      },
    );

    test(
      'all curated Scripture passages and Bible links resolve cleanly to valid catholicBooks & Bible paths',
      () {
        expect(ConfirmationGuideData.scripturePassages.length, equals(12));
        final bookByName = {
          for (final b in catholicBooks) b.bookName.toLowerCase(): b,
        };

        final drcFilesByUsfm = <String, File>{};
        for (final entity in Directory('assets/bible/drc/usfm').listSync()) {
          if (entity is File && entity.path.endsWith('.usfm')) {
            final base = entity.uri.pathSegments.last;
            final parts = base.split('-');
            if (parts.length >= 2) {
              drcFilesByUsfm[parts[1].toUpperCase()] = entity;
            }
          }
        }
        final drcChapterCache = <String, String>{};

        String readDrcChapter(BibleBook book, int chapter) {
          final cacheKey = '${book.abbrev}:$chapter';
          return drcChapterCache.putIfAbsent(cacheKey, () {
            final file = drcFilesByUsfm[book.abbrev.toUpperCase()];
            expect(
              file,
              isNotNull,
              reason: 'Missing DRC USFM file for ${book.bookName}',
            );
            final raw = file!.readAsStringSync();
            final m = RegExp(
              '\\\\c $chapter\\b([\\s\\S]*?)(?=\\\\c |\$)',
            ).firstMatch(raw);
            expect(
              m,
              isNotNull,
              reason: 'Chapter $chapter not found in ${book.bookName} USFM',
            );
            return m!.group(1)!;
          });
        }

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
          final chapterText = readDrcChapter(book, link.chapter);
          expect(
            RegExp('\\\\v ${link.startVerse}\\s').hasMatch(chapterText),
            isTrue,
            reason:
                '${link.bookName} ${link.chapter}:${link.startVerse} not found in DRC USFM',
          );
          if (link.endVerse != null) {
            expect(
              RegExp('\\\\v ${link.endVerse!}\\s').hasMatch(chapterText),
              isTrue,
              reason:
                  '${link.bookName} ${link.chapter}:${link.endVerse} not found in DRC USFM',
            );
          }
          final path = AppRoutes.biblePath(
            bookSlug: AppRoutes.bookSlug(book),
            chapter: link.chapter,
            verse: link.startVerse,
            endVerse: link.endVerse,
          );
          expect(path, startsWith('/bible/'));
        }

        // Verify 2 Thess 2:14 in DRC is the exact "hold the traditions" verse
        final traditionEntry = ConfirmationGuideData.catholicismPillars
            .expand((g) => g.arguments)
            .firstWhere((a) => a.id == 'catholic_scripture_tradition');
        expect(traditionEntry.bibleLink?.chapter, equals(2));
        expect(traditionEntry.bibleLink?.startVerse, equals(14));
        final twoThess2 = readDrcChapter(bookByName['2 thessalonians']!, 2);
        final v14Line = RegExp(
          r'\\v 14 [^\n]+',
        ).firstMatch(twoThess2)?.group(0);
        expect(v14Line, contains('traditions'));

        verifyLink(ConfirmationGuideData.sevenGiftsScriptureLink);
        for (final item in ConfirmationGuideData.sacramentBibleLinks) {
          verifyLink(item.link);
        }
        for (final stage in ConfirmationApologeticStage.values) {
          final stageLinks = ConfirmationGuideData.apologeticBibleLinksForStage(
            stage,
          );
          expect(stageLinks, isNotEmpty);
          for (final item in stageLinks) {
            verifyLink(item.link);
          }
          for (final group in ConfirmationGuideData.apologeticGroupsForStage(
            stage,
          )) {
            for (final arg in group.arguments) {
              if (arg.bibleLink != null) {
                verifyLink(arg.bibleLink!);
              }
            }
          }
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
