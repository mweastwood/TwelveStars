import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

/// Curated Catholic Examination of Conscience guides, prayers, and Rite of
/// Penance walkthrough texts grounded in Sacred Scripture and the Catechism
/// (CCC 1422–1498).
class ExaminationGuideData {
  const ExaminationGuideData._();

  static const String heroTitle = 'Examine Your Conscience';

  static const String heroDescription =
      'Before entering the confessional, pause in God’s merciful presence, '
      'review your life honestly, and bring what weighs on your heart to '
      'Christ the Divine Physician.';

  static const String privacyNotice =
      'Private & on-device only — your responses never leave this device and '
      'can be erased in one tap after confession.';

  static const String openingPrayerTitle = 'Prayer Before Examination';

  static const String openingPrayerText =
      'Come, Holy Spirit, enlighten my mind that I may clearly know my sins. '
      'Move my heart with sincere sorrow for having offended God, who is all '
      'good and deserving of all my love, and grant me the grace to make a '
      'humble, honest, and contrite confession. Amen.';

  static const String fallbackActOfContritionTitle = 'Act of Contrition';

  /// Verbatim fallback matching `assets/prayers/act_of_contrition/english_v1.md`.
  static const String fallbackActOfContritionText =
      'O my God, I am heartily sorry for having offended Thee, and I detest all '
      'my sins because of Thy just punishments, but most of all because they '
      'offend Thee, my God, who art all good and deserving of all my love. I '
      'firmly resolve with the help of Thy grace to sin no more and to avoid '
      'the near occasion of sin. Amen.';

  static const String thanksgivingPrayerTitle = 'Thanksgiving After Confession';

  static const String thanksgivingPrayerText =
      'Almighty and merciful God, I thank You with all my heart for the gift '
      'of Your forgiveness and for restoring me to Your friendship. Strengthen '
      'me by Your grace to walk in newness of life, to avoid the near '
      'occasions of sin, and to love You above all things. Amen.';

  static const String absolutionPrayerText =
      'God, the Father of mercies, through the death and resurrection of His '
      'Son has reconciled the world to Himself and poured out the Holy Spirit '
      'for the forgiveness of sins; through the ministry of the Church may God '
      'grant you pardon and peace, and I absolve you from your sins in the '
      'name of the Father, and of the Son, and of the Holy Spirit.';

  static const String closingConfessionLine =
      'For these and all the sins of my past life, especially those I may have '
      'forgotten, I am truly sorry.';

  static const List<String> timeSincePresets = [
    'A few days',
    '1 week',
    '2 weeks',
    '1 month',
    'A few months',
    '6 months',
    '1 year',
    'Over a year',
    'First confession',
  ];

  static const List<({String title, String body})> fiveStepsToGoodConfession = [
    (
      title: '1. Examination of Conscience',
      body:
          'Prayerfully call to mind your sins since your last good confession '
          'in the light of God’s commandments and your state in life.',
    ),
    (
      title: '2. Contrition & Purpose of Amendment',
      body:
          'Be truly sorry for offending God and firmly resolve, with His grace, '
          'to turn away from sin and avoid its near occasions.',
    ),
    (
      title: '3. Honest & Clear Confession',
      body:
          'Confess all mortal sins in kind and approximate number, along with '
          'any venial sins you wish to bring to Christ for healing (CCC 1456).',
    ),
    (
      title: '4. Absolution',
      body:
          'Receive Christ’s forgiveness spoken through the priest, respond '
          '“Amen,” and trust completely in God’s mercy.',
    ),
    (
      title: '5. Satisfaction (Penance)',
      body:
          'Carry out the penance assigned by the priest promptly and with a '
          'grateful heart as an act of love and reparation.',
    ),
  ];

  /// Formats the traditional opening greeting for the confessional.
  static String buildOpeningGreeting(String timeSinceConfession) {
    final trimmed = timeSinceConfession.trim();
    if (trimmed.isEmpty) {
      return 'Bless me, Father, for I have sinned. It has been [time] since my '
          'last confession. These are my sins…';
    }
    final lower = trimmed.toLowerCase();
    if (lower == 'first confession' || lower == 'my first confession') {
      return 'Bless me, Father, for I have sinned. This is my first '
          'confession. These are my sins…';
    }
    return 'Bless me, Father, for I have sinned. It has been $trimmed since my '
        'last confession. These are my sins…';
  }

