import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/reader/library_models.dart';
import 'package:twelve_stars/logic/reader/library_passage_segmenter.dart';
import 'package:twelve_stars/logic/reader/library_reader_adapter.dart';
import 'package:twelve_stars/logic/reader/reader_node_id.dart';

void main() {
  group('LibraryPassageSegmenter.splitSentences', () {
    test(
      'does not split on ecclesiastical, Latin, or Scripture abbreviations',
      () {
        const text =
            'St. Augustine wrote in Lib. IV. c. 3 (cf. 1 Cor. 13:4; Ps. 144:3) '
            'about charity, e.g. patience and kindness, in A.D. 397. '
            'St. Thomas Aquinas later quoted II. Cor. 5:1 with great reverence.';

        final sentences = LibraryPassageSegmenter.splitSentences(text);
        expect(sentences, hasLength(2));
        expect(sentences[0], contains('St. Augustine'));
        expect(sentences[0], endsWith('A.D. 397.'));
        expect(sentences[1], startsWith('St. Thomas Aquinas'));
        expect(sentences[1], contains('II. Cor. 5:1'));
      },
    );

    test(
      'splits on common English words (is, art, can, acts, no) while preserving citation forms',
      () {
        const prose =
            'We must ask what evil is. Therefore let us examine it as well as we can. '
            'God does not cease to repose while He acts. He teaches us not what art. '
            'Why do you hesitate when the prophet says Is. 53:5 and Can. 4 confirms it? '
            'That settles the question.';

        final sentences = LibraryPassageSegmenter.splitSentences(prose);
        expect(sentences, hasLength(6));
        expect(sentences[0], equals('We must ask what evil is.'));
        expect(
          sentences[1],
          equals('Therefore let us examine it as well as we can.'),
        );
        expect(
          sentences[2],
          equals('God does not cease to repose while He acts.'),
        );
        expect(sentences[3], equals('He teaches us not what art.'));
        expect(sentences[4], contains('Is. 53:5'));
        expect(sentences[4], contains('Can. 4'));
        expect(sentences[5], equals('That settles the question.'));
      },
    );

    test('does not split on single-letter name initials', () {
      const text =
          'Card. J. H. Newman preached eloquently on faith. '
          'His sermons remain deeply moving today.';

      final sentences = LibraryPassageSegmenter.splitSentences(text);
      expect(sentences, hasLength(2));
      expect(
        sentences[0],
        equals('Card. J. H. Newman preached eloquently on faith.'),
      );
      expect(sentences[1], equals('His sermons remain deeply moving today.'));
    });

    test('splits cleanly after first-person pronoun I.', () {
      const text =
          'Nor did any other in that garden know the depth of my grief but I. '
          'Then I rose up in silence and returned to where Alypius was sitting.';

      final sentences = LibraryPassageSegmenter.splitSentences(text);
      expect(sentences, hasLength(2));
      expect(sentences[0], endsWith('but I.'));
      expect(sentences[1], startsWith('Then I rose up'));
    });

    test(
      'reattaches trailing parenthetical Scripture citations while preserving numbered parentheticals',
      () {
        const text =
            'He heard the words, "Go and sell that you have, and come follow me." '
            '(Matthew 19:21) And by such oracle was he immediately converted unto You. '
            '(10) Tenth point begins here. (Book 1) Another structural heading follows.';

        final sentences = LibraryPassageSegmenter.splitSentences(text);
        expect(sentences, hasLength(4));
        expect(sentences[0], endsWith('(Matthew 19:21)'));
        expect(sentences[1], startsWith('And by such oracle'));
        expect(sentences[2], equals('(10) Tenth point begins here.'));
        expect(
          sentences[3],
          equals('(Book 1) Another structural heading follows.'),
        );
      },
    );

    test(
      'reattaches bare trailing Scripture citations while preserving subject citations',
      () {
        const bareTrailing =
            'Your words had stuck fast into my breast, and I was hedged round about by You on every side. '
            'Job 1:10 Of Your eternal life I was now certain, although I had seen it through a glass darkly. '
            '1 Corinthians 13:12 Yet I no longer doubted.';

        final sentences = LibraryPassageSegmenter.splitSentences(bareTrailing);
        expect(sentences, hasLength(3));
        expect(sentences[0], endsWith('Job 1:10'));
        expect(sentences[1], startsWith('Of Your eternal life'));
        expect(sentences[1], endsWith('1 Corinthians 13:12'));
        expect(sentences[2], equals('Yet I no longer doubted.'));

        const subjectCitation =
            'The Gospel opens with a profound mystery. '
            'John 1:1 declares that in the beginning was the Word.';
        final subjectSentences = LibraryPassageSegmenter.splitSentences(
          subjectCitation,
        );
        expect(subjectSentences, hasLength(2));
        expect(
          subjectSentences[0],
          equals('The Gospel opens with a profound mystery.'),
        );
        expect(subjectSentences[1], startsWith('John 1:1 declares'));
      },
    );

    test(
      'keeps structural parenthetical prefixes like (Admonition 1.) attached',
      () {
        const text =
            '(Admonition 1.) Differently, then, to be admonished are men and women. '
            'For heavier injunctions are laid on the former.';

        final sentences = LibraryPassageSegmenter.splitSentences(text);
        expect(sentences, hasLength(2));
        expect(sentences[0], startsWith('(Admonition 1.) Differently'));
        expect(sentences[1], startsWith('For heavier injunctions'));
      },
    );

    test(
      'unmatched opening bracket or parenthesis does not suppress subsequent sentence splitting',
      () {
        const text =
            'First opening sentence introducing the discourse with clarity. '
            'Second sentence contains a stray [unclosed bracket from OCR. '
            'Third sentence must still split cleanly. '
            'Fourth sentence also splits even after an unclosed (parenthesis. '
            'Fifth sentence concludes the passage.';

        final sentences = LibraryPassageSegmenter.splitSentences(text);
        expect(sentences, hasLength(5));
        expect(sentences.last, equals('Fifth sentence concludes the passage.'));
      },
    );
  });

  group('LibraryPassageSegmenter.segmentProseBlock', () {
    test('groups short sentences into balanced 1–2 sentence thought-units', () {
      const text =
          'There are two ways, one of life and one of death. '
          'The way of life is this. '
          'First of all, thou shalt love the God that made thee; secondly, thy neighbour as thyself. '
          'And all things whatsoever thou wouldest not have befall thyself neither do thou unto another. '
          'Now of these words the teaching is this: bless them that curse you, and pray for your enemies, and fast for them that persecute you.';

      final units = LibraryPassageSegmenter.segmentProseBlock(text);
      expect(units.length, greaterThanOrEqualTo(2));
      expect(units.length, lessThanOrEqualTo(3));
      expect(units.every((u) => u.length >= 60), isTrue);
    });

    test(
      'gracefully subdivides ultra-long single Victorian sentences on semicolons, em-dashes, and double hyphens',
      () {
        const longSemicolon =
            'When therefore the mind is lifted up in prosperity, it forgets the frailty of its earthly condition and begins to trust in passing honors; '
            'yet when adversity strikes unexpectedly, the very same heart is shaken to its foundations and remembers too late the fleeting nature of temporal things; '
            'wherefore the prudent shepherd teaches both the rich and the poor to anchor their hope not in the shifting sands of this present age, but in the eternal kingdom of God; '
            'so that neither abundance may puff up the spirit nor scarcity cast it down into despair.';
        expect(longSemicolon.length, greaterThan(500));
        final semiUnits = LibraryPassageSegmenter.segmentProseBlock(
          longSemicolon,
        );
        expect(semiUnits.length, greaterThanOrEqualTo(2));
        expect(semiUnits.every((u) => u.length <= 480), isTrue);

        const longDashes =
            'When the faithful soul contemplates the mysteries of divine providence in silence and prayer and reflects upon every mercy granted from above across all the days of mortal life--'
            'never forgetting the constancy of grace through every trial and temptation and sorrow in every season of earthly pilgrimage—'
            'it discovers an interior peace that surpasses all human understanding and guards both heart and mind in Christ Jesus our Lord without ceasing throughout every trial of this fleeting world.';
        expect(longDashes.length, greaterThan(480));
        final dashUnits = LibraryPassageSegmenter.segmentProseBlock(longDashes);
        expect(dashUnits.length, greaterThanOrEqualTo(2));
      },
    );
  });

  group('LibraryPassageSegmenter.segmentSection', () {
    test('strips redundant sequential scraper paragraph numbers on prose sections', () {
      final section = BookSection(
        id: 'sec_conf_12',
        title: 'Chapter 12',
        subtitle: '',
        content: [
          ContentItem(
            type: 'text',
            text:
                '1. I was saying these things and weeping in the most bitter contrition of my heart, '
                'when I heard a voice chanting, "Take up and read; take up and read." '
                'Immediately my countenance was changed, and I began most earnestly to consider '
                'whether it was usual for children in any kind of game to sing such words.',
          ),
          ContentItem(
            type: 'text',
            text:
                '2. Closing the book, then, and putting my finger between the pages, '
                'I now with a tranquil countenance made it known to Alypius.',
          ),
        ],
      );

      final segmented = LibraryPassageSegmenter.segmentSection(section);
      expect(segmented.rows.first.text, startsWith('I was saying'));
      expect(segmented.rows.first.text, isNot(startsWith('1.')));
      expect(segmented.rows.first.isParagraphStart, isTrue);
      expect(segmented.rows.first.passageNumber, equals(1));

      final secondParaFirstRow = segmented.rows.firstWhere(
        (r) => r.sourceItemIndex == 1,
      );
      expect(secondParaFirstRow.text, startsWith('Closing the book'));
      expect(secondParaFirstRow.text, isNot(startsWith('2.')));
      expect(secondParaFirstRow.isParagraphStart, isTrue);
    });

    test(
      'preserves stanza numbers in Q&A sections and embedded lists in unnumbered prose',
      () {
        final qaSection = BookSection(
          id: 'sec_hymns',
          title: 'Lesson 33',
          subtitle: '',
          content: [
            ContentItem(
              type: 'qa',
              questionNumber: 1,
              question: 'What is prayer?',
              answer:
                  'Prayer is the lifting up of our minds and hearts to God.',
            ),
            ContentItem(
              type: 'text',
              text: '1. Come, Holy Ghost, Creator blest.',
            ),
            ContentItem(type: 'text', text: '2. O Comforter, to Thee we cry.'),
          ],
        );

        final qaSegmented = LibraryPassageSegmenter.segmentSection(qaSection);
        expect(qaSegmented.rows[0].kind, equals(LibraryDisplayRowKind.qa));
        expect(qaSegmented.rows[0].passageNumber, isNull);
        expect(qaSegmented.rows[1].text, startsWith('1. Come, Holy Ghost'));
        expect(qaSegmented.rows[2].text, startsWith('2. O Comforter'));

        final embeddedListSection = BookSection(
          id: 'sec_embedded',
          title: 'On the Commandments',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text: 'First unnumbered opening paragraph.',
            ),
            ContentItem(
              type: 'text',
              text: 'Second unnumbered context paragraph before the list.',
            ),
            ContentItem(type: 'text', text: '1. First precept of the Church.'),
            ContentItem(type: 'text', text: '2. Second precept of the Church.'),
          ],
        );
        final listSegmented = LibraryPassageSegmenter.segmentSection(
          embeddedListSection,
        );
        expect(listSegmented.rows[2].text, startsWith('1. First precept'));
        expect(listSegmented.rows[3].text, startsWith('2. Second precept'));
      },
    );

    test(
      'skips empty or whitespace-only prose items without emitting ghost passages',
      () {
        final section = BookSection(
          id: 'sec_empty_prose',
          title: 'Chapter 1',
          subtitle: '',
          content: [
            ContentItem(type: 'text', text: '   '),
            ContentItem(type: 'text', text: null),
            ContentItem(type: 'text', text: 'Actual prose content.'),
          ],
        );

        final segmented = LibraryPassageSegmenter.segmentSection(section);
        expect(segmented.passageCount, equals(1));
        expect(segmented.rows, hasLength(1));
        expect(segmented.rows.first.sourceItemIndex, equals(2));
        expect(segmented.rows.first.passageNumber, equals(1));
      },
    );

    test(
      'invalidates Expando cache when section.content elements are replaced in place',
      () {
        final section = BookSection(
          id: 'sec_mut',
          title: 'Mutable Section',
          subtitle: '',
          content: [ContentItem(type: 'text', text: 'Original text.')],
        );
        final first = LibraryPassageSegmenter.segmentSection(section);
        expect(first.rows.first.text, equals('Original text.'));

        section.content[0] = ContentItem(type: 'text', text: 'Updated text.');
        final second = LibraryPassageSegmenter.segmentSection(section);
        expect(second.rows.first.text, equals('Updated text.'));
      },
    );

    test('inserts soft paragraph breaks inside giant unbroken walls', () {
      final sentences = List.generate(
        10,
        (i) =>
            'Sentence number ${i + 1} expounds carefully upon the virtue of humility, the interior watchfulness of the soul, and the patient perseverance required of every faithful shepherd in the daily service of the Lord and His flock.',
      ).join(' ');

      final section = BookSection(
        id: 'sec_wall',
        title: 'Chapter 1',
        subtitle: '',
        content: [ContentItem(type: 'text', text: '1. $sentences')],
      );

      final segmented = LibraryPassageSegmenter.segmentSection(section);
      expect(segmented.rows.length, greaterThanOrEqualTo(7));
      final paraStarts = segmented.rows
          .where((r) => r.isParagraphStart)
          .map((r) => r.subIndex)
          .toList();
      expect(paraStarts.length, greaterThanOrEqualTo(2));
      expect(paraStarts.first, equals(0));
    });

    test('resolves highlight ranges and clamps out-of-range subIndex safely', () {
      final section = BookSection(
        id: 'sec_1',
        title: 'Chapter 1',
        subtitle: '',
        content: [
          ContentItem(type: 'heading', text: 'Introduction'),
          ContentItem(
            type: 'text',
            text:
                'First substantial thought unit explaining the beginning of the journey toward wisdom and grace in the life of the soul. '
                'Second substantial thought unit continuing the meditation with clarity and depth so it forms its own distinct passage row. '
                'Third substantial thought unit concluding the opening paragraph with a memorable exhortation to persevere in prayer.',
          ),
        ],
      );

      final segmented = LibraryPassageSegmenter.segmentSection(section);
      expect(segmented.rows.length, greaterThan(2));

      // Legacy item-only target highlights all passages of source item 1.
      final legacyRange = segmented.resolveHighlightRange(itemIndex: 1);
      expect(legacyRange, isNotNull);
      expect(legacyRange!.start, equals(1));
      expect(legacyRange.end, equals(segmented.rows.length - 1));

      // Explicit subIndex target highlights only that exact passage.
      final subRange = segmented.resolveHighlightRange(
        itemIndex: 1,
        subIndex: 1,
      );
      expect(subRange, equals((start: 2, end: 2)));

      // Out-of-range and negative subIndex clamp safely.
      expect(
        segmented.displayIndexFor(itemIndex: 1, subIndex: 99),
        equals(segmented.rows.length - 1),
      );
      expect(segmented.displayIndexFor(itemIndex: 1, subIndex: -3), equals(1));

      // Search subIndex lookup locates the exact passage containing the term.
      final sub = segmented.findMatchingSubIndex(1, ['exhortation', 'prayer']);
      expect(sub, equals(segmented.rows.last.subIndex));
    });

    test(
      'real corpus smoke tests: Pastoral Rule Book III and Irenaeus Book III (unmatched bracket) segment cleanly',
      () {
        final pastoralFile = File(
          'assets/catechism/json/gregory_pastoral_rule_book3.json',
        );
        expect(pastoralFile.existsSync(), isTrue);
        final pastoralData = ParsedBookData.fromJson(
          json.decode(pastoralFile.readAsStringSync()) as Map<String, dynamic>,
        );

        int maxPastoralLen = 0;
        int totalPastoral = 0;
        for (final sec in pastoralData.sections) {
          final segmented = LibraryPassageSegmenter.segmentSection(sec);
          totalPastoral += segmented.passageCount;
          for (final row in segmented.rows) {
            if (row.kind == LibraryDisplayRowKind.passage &&
                row.text.length > maxPastoralLen) {
              maxPastoralLen = row.text.length;
            }
          }
        }
        expect(totalPastoral, greaterThan(200));
        expect(maxPastoralLen, lessThan(900));

        // Irenaeus Book III sec_irenaeus_book3_12 item 8 has an unmatched '['
        // in a 3,685-char block; verify it still splits into digestible rows.
        final irenaeusFile = File(
          'assets/catechism/json/irenaeus_against_heresies_book3.json',
        );
        expect(irenaeusFile.existsSync(), isTrue);
        final irenaeusData = ParsedBookData.fromJson(
          json.decode(irenaeusFile.readAsStringSync()) as Map<String, dynamic>,
        );
        final sec12 = irenaeusData.sections.firstWhere(
          (s) => s.id == 'sec_irenaeus_book3_12',
        );
        final seg12 = LibraryPassageSegmenter.segmentSection(sec12);
        final item8Rows = seg12.rows
            .where((r) => r.sourceItemIndex == 8)
            .toList();
        expect(item8Rows.length, greaterThanOrEqualTo(6));
        expect(item8Rows.every((r) => r.text.length < 900), isTrue);

        // First Epistle of Clement Ch. 2 and Didache Ch. 1 are pre-versified:
        // pilcrow clutter should be suppressed.
        final clementFile = File(
          'assets/catechism/json/first_clement_lightfoot.json',
        );
        expect(clementFile.existsSync(), isTrue);
        final clementData = ParsedBookData.fromJson(
          json.decode(clementFile.readAsStringSync()) as Map<String, dynamic>,
        );
        final clementCh2 = LibraryPassageSegmenter.segmentSection(
          clementData.sections[1],
        );
        expect(clementCh2.showParagraphMarkers, isFalse);

        // Ch. 21 has several lowercase continuations plus one split verse;
        // source-item ratio prevents heuristic inversion.
        final clementCh21 = LibraryPassageSegmenter.segmentSection(
          clementData.sections[20],
        );
        expect(clementCh21.showParagraphMarkers, isFalse);

        final didacheFile = File(
          'assets/catechism/json/didache_lightfoot.json',
        );
        expect(didacheFile.existsSync(), isTrue);
        final didacheData = ParsedBookData.fromJson(
          json.decode(didacheFile.readAsStringSync()) as Map<String, dynamic>,
        );
        final didacheCh1 = LibraryPassageSegmenter.segmentSection(
          didacheData.sections[0],
        );
        expect(didacheCh1.showParagraphMarkers, isFalse);

        // Baltimore Catechism No. 1 Prayers section has short versified lines.
        final baltimoreFile = File('assets/catechism/json/baltimore_1.json');
        expect(baltimoreFile.existsSync(), isTrue);
        final baltimoreData = ParsedBookData.fromJson(
          json.decode(baltimoreFile.readAsStringSync()) as Map<String, dynamic>,
        );
        final baltimorePrayers = LibraryPassageSegmenter.segmentSection(
          baltimoreData.sections[0],
        );
        expect(baltimorePrayers.showParagraphMarkers, isFalse);

        // Confessions Book VIII Ch. 12 has true multi-row prose paragraphs:
        // paragraph markers should remain enabled.
        final confessionsFile = File(
          'assets/catechism/json/augustine_confessions_book8.json',
        );
        expect(confessionsFile.existsSync(), isTrue);
        final confessionsData = ParsedBookData.fromJson(
          json.decode(confessionsFile.readAsStringSync())
              as Map<String, dynamic>,
        );
        final confessionsCh12 = LibraryPassageSegmenter.segmentSection(
          confessionsData.sections[11],
        );
        expect(confessionsCh12.showParagraphMarkers, isTrue);
      },
    );

    test(
      'showParagraphMarkers suppresses clutter on single-paragraph and pre-versified sections, enables on multi-row prose and soft-broken walls',
      () {
        // Single multi-row paragraph: no mid-flow break -> false.
        final singleParagraph = BookSection(
          id: 'sec_single',
          title: 'Single Paragraph',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text:
                  'First substantial sentence explaining the beginning of the journey toward wisdom and grace in the life of the soul. '
                  'Second substantial sentence continuing the meditation with clarity and depth so it forms its own distinct passage row. '
                  'Third substantial sentence concluding the single paragraph with a memorable exhortation to persevere in prayer.',
            ),
          ],
        );
        final segSingle = LibraryPassageSegmenter.segmentSection(
          singleParagraph,
        );
        expect(segSingle.passageCount, greaterThanOrEqualTo(2));
        expect(segSingle.showParagraphMarkers, isFalse);

        // Soft-broken giant wall (7+ rows from 1 source item): has mid-flow
        // soft paragraph break and ratio <= 70% -> true.
        final wallSentences = List.generate(
          16,
          (i) =>
              'Substantial meditative sentence number ${i + 1} reflecting on divine providence, charity, and steadfast perseverance in the daily trials of the faithful.',
        ).join(' ');
        final giantWall = BookSection(
          id: 'sec_giant_wall',
          title: 'Giant Wall',
          subtitle: '',
          content: [ContentItem(type: 'text', text: wallSentences)],
        );
        final segWall = LibraryPassageSegmenter.segmentSection(giantWall);
        expect(segWall.passageCount, greaterThanOrEqualTo(7));
        expect(segWall.showParagraphMarkers, isTrue);

        // Pre-versified short items where one item happens to split, plus
        // lowercase continuations, must not invert the 70% ratio check.
        final mostlyVersified = BookSection(
          id: 'sec_versified',
          title: 'Mostly Versified',
          subtitle: '',
          content: [
            ContentItem(type: 'text', text: '1. Be humble before the Lord;'),
            ContentItem(
              type: 'text',
              text: '2. for he exalts those who walk in peace.',
            ),
            ContentItem(type: 'text', text: '3. Guard your tongue from evil;'),
            ContentItem(
              type: 'text',
              text: '4. and keep your heart pure before heaven.',
            ),
            ContentItem(
              type: 'text',
              text:
                  '5. First longer sentence in a single split verse that explains the duty of charity toward neighbors in every trial of life. '
                  'Second longer sentence completing this split verse with an appeal to steadfast mercy and patient endurance.',
            ),
          ],
        );
        final segVersified = LibraryPassageSegmenter.segmentSection(
          mostlyVersified,
        );
        expect(segVersified.showParagraphMarkers, isFalse);
      },
    );

    test(
      'mid-sentence continuation detection handles punctuation, accented case, quotes, and parenthetical prefixes',
      () {
        final section = BookSection(
          id: 'sec_cont',
          title: 'Continuations',
          subtitle: '',
          content: [
            // 0 -> 1: semicolon + lowercase -> continuation (false)
            ContentItem(
              type: 'text',
              text:
                  '1. An abundant outpouring of the Holy Spirit fell upon all;',
            ),
            ContentItem(
              type: 'text',
              text:
                  '2. and, being full of holy designs, ye stretched out your hands.',
            ),
            // 1 -> 2: period + leading quote + accented lowercase (œ) -> continuation (false)
            ContentItem(
              type: 'text',
              text: '3. “œconomy of grace continues the clause.”',
            ),
            // 2 -> 3: trailing comma + uppercase -> continuation (false)
            ContentItem(type: 'text', text: '4. Speaking of peace,'),
            ContentItem(
              type: 'text',
              text: '5. Christ blessed the peacemakers.',
            ),
            // 4 -> 5: trailing colon + uppercase -> genuine new paragraph (true)
            ContentItem(
              type: 'text',
              text: '6. Therefore he spoke as follows:',
            ),
            ContentItem(
              type: 'text',
              text: '7. Blessed are the poor in spirit.',
            ),
            // 6 -> 7: trailing em-dash + uppercase -> genuine new paragraph (true)
            ContentItem(type: 'text', text: '8. Consider the first point—'),
            ContentItem(
              type: 'text',
              text: '9. Prayer unites the soul with God.',
            ),
            // 8 -> 9: trailing hyphen + uppercase -> genuine new paragraph (true)
            ContentItem(type: 'text', text: '10. Listen to this exhortation -'),
            ContentItem(type: 'text', text: '11. Watch and pray always.'),
            // 10 -> 11: accented uppercase start (É) -> genuine new paragraph (true)
            ContentItem(
              type: 'text',
              text: '12. Élevation of the mind to God is true prayer.',
            ),
            // 11 -> 12: parenthetical list marker (a) -> genuine new paragraph (true)
            ContentItem(
              type: 'text',
              text: '13. (a) First rule of humility in the monastery.',
            ),
            // 12 -> 13: bracketed lowercase interpolation [and...] -> continuation (false)
            ContentItem(
              type: 'text',
              text: '14. [and thus the sentence continues].',
            ),
            // 13 -> 14: German sharp s (ß) lowercase start -> continuation (false)
            ContentItem(
              type: 'text',
              text: '15. ß-fragment continuing previous clause.',
            ),
          ],
        );

        final segmented = LibraryPassageSegmenter.segmentSection(section);
        final rows = segmented.rows;
        expect(rows.length, equals(15));
        expect(rows[0].isParagraphStart, isTrue); // opening row
        expect(rows[1].isParagraphStart, isFalse); // ; + lowercase
        expect(rows[2].isParagraphStart, isFalse); // quote + œ
        expect(rows[3].isParagraphStart, isTrue); // period + Speaking
        expect(rows[4].isParagraphStart, isFalse); // trailing comma
        expect(rows[5].isParagraphStart, isTrue); // period + Therefore
        expect(rows[6].isParagraphStart, isTrue); // colon + Uppercase
        expect(rows[7].isParagraphStart, isTrue); // period + Consider
        expect(rows[8].isParagraphStart, isTrue); // em-dash + Uppercase
        expect(rows[9].isParagraphStart, isTrue); // period + Listen
        expect(rows[10].isParagraphStart, isTrue); // hyphen + Uppercase
        expect(rows[11].isParagraphStart, isTrue); // accented uppercase É
        expect(rows[12].isParagraphStart, isTrue); // parenthetical (a)
        expect(rows[13].isParagraphStart, isFalse); // bracketed lowercase [and
        expect(rows[14].isParagraphStart, isFalse); // ß lowercase start
      },
    );
  });

  group('ReaderNodeId sub-passage compatibility', () {
    test(
      'omits suffix for subIndex 0 or null and appends .subIndex for > 0',
      () {
        expect(
          ReaderNodeId.libraryItem(sectionId: 'sec_1', itemIndex: 3),
          equals('sec_1_3'),
        );
        expect(
          ReaderNodeId.libraryItem(
            sectionId: 'sec_1',
            itemIndex: 3,
            subIndex: 0,
          ),
          equals('sec_1_3'),
        );
        expect(
          ReaderNodeId.libraryItem(
            sectionId: 'sec_1',
            itemIndex: 3,
            subIndex: 2,
            volumeKey: 'book8',
          ),
          equals('book8:sec_1_3.2'),
        );
      },
    );

    test(
      'parses sub-passage nodeIds, rejects negative indices, and handles _question_ sectionIds',
      () {
        final full = ReaderNodeId.parseLibraryFull('book8:sec_1_3.2');
        expect(full.volumeKey, equals('book8'));
        expect(full.itemIndex, equals(3));
        expect(full.subIndex, equals(2));
        expect(full.questionNumber, isNull);

        final (vol, item, q) = ReaderNodeId.parseLibrary('book8:sec_1_3.2');
        expect(vol, equals('book8'));
        expect(item, equals(3));
        expect(q, isNull);

        expect(
          ReaderNodeId.parseLibrarySectionId('book8:sec_1_3.2'),
          equals('sec_1'),
        );
        expect(
          ReaderNodeId.parseLibrarySectionId('sec_1_0.5'),
          equals('sec_1'),
        );

        // Reject negative item indices
        final neg = ReaderNodeId.parseLibraryFull('sec_1_-1.2');
        expect(neg.itemIndex, isNull);
        expect(neg.subIndex, isNull);

        // Section ID containing `_question_` is not confused with `_q<digits>`
        final qSec = ReaderNodeId.parseLibraryFull('sec_question_intro_4.1');
        expect(qSec.itemIndex, equals(4));
        expect(qSec.subIndex, equals(1));
        expect(qSec.questionNumber, isNull);
        expect(
          ReaderNodeId.parseLibrarySectionId('sec_question_intro_4.1'),
          equals('sec_question_intro'),
        );
      },
    );
  });

  group('LibraryReaderAdapter.formatDisplayRowSelection', () {
    test(
      'formats single, range, and mixed Q&A + prose passage citations cleanly',
      () {
        final section = BookSection(
          id: 'sec_12',
          title: 'Chapter 12',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text:
                  '1. First substantial sentence establishing the conversion scene in the garden of Milan, where Augustine wept in the most bitter contrition of his heart beneath the fig tree while pouring out his tears before the Lord. '
                  'Second substantial sentence describing the voice as of a boy or girl chanting from a neighboring house and repeatedly calling out to take up and read the book of the Apostle.',
            ),
          ],
        );
        final segmented = LibraryPassageSegmenter.segmentSection(section);
        expect(segmented.rows.length, greaterThanOrEqualTo(2));

        final single = LibraryReaderAdapter.formatDisplayRowSelection(
          segmentedSection: segmented,
          startDisplayIndex: 1,
          endDisplayIndex: 1,
          volumeTitle: 'The Confessions (Book VIII)',
          volumeKey: 'book8',
        );
        expect(
          single.citation,
          equals('The Confessions (Book VIII), Chapter 12, §2'),
        );
        expect(single.nodeId, equals('book8:sec_12_0.1'));

        final range = LibraryReaderAdapter.formatDisplayRowSelection(
          segmentedSection: segmented,
          startDisplayIndex: 0,
          endDisplayIndex: 1,
          volumeTitle: 'The Confessions (Book VIII)',
          volumeKey: 'book8',
        );
        expect(
          range.citation,
          equals('The Confessions (Book VIII), Chapter 12, §1–2'),
        );
        expect(range.nodeId, equals('book8:sec_12_0'));

        // Mixed Q&A + prose selection cites both Q and § cleanly.
        final mixedSection = BookSection(
          id: 'sec_mix',
          title: 'Lesson 1',
          subtitle: '',
          content: [
            ContentItem(
              type: 'qa',
              questionNumber: 1,
              question: 'Who made us?',
              answer: 'God made us.',
            ),
            ContentItem(type: 'text', text: 'A brief explanatory note.'),
          ],
        );
        final mixedSeg = LibraryPassageSegmenter.segmentSection(mixedSection);
        final mixed = LibraryReaderAdapter.formatDisplayRowSelection(
          segmentedSection: mixedSeg,
          startDisplayIndex: 0,
          endDisplayIndex: 1,
        );
        expect(mixed.citation, equals('Lesson 1, Q. 1, §1'));
      },
    );
  });

  group('SegmentedBookSection.resolveHighlightRange with highlightText', () {
    test(
      'exact repro: Irenaeus Against Heresies Book IV Ch 32 resolves to Passage 7 only',
      () {
        final rawJson =
            jsonDecode(
                  File(
                    'assets/catechism/json/irenaeus_against_heresies_book4.json',
                  ).readAsStringSync(),
                )
                as Map<String, dynamic>;
        final book = ParsedBookData.fromJson(rawJson);
        final sec = book.sections.firstWhere(
          (s) => s.id == 'sec_irenaeus_book4_32',
        );
        final segmented = LibraryPassageSegmenter.segmentSection(sec);

        const quote =
            'And then shall every word also seem consistent to him, if he for '
            'his part diligently read the Scriptures in company with those who '
            'are presbyters in the Church, among whom is the apostolic '
            'doctrine, as I have pointed out.';

        // Without highlightText, itemIndex: 0 highlights all 7 segmented passages (0..6).
        final fullRange = segmented.resolveHighlightRange(itemIndex: 0);
        expect(fullRange, isNotNull);
        expect(fullRange!.start, equals(0));
        expect(fullRange.end, equals(6));

        // With highlightText, resolves precisely to displayIndex 6 (Passage 7).
        final narrowed = segmented.resolveHighlightRange(
          itemIndex: 0,
          highlightText: quote,
        );
        expect(narrowed, equals((start: 6, end: 6)));
        expect(segmented.rows[6].passageNumber, equals(7));
        expect(
          segmented.rows[6].text,
          contains('And then shall every word also seem consistent'),
        );
      },
    );

    test(
      'Stage 2 cross-item match: Ambrose On the Sacraments recovers excerpt from adjacent item',
      () {
        final rawJson =
            jsonDecode(
                  File(
                    'assets/catechism/json/ambrose_on_the_sacraments.json',
                  ).readAsStringSync(),
                )
                as Map<String, dynamic>;
        final book = ParsedBookData.fromJson(rawJson);
        final sec = book.sections.firstWhere(
          (s) => s.id == 'sec_ambrose_sacraments_2',
        );
        final segmented = LibraryPassageSegmenter.segmentSection(sec);

        const excerptInItem9 =
            'It is, then, the same baptism which our Lord Jesus Christ speaks '
            'of in his Gospel to the Apostles';

        final resolved = segmented.resolveHighlightRange(
          itemIndex: 8,
          highlightText: excerptInItem9,
        );
        expect(resolved, isNotNull);
        expect(segmented.rows[resolved!.start].sourceItemIndex, equals(9));
        expect(
          segmented.rows[resolved.start].text,
          contains('same baptism which our Lord Jesus Christ speaks'),
        );
      },
    );

    test(
      'Baltimore Catechism No. 3: resolves section by questionNumber when sectionId mismatches and locks Q&A highlight',
      () {
        final rawJson =
            jsonDecode(
                  File(
                    'assets/catechism/json/baltimore_3.json',
                  ).readAsStringSync(),
                )
                as Map<String, dynamic>;
        final book = ParsedBookData.fromJson(rawJson);
        final bookItem = LibraryBookItem(
          id: 'baltimore_catechism',
          title: 'Baltimore Catechism',
          subtitle: 'No. 3',
          category: 'Catechisms',
          author: 'Third Plenary Council of Baltimore',
          description: 'Test',
          defaultAssetPath: 'assets/catechism/json/baltimore_3.json',
        );

        final sectionIdx = LibraryReaderAdapter.resolveInitialSectionIndex(
          book,
          bookItem: bookItem,
          initialSectionId: 'lesson_02', // Mismatched ID from thematic index
          initialQuestionNumber: 162,
        );
        expect(book.sections[sectionIdx].id, equals('sec_4'));

        final segmented = LibraryPassageSegmenter.segmentSection(
          book.sections[sectionIdx],
        );
        final range = segmented.resolveHighlightRange(
          itemIndex: 2, // Points to a different question in the section
          questionNumber: 162,
          highlightText: 'Some slightly paraphrased or unrelated excerpt text',
        );
        expect(range, isNotNull);
        expect(range!.start, equals(range.end));
        expect(
          segmented.rows[range.start].sourceItem.questionNumber,
          equals(162),
        );
      },
    );

    test(
      'handles multi-row excerpts, HTML/smart quotes, ellipses, OOB itemIndex, word-overlap fallback, and explicit subIndex precedence',
      () {
        final section = BookSection(
          id: 'sec_synthetic',
          title: 'Chapter 1',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text:
                  'First substantial opening sentence describing the foundations of apostolic discipline across all the ancient churches of the Roman world, carefully handed down from generation to generation by faithful shepherds who guarded the deposit of truth. '
                  'Second substantial sentence teaching how the bishops preserve the unbroken tradition handed down from the blessed Apostles without addition or loss, remaining in communion with the See of Peter through every storm and controversy of history. '
                  'Third substantial sentence explaining that charity is the bond of perfection and the fulfillment of the entire law of Christ our Savior, uniting every member of the mystical body in one spirit of self-giving love and mercy. '
                  'Fourth substantial sentence concluding with a solemn exhortation to steadfast perseverance in prayer, fasting, and almsgiving every day, watching with trimmed lamps for the glorious appearing of our Lord and King.',
            ),
            ContentItem(
              type: 'text',
              text:
                  'A separate paragraph on humility and meekness in the monastic rule of life.',
            ),
          ],
        );
        final segmented = LibraryPassageSegmenter.segmentSection(section);
        final item0Range = segmented.displayRangeBySourceItem[0]!;
        expect(item0Range.end, greaterThanOrEqualTo(3));

        // 1. Multi-row excerpt spanning rows 1 and 2.
        final row1Tail = segmented.rows[1].text.substring(
          segmented.rows[1].text.length ~/ 2,
        );
        final row2Head = segmented.rows[2].text.substring(
          0,
          segmented.rows[2].text.length ~/ 2,
        );
        final multiRow = segmented.resolveHighlightRange(
          itemIndex: 0,
          highlightText: '...\u201C$row1Tail\u201D <mark>$row2Head</mark>...',
        );
        expect(multiRow, equals((start: 1, end: 2)));

        // 2. Internal ellipsis snippet spanning rows 1..2.
        final ellipsisMatch = segmented.resolveHighlightRange(
          itemIndex: 0,
          highlightText:
              'unbroken tradition handed down...bond of perfection and the fulfillment',
        );
        expect(ellipsisMatch, equals((start: 1, end: 2)));

        // 3. Out-of-bounds itemIndex recovered via Stage 2 section-wide match.
        final oob = segmented.resolveHighlightRange(
          itemIndex: 99,
          highlightText:
              'separate paragraph on humility and meekness in the monastic rule',
        );
        expect(oob, isNotNull);
        expect(segmented.rows[oob!.start].sourceItemIndex, equals(1));

        // 4. Word-overlap Stage 3 fallback inside itemIndex when slightly reworded.
        final fuzzy = segmented.resolveHighlightRange(
          itemIndex: 0,
          highlightText:
              'solemn exhortation steadfast perseverance prayer fasting almsgiving',
        );
        expect(fuzzy, isNotNull);
        expect(fuzzy!.start, equals(fuzzy.end));
        expect(
          segmented.rows[fuzzy.start].text,
          contains('perseverance in prayer'),
        );

        // 5. Explicit subIndex always overrides highlightText.
        final explicitSub = segmented.resolveHighlightRange(
          itemIndex: 0,
          subIndex: 0,
          highlightText: 'charity is the bond of perfection',
        );
        expect(explicitSub, equals((start: 0, end: 0)));
      },
    );

    test(
      'Baltimore Catechism 1/2/3 shifted sectionIds (sec_22, sec_1) yield to canonical questionNumber while non-Q&A sections keep sectionId',
      () {
        final baltimore1 = ParsedBookData.fromJson(
          jsonDecode(
                File(
                  'assets/catechism/json/baltimore_1.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>,
        );
        final baltimore2 = ParsedBookData.fromJson(
          jsonDecode(
                File(
                  'assets/catechism/json/baltimore_2.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>,
        );
        final baltimore3 = ParsedBookData.fromJson(
          jsonDecode(
                File(
                  'assets/catechism/json/baltimore_3.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>,
        );
        final bookItem = LibraryBookItem(
          id: 'baltimore_catechism',
          title: 'Baltimore Catechism',
          subtitle: 'Series',
          category: 'Catechisms',
          author: 'Third Plenary Council of Baltimore',
          description: 'Test',
          defaultAssetPath: 'assets/catechism/json/baltimore_1.json',
        );

        // baltimore_1: sec_22 exists (Lesson 21), but Q. 282 lives in sec_23.
        final b1Idx = LibraryReaderAdapter.resolveInitialSectionIndex(
          baltimore1,
          bookItem: bookItem,
          initialSectionId: 'sec_22',
          initialQuestionNumber: 282,
        );
        expect(baltimore1.sections[b1Idx].id, equals('sec_23'));
        expect(
          baltimore1.sections[b1Idx].content.any(
            (c) => c.type == 'qa' && c.questionNumber == 282,
          ),
          isTrue,
        );

        // baltimore_2: sec_1 exists (Prayers), but Q. 1 lives in sec_2.
        final b2Idx = LibraryReaderAdapter.resolveInitialSectionIndex(
          baltimore2,
          bookItem: bookItem,
          initialSectionId: 'sec_1',
          initialQuestionNumber: 1,
        );
        expect(baltimore2.sections[b2Idx].id, equals('sec_2'));

        // baltimore_3: sec_1 exists (Prayers), but Q. 126 lives in sec_3.
        final b3Idx = LibraryReaderAdapter.resolveInitialSectionIndex(
          baltimore3,
          bookItem: bookItem,
          initialSectionId: 'sec_1',
          initialQuestionNumber: 126,
        );
        expect(baltimore3.sections[b3Idx].id, equals('sec_3'));

        // Non-Q&A prose book (e.g. Summa with article numbers) preserves matched initialSectionId.
        final proseBook = ParsedBookData(
          bookId: 'summa_test',
          title: 'Summa',
          subtitle: '',
          author: 'St. Thomas Aquinas',
          toc: const [],
          sections: [
            BookSection(
              id: 'q_1',
              title: 'Question 1',
              subtitle: '',
              content: [ContentItem(type: 'text', text: 'Article 1 body.')],
            ),
            BookSection(
              id: 'q_2',
              title: 'Question 2',
              subtitle: '',
              content: [ContentItem(type: 'text', text: 'Article 3 body.')],
            ),
          ],
        );
        final proseIdx = LibraryReaderAdapter.resolveInitialSectionIndex(
          proseBook,
          bookItem: bookItem,
          initialSectionId: 'q_2',
          initialQuestionNumber: 3,
        );
        expect(proseIdx, equals(1));
      },
    );

    test(
      'matches highlightText starting with stripped sequential prefixes (1. , 2. ) on real corpus assets',
      () {
        final irenaeus = ParsedBookData.fromJson(
          jsonDecode(
                File(
                  'assets/catechism/json/irenaeus_against_heresies_book4.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>,
        );
        final irenaeusSec = irenaeus.sections.firstWhere(
          (s) => s.id == 'sec_irenaeus_book4_32',
        );
        final irenaeusSeg = LibraryPassageSegmenter.segmentSection(irenaeusSec);
        expect(irenaeusSeg.strippedSequentialPrefixes, isTrue);

        final irenaeusMatch = irenaeusSeg.resolveHighlightRange(
          itemIndex: 0,
          highlightText:
              '1. I.. After this fashion also did a presbyter, a disciple of the apostles...',
        );
        expect(irenaeusMatch, equals((start: 0, end: 0)));

        final anselm = ParsedBookData.fromJson(
          jsonDecode(
                File(
                  'assets/catechism/json/anselm_proslogion.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>,
        );
        final anselmSec = anselm.sections.firstWhere(
          (s) => s.id == 'sec_anselm_proslogion_20',
        );
        final anselmSeg = LibraryPassageSegmenter.segmentSection(anselmSec);
        final anselmMatch = anselmSeg.resolveHighlightRange(
          itemIndex: 0,
          highlightText:
              '1. HENCE, you do permeate and embrace all things. You are before all, and do transcend all.',
        );
        expect(anselmMatch, equals((start: 0, end: 0)));
      },
    );

    test(
      'preserves Greek/Unicode, folds Latin ligatures/diacritics, enforces short-query word boundaries, respects proximity in Stage 2, and avoids backwards ellipsis shrinkage & stop-word bias',
      () {
        final section = BookSection(
          id: 'sec_edge_cases',
          title: 'Edge Cases',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text:
                  'This person speaks about things that have been written with much care from those ancient manuscripts which shall remain unto posterity.',
            ),
            ContentItem(
              type: 'text',
              text:
                  'Render therefore unto Cæsar the things that are Cæsar’s, and contemplate the divine œconomy of salvation with reverence. '
                  'As St. Francis de Sales teaches, "Qui se plaint, péché," and the Greek fathers distinguish Λατρεία from veneration while praying for ἐπιούσιος bread. '
                  'Truly the Son of God is eternal, and episcopal presbyterate communion guards the apostolic deposit.',
            ),
            ContentItem(
              type: 'text',
              text:
                  'Blessed are the pure in heart for they shall see God in everlasting glory.',
            ),
            ContentItem(
              type: 'text',
              text: 'An intervening paragraph introducing the second witness.',
            ),
            ContentItem(
              type: 'text',
              text:
                  'Blessed are the pure in heart for they shall see God in everlasting glory.',
            ),
          ],
        );
        final seg = LibraryPassageSegmenter.segmentSection(section);

        // 1. Short query "son" must not match "person" in row 0; matches "Son" on word boundary.
        final shortWord = seg.resolveHighlightRange(
          itemIndex: 0,
          highlightText: 'son',
        );
        // "son" is not a whole word in item 0 ("person" only), so Stage 1 rejects mid-word match
        // and Stage 2 requires >= 20 chars, leaving item 0 range intact rather than a wrong row.
        expect(shortWord, equals(seg.displayRangeBySourceItem[0]));

        // Within item 1 (which has multiple rows), "son" jumps to the exact row containing "Son".
        final item1Range = seg.displayRangeBySourceItem[1]!;
        expect(item1Range.end, greaterThan(item1Range.start));
        final sonInItem1 = seg.resolveHighlightRange(
          itemIndex: 1,
          highlightText: 'son',
        );
        expect(sonInItem1, isNotNull);
        expect(sonInItem1!.start, equals(sonInItem1.end));
        expect(seg.rows[sonInItem1.start].text, contains('Son of God'));

        // 2. Ligatures & diacritics ("Caesar", "oeconomy", "peche") and Greek NFC/NFD match strictly.
        final ligature = seg.resolveHighlightRange(
          itemIndex: 1,
          highlightText: 'Render therefore unto Caesar the things',
        );
        expect(ligature, isNotNull);
        expect(seg.rows[ligature!.start].text, contains('Cæsar'));

        final accented = seg.resolveHighlightRange(
          itemIndex: 1,
          highlightText: 'Qui se plaint, peche',
        );
        expect(accented, isNotNull);
        expect(seg.rows[accented!.start].text, contains('péché'));

        // NFD combining acute on Greek Λατρε\u0301ια matches NFC Λατρεία.
        final greek = seg.resolveHighlightRange(
          itemIndex: 1,
          highlightText: 'Greek fathers distinguish Λατρει\u0301α',
        );
        expect(greek, isNotNull);
        expect(seg.rows[greek!.start].text, contains('Λατρεία'));

        // 3. Stage 2 repeated phrase prefers occurrence closest to itemIndex (item 4 vs item 2).
        final repeatedNearItem3 = seg.resolveHighlightRange(
          itemIndex: 3,
          highlightText:
              'Blessed are the pure in heart for they shall see God in everlasting glory.',
        );
        expect(repeatedNearItem3, isNotNull);
        expect(seg.rows[repeatedNearItem3!.start].sourceItemIndex, equals(4));

        // 4. Stop-word filtering in Stage 3 fuzzy match prefers content words ("episcopal presbyterate communion")
        // over stop-word-heavy earlier rows.
        final stopWordSection = BookSection(
          id: 'sec_stopwords',
          title: 'Stopwords',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text:
                  'That which they have from those things with their own hearts shall also be upon them unto that very day when these words were spoken before the elders and scribes who gathered in the outer courtyard to hear what would be proclaimed. '
                  'The faithful uphold episcopal presbyterate communion across every apostolic diocese with steadfast charity, humble obedience, and unceasing vigilance in Christ our Lord throughout every generation of the Church militant.',
            ),
          ],
        );
        final swSeg = LibraryPassageSegmenter.segmentSection(stopWordSection);
        expect(swSeg.rows.length, greaterThanOrEqualTo(2));
        final fuzzy = swSeg.resolveHighlightRange(
          itemIndex: 0,
          highlightText:
              'that which they have from those episcopal presbyterate communion',
        );
        expect(fuzzy, isNotNull);
        expect(swSeg.rows[fuzzy!.start].text, contains('episcopal'));

        // 5. Pass 3 ellipsis matching never shrinks lastRow backwards.
        final ellipsisSection = BookSection(
          id: 'sec_ellipsis',
          title: 'Ellipsis',
          subtitle: '',
          content: [
            ContentItem(
              type: 'text',
              text:
                  'First opening paragraph establishes the immutable rule of apostolic faith handed down through the centuries to all believers everywhere, carefully preserved in the public liturgies and catechetical preaching of every ancient see. '
                  'Second clause repeats the golden witness of ancient tradition faithfully preserved across all the Eastern and Western churches alike, bearing harmonious testimony to the teaching received from the glorious Apostles of Christ. '
                  'Third concluding clause confirms the sacred covenant of sacramental unity established by Christ our eternal High Priest forevermore, uniting pastors and faithful together in one baptism, one altar, and one confession of hope.',
            ),
          ],
        );
        final elSeg = LibraryPassageSegmenter.segmentSection(ellipsisSection);
        expect(elSeg.rows.length, greaterThanOrEqualTo(3));
        final elMatch = elSeg.resolveHighlightRange(
          itemIndex: 0,
          highlightText:
              'immutable rule of apostolic faith...sacred covenant of sacramental unity...golden witness of ancient tradition',
        );
        expect(elMatch, isNotNull);
        expect(elMatch!.start, equals(0));
        expect(elMatch.end, equals(2));
      },
    );
  });
}
