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
}