  /// Resolves every marked question across all guides plus any custom items
  /// into an ordered list for the Guided Confession walkthrough.
  static List<ResolvedConfessionItem> resolveMarkedItems(
    ExaminationDraft draft,
  ) {
    final items = <ResolvedConfessionItem>[];
    final orderedGuides = [
      guideById(draft.guideId),
      ...allGuides.where((g) => g.id != draft.guideId),
    ];

    for (final guide in orderedGuides) {
      for (final section in guide.sections) {
        for (final question in section.questions) {
          final response = draft.responses[question.id];
          if (response != null && response.isMarkedToConfess) {
            items.add(
              ResolvedConfessionItem(
                id: question.id,
                sectionTitle: section.title,
                statement: question.confessionPhrase,
                count: response.count,
                note: response.note,
                confessed: response.confessed,
                isCustom: false,
              ),
            );
          }
        }
      }
    }

    for (final custom in draft.customItems) {
      items.add(
        ResolvedConfessionItem(
          id: custom.id,
          sectionTitle: 'Personal Notes',
          statement: custom.text,
          count: custom.count,
          note: '',
          confessed: custom.confessed,
          isCustom: true,
        ),
      );
    }

    return items;
  }

  static ExaminationGuide guideById(ExaminationGuideId id) {
    switch (id) {
      case ExaminationGuideId.tenCommandments:
        return tenCommandmentsGuide;
      case ExaminationGuideId.sevenDeadlySins:
        return sevenDeadlySinsGuide;
      case ExaminationGuideId.dailyExamen:
        return dailyExamenGuide;
    }
  }

  static List<ExaminationGuide> get allGuides => const [
    tenCommandmentsGuide,
    sevenDeadlySinsGuide,
    dailyExamenGuide,
  ];

  // ---------------------------------------------------------------------------
  // 1. THE TEN COMMANDMENTS
  // ---------------------------------------------------------------------------
  static const ExaminationGuide tenCommandmentsGuide = ExaminationGuide(
    id: ExaminationGuideId.tenCommandments,
    description:
        'Walk step by step through God’s Ten Commandments and the Precepts of '
        'the Church to prepare thoroughly for confession.',
    sections: [
      ExaminationSection(
        id: 'tc_1',
        guideId: ExaminationGuideId.tenCommandments,
        order: 1,
        title: 'First Commandment',
        subtitle:
            'I am the Lord thy God; thou shalt not have strange gods before Me.',
        scriptureQuote:
            'Thou shalt love the Lord thy God with thy whole heart.',
        bibleLink: BiblePassageLink(
          bookName: 'Matthew',
          chapter: 22,
          startVerse: 37,
          endVerse: 38,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_1_prayer',
            prompt:
                'Have I neglected daily prayer or failed to put God first in my life?',
            confessionPhrase:
                'I neglected daily prayer and failed to put God first.',
          ),
          ExaminationQuestion(
            id: 'tc_1_doubt',
            prompt:
                'Have I willfully doubted or denied truths of the Catholic Faith, or been ashamed to profess my faith?',
            confessionPhrase:
                'I entertained willful doubts against the Faith or was ashamed to witness to Christ.',
          ),
          ExaminationQuestion(
            id: 'tc_1_superstition',
            prompt:
                'Have I placed trust in superstition, horoscopes, tarot, or occult practices rather than God’s providence?',
            confessionPhrase:
                'I engaged in superstition or occult practices instead of trusting God.',
            graveMatterHint: true,
          ),
          ExaminationQuestion(
            id: 'tc_1_eucharist',
            prompt:
                'Have I received Holy Communion in a state of mortal sin or without observing the one-hour Eucharistic fast?',
            confessionPhrase:
                'I received Holy Communion unworthily or broke the Eucharistic fast.',
            graveMatterHint: true,
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_2',
        guideId: ExaminationGuideId.tenCommandments,
        order: 2,
        title: 'Second Commandment',
        subtitle: 'Thou shalt not take the name of the Lord thy God in vain.',
        scriptureQuote: 'Hallowed be Thy name.',
        bibleLink: BiblePassageLink(
          bookName: 'Exodus',
          chapter: 20,
          startVerse: 7,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_2_vain_name',
            prompt:
                'Have I used the name of God, Jesus, Mary, or the saints carelessly, in anger, or as profanity?',
            confessionPhrase: 'I used God’s name carelessly or in anger.',
          ),
          ExaminationQuestion(
            id: 'tc_2_blasphemy',
            prompt:
                'Have I spoken with contempt or irreverence toward God, the Church, or sacred things?',
            confessionPhrase: 'I spoke irreverently of God or sacred things.',
            graveMatterHint: true,
          ),
          ExaminationQuestion(
            id: 'tc_2_oaths',
            prompt:
                'Have I sworn a false oath, cursed another person, or broken a solemn promise made to God?',
            confessionPhrase:
                'I cursed others, broke a promise to God, or swore rashly.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_3',
        guideId: ExaminationGuideId.tenCommandments,
        order: 3,
        title: 'Third Commandment',
        subtitle: 'Remember that thou keep holy the Sabbath day.',
        scriptureQuote: 'Remember that thou keep holy the sabbath day.',
        bibleLink: BiblePassageLink(
          bookName: 'Exodus',
          chapter: 20,
          startVerse: 8,
          endVerse: 11,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_3_mass',
            prompt:
                'Have I deliberately missed Mass on a Sunday or Holy Day of Obligation without a serious reason?',
            confessionPhrase:
                'I deliberately missed Mass on a Sunday or Holy Day of Obligation.',
            graveMatterHint: true,
          ),
          ExaminationQuestion(
            id: 'tc_3_reverence',
            prompt:
                'Have I arrived habitually late to Mass, left early without necessity, or been willfully distracted during liturgy?',
            confessionPhrase:
                'I was irreverent, habitually late, or willfully inattentive at Mass.',
          ),
          ExaminationQuestion(
            id: 'tc_3_rest',
            prompt:
                'Have I done unnecessary servile work on Sunday or failed to set aside time for rest, family, and charity?',
            confessionPhrase:
                'I failed to keep Sunday holy with proper rest and devotion.',
          ),
          ExaminationQuestion(
            id: 'tc_3_fasting',
            prompt:
                'Have I failed to observe days of fasting and abstinence appointed by the Church?',
            confessionPhrase:
                'I neglected the Church’s days of fasting and abstinence.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_4',
        guideId: ExaminationGuideId.tenCommandments,
        order: 4,
        title: 'Fourth Commandment',
        subtitle: 'Honour thy father and thy mother.',
        scriptureQuote: 'Honour thy father and thy mother.',
        bibleLink: BiblePassageLink(
          bookName: 'Ephesians',
          chapter: 6,
          startVerse: 1,
          endVerse: 4,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_4_parents',
            prompt:
                'Have I disrespected, spoken harshly to, or neglected the care and needs of my parents or elders?',
            confessionPhrase:
                'I was disrespectful toward or neglectful of my parents and elders.',
          ),
          ExaminationQuestion(
            id: 'tc_4_family',
            prompt:
                'Have I failed in patience, love, and responsibility toward my spouse, children, or family members?',
            confessionPhrase:
                'I failed in love, patience, or responsibility toward my family.',
          ),
          ExaminationQuestion(
            id: 'tc_4_authority',
            prompt:
                'Have I disobeyed lawful authority or failed to fulfill the duties of my vocation or state in life?',
            confessionPhrase:
                'I resisted lawful authority or neglected the duties of my state in life.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_5',
        guideId: ExaminationGuideId.tenCommandments,
        order: 5,
        title: 'Fifth Commandment',
        subtitle: 'Thou shalt not kill.',
        scriptureQuote: 'Love your enemies: do good to them that hate you.',
        bibleLink: BiblePassageLink(
          bookName: 'Matthew',
          chapter: 5,
          startVerse: 43,
          endVerse: 45,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_5_anger',
            prompt:
                'Have I harbored hatred, resentment, or a refusal to forgive someone who hurt me?',
            confessionPhrase:
                'I harbored anger, resentment, or refused to forgive others.',
          ),
          ExaminationQuestion(
            id: 'tc_5_cruelty',
            prompt:
                'Have I harmed someone physically or emotionally through cruelty, mockery, or harsh words?',
            confessionPhrase:
                'I wounded others through harsh speech, mockery, or unkindness.',
          ),
          ExaminationQuestion(
            id: 'tc_5_scandal',
            prompt:
                'Have I led another person into sin by bad example, encouragement, or indifference?',
            confessionPhrase: 'I gave scandal or led others into sin.',
            graveMatterHint: true,
          ),
          ExaminationQuestion(
            id: 'tc_5_temperance',
            prompt:
                'Have I abused alcohol, drugs, or recklessly endangered my own health or the safety of others?',
            confessionPhrase:
                'I failed in temperance or endangered my health or the safety of others.',
          ),
          ExaminationQuestion(
            id: 'tc_5_life',
            prompt:
                'Have I failed to respect the dignity of human life from conception to natural death?',
            confessionPhrase:
                'I failed to uphold the dignity and sanctity of human life.',
            graveMatterHint: true,
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_6',
        guideId: ExaminationGuideId.tenCommandments,
        order: 6,
        title: 'Sixth Commandment',
        subtitle: 'Thou shalt not commit adultery.',
        scriptureQuote: 'Glorify and bear God in your body.',
        bibleLink: BiblePassageLink(
          bookName: '1 Corinthians',
          chapter: 6,
          startVerse: 19,
          endVerse: 20,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_6_actions',
            prompt:
                'Have I committed sins against chastity alone or with another person, or been unfaithful to my marriage vows?',
            confessionPhrase:
                'I committed sins against the virtue of chastity.',
            graveMatterHint: true,
          ),
          ExaminationQuestion(
            id: 'tc_6_media',
            prompt:
                'Have I viewed pornography or deliberately sought out immodest media and entertainment?',
            confessionPhrase:
                'I viewed pornography or sought out impure media.',
            graveMatterHint: true,
          ),
          ExaminationQuestion(
            id: 'tc_6_speech',
            prompt:
                'Have I told crude jokes, engaged in immodest conversation, or failed to guard modesty in dress and conduct?',
            confessionPhrase:
                'I engaged in immodest speech or failed to guard modesty.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_7',
        guideId: ExaminationGuideId.tenCommandments,
        order: 7,
        title: 'Seventh Commandment',
        subtitle: 'Thou shalt not steal.',
        scriptureQuote:
            'He that stole, let him now steal no more; but rather let him labour.',
        bibleLink: BiblePassageLink(
          bookName: 'Ephesians',
          chapter: 4,
          startVerse: 28,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_7_theft',
            prompt:
                'Have I stolen, cheated, pirated media, or kept borrowed or found property without returning it?',
            confessionPhrase:
                'I stole, cheated, or failed to return property belonging to others.',
          ),
          ExaminationQuestion(
            id: 'tc_7_work',
            prompt:
                'Have I wasted time at work or school, failed to give an honest day’s effort, or treated coworkers unfairly?',
            confessionPhrase:
                'I was dishonest or negligent in my work and duties.',
          ),
          ExaminationQuestion(
            id: 'tc_7_charity',
            prompt:
                'Have I been stingy with the poor, neglected supporting the Church, or wasted money selfishly?',
            confessionPhrase:
                'I failed in generosity toward the poor and the Church.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_8',
        guideId: ExaminationGuideId.tenCommandments,
        order: 8,
        title: 'Eighth Commandment',
        subtitle: 'Thou shalt not bear false witness against thy neighbour.',
        scriptureQuote:
            'Put away lying and speak the truth every man with his neighbour.',
        bibleLink: BiblePassageLink(
          bookName: 'Ephesians',
          chapter: 4,
          startVerse: 25,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_8_lying',
            prompt:
                'Have I lied, exaggerated, or deceived others to protect my pride or avoid consequences?',
            confessionPhrase: 'I lied or deceived others.',
          ),
          ExaminationQuestion(
            id: 'tc_8_gossip',
            prompt:
                'Have I gossiped, unnecessarily revealed someone’s faults (detraction), or spread falsehoods (calumny)?',
            confessionPhrase:
                'I gossiped or damaged another person’s reputation.',
          ),
          ExaminationQuestion(
            id: 'tc_8_judgment',
            prompt:
                'Have I rashly judged others’ motives or listened eagerly to uncharitable talk without charity?',
            confessionPhrase:
                'I rashly judged others or participated in uncharitable gossip.',
          ),
          ExaminationQuestion(
            id: 'tc_8_secrets',
            prompt:
                'Have I broken a confidence or betrayed a trust placed in me?',
            confessionPhrase: 'I betrayed a confidence entrusted to me.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_9',
        guideId: ExaminationGuideId.tenCommandments,
        order: 9,
        title: 'Ninth Commandment',
        subtitle: 'Thou shalt not covet thy neighbour’s wife.',
        scriptureQuote:
            'Blessed are the clean of heart: for they shall see God.',
        bibleLink: BiblePassageLink(
          bookName: 'Matthew',
          chapter: 5,
          startVerse: 8,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_9_thoughts',
            prompt:
                'Have I willfully entertained impure thoughts, fantasies, or lustful desires?',
            confessionPhrase: 'I entertained impure thoughts and desires.',
          ),
          ExaminationQuestion(
            id: 'tc_9_custody',
            prompt:
                'Have I failed to guard custody of my eyes and heart, or coveted another person’s spouse or relationship?',
            confessionPhrase:
                'I failed to guard custody of my eyes and heart against lustful desires.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'tc_10',
        guideId: ExaminationGuideId.tenCommandments,
        order: 10,
        title: 'Tenth Commandment',
        subtitle: 'Thou shalt not covet thy neighbour’s goods.',
        scriptureQuote: 'Take heed and beware of all covetousness.',
        bibleLink: BiblePassageLink(
          bookName: 'Luke',
          chapter: 12,
          startVerse: 15,
        ),
        questions: [
          ExaminationQuestion(
            id: 'tc_10_envy',
            prompt:
                'Have I been envious of others’ possessions, talents, relationships, or success?',
            confessionPhrase:
                'I gave in to envy and jealousy of others’ blessings.',
          ),
          ExaminationQuestion(
            id: 'tc_10_greed',
            prompt:
                'Have I been excessively attached to money, comfort, or material possessions, complaining instead of giving thanks?',
            confessionPhrase:
                'I was greedy, materialistic, and ungrateful for God’s blessings.',
          ),
        ],
      ),
    ],
  );

  // ---------------------------------------------------------------------------
  // 2. THE SEVEN DEADLY SINS
  // ---------------------------------------------------------------------------
  static const ExaminationGuide sevenDeadlySinsGuide = ExaminationGuide(
    id: ExaminationGuideId.sevenDeadlySins,
    description:
        'Examine the seven capital vices that lie at the root of sinful '
        'habits, paired with the Christian virtues that heal them.',
    sections: [
      ExaminationSection(
        id: 'sds_pride',
        guideId: ExaminationGuideId.sevenDeadlySins,
        order: 1,
        title: 'Pride',
        subtitle: 'Contrary Virtue: Humility',
        scriptureQuote:
            'God resisteth the proud, and giveth grace to the humble.',
        bibleLink: BiblePassageLink(
          bookName: 'James',
          chapter: 4,
          startVerse: 6,
        ),
        questions: [
          ExaminationQuestion(
            id: 'sds_pride_superior',
            prompt:
                'Have I looked down on others, judged them harshly, or sought praise and attention for myself?',
            confessionPhrase:
                'I gave in to pride, vanity, and looking down on others.',
          ),
          ExaminationQuestion(
            id: 'sds_pride_stubborn',
            prompt:
                'Have I refused to admit when I was wrong, rejected correction, or clung stubbornly to my own will?',
            confessionPhrase:
                'I was stubborn and refused to admit my faults or accept correction.',
          ),
          ExaminationQuestion(
            id: 'sds_pride_self_reliance',
            prompt:
                'Have I trusted only in my own abilities rather than relying humbly on God’s grace?',
            confessionPhrase:
                'I relied proudly on myself instead of trusting humbly in God.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'sds_greed',
        guideId: ExaminationGuideId.sevenDeadlySins,
        order: 2,
        title: 'Greed',
        subtitle: 'Contrary Virtue: Generosity',
        scriptureQuote: 'Where thy treasure is, there is thy heart also.',
        bibleLink: BiblePassageLink(
          bookName: 'Matthew',
          chapter: 6,
          startVerse: 21,
        ),
        questions: [
          ExaminationQuestion(
            id: 'sds_greed_hoard',
            prompt:
                'Have I hoarded money or possessions out of selfishness or anxiety rather than sharing generously?',
            confessionPhrase:
                'I was selfish with my resources and failed in generosity.',
          ),
          ExaminationQuestion(
            id: 'sds_greed_materialism',
            prompt:
                'Have I measured my worth or others’ worth by wealth, status, or material things?',
            confessionPhrase:
                'I gave in to materialism and excessive attachment to wealth.',
          ),
          ExaminationQuestion(
            id: 'sds_greed_time',
            prompt:
                'Have I been stingy with my time and attention when family, friends, or the poor needed me?',
            confessionPhrase:
                'I withheld my time and charity from those in need.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'sds_lust',
        guideId: ExaminationGuideId.sevenDeadlySins,
        order: 3,
        title: 'Lust',
        subtitle: 'Contrary Virtue: Chastity',
        scriptureQuote: 'Glorify and bear God in your body.',
        bibleLink: BiblePassageLink(
          bookName: '1 Corinthians',
          chapter: 6,
          startVerse: 19,
          endVerse: 20,
        ),
        questions: [
          ExaminationQuestion(
            id: 'sds_lust_thoughts',
            prompt:
                'Have I indulged lustful thoughts, looked at others as objects, or failed to guard my eyes and imagination?',
            confessionPhrase:
                'I indulged lustful thoughts and failed to guard custody of my eyes.',
          ),
          ExaminationQuestion(
            id: 'sds_lust_actions',
            prompt: 'Have I engaged in impure acts or viewed pornography?',
            confessionPhrase:
                'I fell into sins of impurity or viewed pornography.',
            graveMatterHint: true,
          ),
          ExaminationQuestion(
            id: 'sds_lust_occasions',
            prompt:
                'Have I knowingly put myself in near occasions of impurity online or in person?',
            confessionPhrase:
                'I carelessly entered near occasions of sin against chastity.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'sds_envy',
        guideId: ExaminationGuideId.sevenDeadlySins,
        order: 4,
        title: 'Envy',
        subtitle: 'Contrary Virtue: Gratitude & Charity',
        scriptureQuote: 'Charity envieth not, dealeth not perversely.',
        bibleLink: BiblePassageLink(
          bookName: '1 Corinthians',
          chapter: 13,
          startVerse: 4,
        ),
        questions: [
          ExaminationQuestion(
            id: 'sds_envy_resent',
            prompt:
                'Have I felt bitter or resentful over another person’s gifts, success, or good fortune?',
            confessionPhrase: 'I resented others’ good fortune out of envy.',
          ),
          ExaminationQuestion(
            id: 'sds_envy_schadenfreude',
            prompt:
                'Have I secretly rejoiced when someone I disliked struggled or failed?',
            confessionPhrase:
                'I took uncharitable satisfaction in another person’s misfortune.',
          ),
          ExaminationQuestion(
            id: 'sds_envy_compare',
            prompt:
                'Have I undermined others through gossip or comparison instead of thanking God for His gifts to me?',
            confessionPhrase:
                'I compared myself enviously with others and spoke uncharitably.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'sds_gluttony',
        guideId: ExaminationGuideId.sevenDeadlySins,
        order: 5,
        title: 'Gluttony',
        subtitle: 'Contrary Virtue: Temperance',
        scriptureQuote: 'Whether you eat or drink, do all to the glory of God.',
        bibleLink: BiblePassageLink(
          bookName: '1 Corinthians',
          chapter: 10,
          startVerse: 31,
        ),
        questions: [
          ExaminationQuestion(
            id: 'sds_gluttony_excess',
            prompt:
                'Have I overindulged in food, drink, or alcohol beyond reasonable need and health?',
            confessionPhrase:
                'I overindulged in food or drink out of intemperance.',
          ),
          ExaminationQuestion(
            id: 'sds_gluttony_screens',
            prompt:
                'Have I numbed myself with excessive screen time, entertainment, or comfort to avoid my duties or prayer?',
            confessionPhrase:
                'I indulged excessively in entertainment and comfort at the expense of prayer and duty.',
          ),
          ExaminationQuestion(
            id: 'sds_gluttony_fast',
            prompt:
                'Have I neglected reasonable self-denial, fasting, and mortification?',
            confessionPhrase:
                'I neglected self-denial and Christian mortification.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'sds_anger',
        guideId: ExaminationGuideId.sevenDeadlySins,
        order: 6,
        title: 'Anger',
        subtitle: 'Contrary Virtue: Patience & Meekness',
        scriptureQuote: 'Let not the sun go down upon your anger.',
        bibleLink: BiblePassageLink(
          bookName: 'Ephesians',
          chapter: 4,
          startVerse: 26,
          endVerse: 27,
        ),
        questions: [
          ExaminationQuestion(
            id: 'sds_anger_outburst',
            prompt:
                'Have I lost my temper, shouted, or reacted with impatience and sharpness toward others?',
            confessionPhrase:
                'I lost my temper and acted with impatience and anger.',
          ),
          ExaminationQuestion(
            id: 'sds_anger_grudge',
            prompt:
                'Have I held onto grudges, nursed bitterness, or sought revenge instead of forgiving?',
            confessionPhrase:
                'I held grudges and refused to forgive from the heart.',
          ),
          ExaminationQuestion(
            id: 'sds_anger_sarcasm',
            prompt:
                'Have I used cutting sarcasm or silent treatment to punish someone?',
            confessionPhrase: 'I used sarcasm or coldness to hurt others.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'sds_sloth',
        guideId: ExaminationGuideId.sevenDeadlySins,
        order: 7,
        title: 'Sloth',
        subtitle: 'Contrary Virtue: Diligence & Zeal',
        scriptureQuote:
            'In carefulness not slothful. In spirit fervent. Serving the Lord.',
        bibleLink: BiblePassageLink(
          bookName: 'Romans',
          chapter: 12,
          startVerse: 11,
        ),
        questions: [
          ExaminationQuestion(
            id: 'sds_sloth_spiritual',
            prompt:
                'Have I been lukewarm in my spiritual life, putting off prayer, Scripture, or the sacraments out of laziness?',
            confessionPhrase:
                'I was lukewarm and slothful in prayer and the spiritual life.',
          ),
          ExaminationQuestion(
            id: 'sds_sloth_duties',
            prompt:
                'Have I procrastinated or neglected important responsibilities at home, work, or school?',
            confessionPhrase:
                'I neglected my responsibilities through laziness and procrastination.',
          ),
          ExaminationQuestion(
            id: 'sds_sloth_charity',
            prompt:
                'Have I ignored opportunities to do good because it felt inconvenient?',
            confessionPhrase:
                'I omitted acts of charity out of convenience and laziness.',
          ),
        ],
      ),
    ],
  );

  // ---------------------------------------------------------------------------
  // 3. DAILY / BRIEF EXAMEN
  // ---------------------------------------------------------------------------
  static const ExaminationGuide dailyExamenGuide = ExaminationGuide(
    id: ExaminationGuideId.dailyExamen,
    description:
        'A concise four-part examination ideal for frequent confession or '
        'when preparing shortly before entering the confessional.',
    sections: [
      ExaminationSection(
        id: 'de_god',
        guideId: ExaminationGuideId.dailyExamen,
        order: 1,
        title: 'Love of God',
        subtitle: 'Prayer, Mass, and faithfulness',
        scriptureQuote:
            'Create a clean heart in me, O God: and renew a right spirit within my bowels.',
        bibleLink: BiblePassageLink(
          bookName: 'Psalms',
          chapter: 50,
          startVerse: 12,
        ),
        questions: [
          ExaminationQuestion(
            id: 'de_god_prayer',
            prompt:
                'Have I neglected prayer, rushed through it without love, or failed to thank God for His blessings?',
            confessionPhrase:
                'I neglected prayer and lacked gratitude toward God.',
          ),
          ExaminationQuestion(
            id: 'de_god_mass',
            prompt:
                'Have I missed Sunday Mass, been irreverent in church, or used God’s name carelessly?',
            confessionPhrase:
                'I failed in reverence toward God, His Name, or Sunday Mass.',
          ),
          ExaminationQuestion(
            id: 'de_god_trust',
            prompt:
                'Have I given in to anxiety, complaining, or distrust in God’s providence?',
            confessionPhrase:
                'I gave in to distrust and complaining instead of trusting God.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'de_neighbor',
        guideId: ExaminationGuideId.dailyExamen,
        order: 2,
        title: 'Love of Neighbor',
        subtitle: 'Patience, speech, and mercy',
        scriptureQuote:
            'A new commandment I give unto you: That you love one another.',
        bibleLink: BiblePassageLink(
          bookName: 'John',
          chapter: 13,
          startVerse: 34,
        ),
        questions: [
          ExaminationQuestion(
            id: 'de_neighbor_patience',
            prompt:
                'Have I been impatient, irritable, or unkind with family, friends, or strangers?',
            confessionPhrase:
                'I was impatient, irritable, or unkind to others.',
          ),
          ExaminationQuestion(
            id: 'de_neighbor_speech',
            prompt:
                'Have I gossiped, lied, judged others rashly, or spoken words that tore someone down?',
            confessionPhrase:
                'I sinned in speech through gossip, dishonesty, or harsh judgment.',
          ),
          ExaminationQuestion(
            id: 'de_neighbor_forgiveness',
            prompt:
                'Have I held onto resentment or refused to forgive someone?',
            confessionPhrase:
                'I held onto resentment and withheld forgiveness.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'de_heart',
        guideId: ExaminationGuideId.dailyExamen,
        order: 3,
        title: 'Purity & Self-Mastery',
        subtitle: 'Custody of heart, mind, and senses',
        scriptureQuote:
            'Walk in the spirit, and you shall not fulfill the lusts of the flesh.',
        bibleLink: BiblePassageLink(
          bookName: 'Galatians',
          chapter: 5,
          startVerse: 16,
        ),
        questions: [
          ExaminationQuestion(
            id: 'de_heart_chastity',
            prompt:
                'Have I entertained impure thoughts, viewed immodest content, or sinned against chastity?',
            confessionPhrase:
                'I sinned against purity in thought, look, or action.',
          ),
          ExaminationQuestion(
            id: 'de_heart_temperance',
            prompt:
                'Have I overindulged in food, drink, screens, or selfish comfort?',
            confessionPhrase:
                'I lacked temperance in food, drink, or entertainment.',
          ),
          ExaminationQuestion(
            id: 'de_heart_pride',
            prompt: 'Have I acted out of pride, vanity, or envy toward others?',
            confessionPhrase: 'I gave in to pride, vanity, or envy.',
          ),
        ],
      ),
      ExaminationSection(
        id: 'de_duties',
        guideId: ExaminationGuideId.dailyExamen,
        order: 4,
        title: 'Duties & Omissions',
        subtitle: 'Stewardship of vocation, work, and charity',
        scriptureQuote:
            'To him therefore who knoweth to do good, and doth it not, to him it is sin.',
        bibleLink: BiblePassageLink(
          bookName: 'James',
          chapter: 4,
          startVerse: 17,
        ),
        questions: [
          ExaminationQuestion(
            id: 'de_duties_work',
            prompt:
                'Have I neglected my daily responsibilities at home, work, or school through laziness?',
            confessionPhrase:
                'I neglected my daily duties through laziness or procrastination.',
          ),
          ExaminationQuestion(
            id: 'de_duties_honesty',
            prompt:
                'Have I been dishonest, unfair, or selfish in my dealings with others?',
            confessionPhrase:
                'I was dishonest, unfair, or selfish in my dealings.',
          ),
          ExaminationQuestion(
            id: 'de_duties_omission',
            prompt:
                'Have I failed to help someone in need when I had the opportunity to love them?',
            confessionPhrase:
                'I omitted acts of kindness and service I ought to have done.',
          ),
        ],
      ),
    ],
  );
}
