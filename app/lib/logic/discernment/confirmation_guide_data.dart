import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/thematic_database.dart';

/// Modes for launching the vertical swipeable quote reader from the
/// Confirmation Discernment Hub.
enum ConfirmationQuoteStreamMode {
  scriptureAndFathers,
  scriptureOnly,
  patristicConfirmation,
  holySpiritAndGrace,
}

/// Shared Pentecost crimson, antique gold, and warm parchment palette tokens
/// harmonized across all Confirmation Discernment Hub widgets.
class ConfirmationGuideColors {
  const ConfirmationGuideColors._();

  static const Color pentecostCrimsonLight = Color(0xFF8B1E24);
  static const Color pentecostCrimsonDark = Color(0xFFD96B6F);
  static const Color goldTextLight = Color(0xFF855900);
  static const Color goldTextDark = Color(0xFFE8C87A);
  static const Color parchmentLight = Color(0xFFFBF8F1);
  static const Color warmGoldCardLight = Color(0xFFFDF8EE);
  static const Color warmGoldCardDark = Color(0xFF252119);
}

/// Represents one of the Seven Gifts of the Holy Spirit (Isaiah 11:2–3).
class ConfirmationSpiritGift {
  final String id;
  final String name;
  final String latinName;
  final IconData icon;
  final String summary;
  final String prayerPrompt;

  const ConfirmationSpiritGift({
    required this.id,
    required this.name,
    required this.latinName,
    required this.icon,
    required this.summary,
    required this.prayerPrompt,
  });
}

/// Deep link into a specific book, volume, section, or item inside Twelve Stars'
/// Library (offline [LibraryReaderScreen] or web [WebsiteViewerScreen]).
class ConfirmationLibraryLink {
  final String id;
  final String bookId;
  final String? volumeKey;
  final String? sectionId;
  final int? itemIndex;
  final String? webUrl;
  final String? webParagraph;
  final String label;
  final String subtitle;

  const ConfirmationLibraryLink({
    required this.id,
    required this.bookId,
    this.volumeKey,
    this.sectionId,
    this.itemIndex,
    this.webUrl,
    this.webParagraph,
    required this.label,
    required this.subtitle,
  });
}

/// One chronological step in the Rite of Confirmation during Mass.
class ConfirmationMassStep {
  final int stepNumber;
  final String shortLabel;
  final String title;
  final String timing;
  final String description;
  final String? dialogue;
  final IconData icon;

  const ConfirmationMassStep({
    required this.stepNumber,
    required this.shortLabel,
    required this.title,
    required this.timing,
    required this.description,
    this.dialogue,
    required this.icon,
  });
}

/// The three sequential stages of the classic Catholic apologetic progression
/// inside Section 3 ("Faith & Reason") of the Confirmation Discernment Hub.
enum ConfirmationApologeticStage { godExists, whyChristianity, whyCatholicism }

/// A single apologetic entry anchored by a verbatim primary-source quote,
/// minimal factual context, a secondary witness/takeaway, an optional direct
/// Scripture link, optional Saint profile link, and a direct Library deep-link.
class GodArgumentEntry {
  final String id;
  final String shortLabel;
  final String title;
  final String? workTitle;
  final String? question;
  final String? primaryQuote;
  final String? primaryQuoteAttribution;
  final String summary;
  final String whatWeLearn;
  final BiblePassageLink? bibleLink;
  final String? bibleLabel;
  final String? saintId;
  final String? saintActionLabel;
  final ConfirmationLibraryLink libraryLink;

  const GodArgumentEntry({
    required this.id,
    required this.shortLabel,
    required this.title,
    this.workTitle,
    this.question,
    this.primaryQuote,
    this.primaryQuoteAttribution,
    required this.summary,
    required this.whatWeLearn,
    this.bibleLink,
    this.bibleLabel,
    this.saintId,
    this.saintActionLabel,
    required this.libraryLink,
  });
}

/// Groups one or more arguments from a Catholic thinker (e.g. Aquinas's Five
/// Ways or Anselm's Ontological Argument).
class GodThinkerGroup {
  final String id;
  final String tabLabel;
  final String author;
  final String workTitle;
  final IconData icon;
  final String? subArgumentsHeading;
  final List<GodArgumentEntry> arguments;

  const GodThinkerGroup({
    required this.id,
    required this.tabLabel,
    required this.author,
    required this.workTitle,
    required this.icon,
    this.subArgumentsHeading,
    required this.arguments,
  });
}

/// Concise catechetical overview of the Sacrament of Confirmation & Patron
/// Saint discernment, grounded in Sacred Scripture and the Catechism
/// (CCC 1285–1316).
class ConfirmationGuideData {
  const ConfirmationGuideData._();

  static const String heroTitle = 'Sealed with the Gift of the Holy Spirit';

  static const String introWhatIsConfirmation =
      'Together with Baptism and the Eucharist, Confirmation completes the '
      'sacraments of Christian initiation. Through the laying on of hands and '
      'anointing with sacred Chrism, the bishop invokes the Holy Spirit to '
      'root you more deeply in divine sonship, unite you more firmly to '
      'Christ and His Church, and strengthen you to witness to the Gospel in '
      'word and deed (CCC 1285, 1303).';

  static const String introWhyPatronSaint =
      'By long Catholic custom, candidates choose a Confirmation name — either '
      'their baptismal name or the name of a canonized saint whose life, '
      'virtues, and witness inspire their own walk with Christ. Your patron '
      'becomes a lifelong heavenly friend, model, and intercessor before God.';

  static const BiblePassageLink sevenGiftsScriptureLink = BiblePassageLink(
    bookName: 'Isaiah',
    chapter: 11,
    startVerse: 1,
    endVerse: 3,
  );

  static const List<ConfirmationSpiritGift> sevenGifts = [
    ConfirmationSpiritGift(
      id: 'wisdom',
      name: 'Wisdom',
      latinName: 'Sapientia',
      icon: Icons.wb_sunny_outlined,
      summary:
          'The capacity to savor the things of God and judge all earthly '
          'realities in the light of eternity.',
      prayerPrompt:
          'Lord, teach me to love what You love and see my life as You see it.',
    ),
    ConfirmationSpiritGift(
      id: 'understanding',
      name: 'Understanding',
      latinName: 'Intellectus',
      icon: Icons.lightbulb_outline_rounded,
      summary:
          'Deep spiritual insight into the mysteries of faith, Scripture, and '
          'the hidden workings of grace.',
      prayerPrompt:
          'Holy Spirit, open the eyes of my heart to grasp the truths of Christ.',
    ),
    ConfirmationSpiritGift(
      id: 'counsel',
      name: 'Counsel',
      latinName: 'Consilium',
      icon: Icons.explore_outlined,
      summary:
          'Supernatural prudence that illuminates the right choice in moments '
          'of discernment, temptation, or doubt.',
      prayerPrompt:
          'Guide my decisions each day so I may walk faithfully in Your will.',
    ),
    ConfirmationSpiritGift(
      id: 'fortitude',
      name: 'Fortitude',
      latinName: 'Fortitudo',
      icon: Icons.shield_outlined,
      summary:
          'Steadfast courage to profess the faith, endure trials patiently, '
          'and resist evil without fear.',
      prayerPrompt:
          'Strengthen my heart to bear witness to the Gospel with quiet courage.',
    ),
    ConfirmationSpiritGift(
      id: 'knowledge',
      name: 'Knowledge',
      latinName: 'Scientia',
      icon: Icons.menu_book_outlined,
      summary:
          'Clear recognition of God’s hand in creation and the true value of '
          'created things in relation to salvation.',
      prayerPrompt:
          'Help me use every earthly gift to draw closer to You and serve others.',
    ),
    ConfirmationSpiritGift(
      id: 'piety',
      name: 'Piety',
      latinName: 'Pietas',
      icon: Icons.favorite_border_rounded,
      summary:
          'Filial reverence and affection toward God as a loving Father, '
          'overflowing into charity toward every neighbor.',
      prayerPrompt:
          'Make prayer a joy to my soul and fill me with tender love for Your Church.',
    ),
    ConfirmationSpiritGift(
      id: 'fear_of_the_lord',
      name: 'Fear of the Lord',
      latinName: 'Timor Domini',
      icon: Icons.auto_awesome_outlined,
      summary:
          'Wonder and awe in God’s majesty — a loving dread of offending Him '
          'or being separated from His grace.',
      prayerPrompt:
          'Fill me with holy wonder before Your presence and guard me from sin.',
    ),
  ];

  static const String discernmentPrayer =
      'Lord Jesus, I bring You both my faith and my honest questions. Send '
      'Your Holy Spirit to quiet my doubts, open my mind to truth, and give '
      'me the courage to make this faith truly my own.\n\n'
      'Prepare my heart to be sealed with Your gifts at Confirmation, and '
      'guide me to a patron saint who will walk beside me as a friend and '
      'intercessor for life. Amen.';

  static const String comeHolySpiritPrayer =
      'Come, Holy Spirit, fill the hearts of your faithful and kindle in them '
      'the fire of your love. Send forth your Spirit and they shall be '
      'created. And you shall renew the face of the earth.\n\n'
      'O God, who by the light of the Holy Spirit did instruct the hearts of '
      'the faithful, grant that by the same Holy Spirit we may be truly wise '
      'and ever enjoy his consolations. Through Christ our Lord. Amen.';

  static const String veniCreatorExcerpt =
      'Come, Holy Spirit, Creator come,\n'
      'From your bright heavenly throne!\n'
      'Come, take possession of our souls,\n'
      'And make them all your own.\n\n'
      'You who are sevenfold in your grace,\n'
      'Finger of God’s right hand,\n'
      'His promise, teaching little ones\n'
      'To speak and understand!\n\n'
      'O guide our minds with your blessed light,\n'
      'With love our hearts inflame,\n'
      'And with your strength which never decays\n'
      'Confirm our mortal frame. Amen.';

  static const List<ConfirmationMassStep> massWalkthroughSteps = [
    ConfirmationMassStep(
      stepNumber: 1,
      shortLabel: '1. Call',
      title: 'Presentation of Candidates',
      timing: 'Right after the Gospel',
      description:
          'Your pastor calls the Confirmation candidates forward by name. You '
          'stand together before the Bishop so the Church sees you are ready '
          'to receive the Sacrament.',
      icon: Icons.record_voice_over_outlined,
    ),
    ConfirmationMassStep(
      stepNumber: 2,
      shortLabel: '2. Promises',
      title: 'Renewal of Baptismal Promises',
      timing: 'After the Bishop’s homily',
      description:
          'Your parents and godparents spoke these promises at your Baptism. '
          'Now you stand and personally renounce sin and profess the Catholic '
          'faith as your own.',
      dialogue:
          'Bishop: “Do you believe in God, the Father Almighty...?”\n'
          'You: “I do.”',
      icon: Icons.handshake_outlined,
    ),
    ConfirmationMassStep(
      stepNumber: 3,
      shortLabel: '3. Hands',
      title: 'Laying On of Hands',
      timing: 'Candidates stand together',
      description:
          'Just as the Apostles Peter and John laid hands on the baptized in '
          'Samaria (Acts 8:17), the Bishop extends his hands over all '
          'candidates and calls down the Seven Gifts of the Holy Spirit.',
      dialogue:
          'Prayer of Isaiah 11: Wisdom, Understanding, Counsel, Fortitude, '
          'Knowledge, Piety, and Fear of the Lord.',
      icon: Icons.front_hand_outlined,
    ),
    ConfirmationMassStep(
      stepNumber: 4,
      shortLabel: '4. Chrism',
      title: 'Anointing with Sacred Chrism',
      timing: 'The essential moment of the Sacrament',
      description:
          'You walk up with your sponsor, who rests their right hand on your '
          'right shoulder and tells the Bishop your Confirmation name. The '
          'Bishop dips his thumb in fragrant Chrism and traces a Cross on your '
          'forehead.',
      dialogue:
          'Bishop: “[Name], be sealed with the Gift of the Holy Spirit.”\n'
          'You: “Amen.”\n'
          'Bishop: “Peace be with you.”\n'
          'You: “And with your spirit.”',
      icon: Icons.local_fire_department_rounded,
    ),
    ConfirmationMassStep(
      stepNumber: 5,
      shortLabel: '5. Mass',
      title: 'Eucharist & Sending Forth',
      timing: 'Liturgy of the Eucharist',
      description:
          'Now sealed with an indelible spiritual mark as a full witness of '
          'Christ, you celebrate the Eucharist and go forth to live the Gospel '
          'in daily life.',
      icon: Icons.church_outlined,
    ),
  ];

  static const List<({String id, String label, BiblePassageLink link})>
  sacramentBibleLinks = [
    (
      id: 'acts_8',
      label: 'Acts 8:14–17',
      link: BiblePassageLink(
        bookName: 'Acts',
        chapter: 8,
        startVerse: 14,
        endVerse: 17,
      ),
    ),
    (
      id: '2cor_1',
      label: '2 Cor 1:21–22',
      link: BiblePassageLink(
        bookName: '2 Corinthians',
        chapter: 1,
        startVerse: 21,
        endVerse: 22,
      ),
    ),
    (
      id: 'acts_2',
      label: 'Acts 2:1–4',
      link: BiblePassageLink(
        bookName: 'Acts',
        chapter: 2,
        startVerse: 1,
        endVerse: 4,
      ),
    ),
  ];

  static const List<ConfirmationLibraryLink> sacramentLibraryLinks = [
    ConfirmationLibraryLink(
      id: 'ccc_confirmation',
      bookId: 'ccc_usccb',
      webUrl: 'https://www.vatican.va/archive/ENG0015/__P3Q.HTM',
      webParagraph: '1286',
      label: 'Catechism · §1286–1292',
      subtitle: 'CCC §1286–1292 · Confirmation in the Economy of Salvation',
    ),
    ConfirmationLibraryLink(
      id: 'cyril_chrism',
      bookId: 'cyril_catechetical_lectures',
      volumeKey: 'vol4',
      sectionId: 'sec_cyril_lectures_vol4_3',
      label: 'St. Cyril · On Holy Chrism',
      subtitle: 'Mystagogic Lecture III on Confirmation',
    ),
    ConfirmationLibraryLink(
      id: 'baltimore_confirmation',
      bookId: 'baltimore_catechism',
      volumeKey: 'no2',
      sectionId: 'sec_16',
      label: 'Baltimore Catechism · Lesson 15',
      subtitle: 'Clear Q&A on Confirmation',
    ),
    ConfirmationLibraryLink(
      id: 'summa_confirmation',
      bookId: 'summa_theologiae',
      volumeKey: 'tertia_pars',
      sectionId: 'q_72',
      label: 'Summa III, q. 72',
      subtitle: 'St. Thomas Aquinas on Confirmation',
    ),
  ];

  static const List<({String id, String label, BiblePassageLink link})>
  godExistenceBibleLinks = [
    (
      id: 'rom_1_20',
      label: 'Romans 1:20',
      link: BiblePassageLink(bookName: 'Romans', chapter: 1, startVerse: 20),
    ),
    (
      id: 'wis_13_1_5',
      label: 'Wisdom 13:1–5',
      link: BiblePassageLink(
        bookName: 'Wisdom',
        chapter: 13,
        startVerse: 1,
        endVerse: 5,
      ),
    ),
  ];

  static const List<GodThinkerGroup> godExistenceThinkers = [
    GodThinkerGroup(
      id: 'aquinas',
      tabLabel: 'St. Thomas Aquinas',
      author: 'St. Thomas Aquinas (1225–1274)',
      workTitle: 'Summa Theologiae I, q. 2, a. 3',
      icon: Icons.account_balance_outlined,
      subArgumentsHeading: 'THE FIVE WAYS',
      arguments: [
        GodArgumentEntry(
          id: 'aquinas_motion',
          shortLabel: '1. Motion',
          title: 'The First Way: Change (The Unmoved Mover)',
          primaryQuote:
              '“It is certain, and evident to our senses, that in the world some '
              'things are in motion... Therefore it is necessary to arrive at a '
              'first mover, put in motion by no other; and this everyone '
              'understands to be God.”',
          primaryQuoteAttribution:
              'St. Thomas Aquinas, Summa Theologiae I, q. 2, a. 3',
          summary:
              'Nothing shifts from potentiality to actuality by itself; a chain '
              'of dependent movers requires an Unmoved First Mover.',
          whatWeLearn:
              'God is Pure Actuality — not one more moving part inside the '
              'universe, but the sustaining source of all change.',
          libraryLink: ConfirmationLibraryLink(
            id: 'summa_i_q2_a3_motion',
            bookId: 'summa_theologiae',
            volumeKey: 'prima_pars',
            sectionId: 'q_2',
            itemIndex: 30,
            label: 'Read Summa I, q. 2, a. 3',
            subtitle: 'The First Way — Argument from Motion',
          ),
        ),
        GodArgumentEntry(
          id: 'aquinas_cause',
          shortLabel: '2. Cause',
          title: 'The Second Way: First Efficient Cause',
          primaryQuote:
              '“There is no case known (neither is it, indeed, possible) in '
              'which a thing is found to be the efficient cause of itself; for '
              'so it would be prior to itself, which is impossible... Therefore '
              'it is necessary to admit a first efficient cause, to which '
              'everyone gives the name of God.”',
          primaryQuoteAttribution:
              'St. Thomas Aquinas, Summa Theologiae I, q. 2, a. 3',
          summary:
              'Ordered series of simultaneous causes cannot stretch back '
              'infinitely without an uncaused First Cause.',
          whatWeLearn:
              'God is the uncaused foundation sustaining every secondary cause '
              'in nature right now.',
          libraryLink: ConfirmationLibraryLink(
            id: 'summa_i_q2_a3_cause',
            bookId: 'summa_theologiae',
            volumeKey: 'prima_pars',
            sectionId: 'q_2',
            itemIndex: 31,
            label: 'Read Summa I, q. 2, a. 3',
            subtitle: 'The Second Way — First Cause',
          ),
        ),
        GodArgumentEntry(
          id: 'aquinas_contingency',
          shortLabel: '3. Necessity',
          title: 'The Third Way: Contingency & Necessity',
          primaryQuote:
              '“We find in nature things that are possible to be and not to be... '
              'Therefore, if everything is possible not to be, then at one time '
              'there could have been nothing in existence. Now if this were '
              'true, even now there would be nothing in existence.”',
          primaryQuoteAttribution:
              'St. Thomas Aquinas, Summa Theologiae I, q. 2, a. 3',
          summary:
              'Contingent beings that come into existence and perish point to a '
              'Necessary Being that exists of itself.',
          whatWeLearn:
              'God is Necessary Being itself — “I AM WHO AM” (Exodus 3:14).',
          libraryLink: ConfirmationLibraryLink(
            id: 'summa_i_q2_a3_contingency',
            bookId: 'summa_theologiae',
            volumeKey: 'prima_pars',
            sectionId: 'q_2',
            itemIndex: 32,
            label: 'Read Summa I, q. 2, a. 3',
            subtitle: 'The Third Way — Possibility & Necessity',
          ),
        ),
        GodArgumentEntry(
          id: 'aquinas_perfection',
          shortLabel: '4. Perfection',
          title: 'The Fourth Way: Degrees of Goodness & Truth',
          primaryQuote:
              '“Among beings there are some more and some less good, true, '
              'noble and the like. But ‘more’ and ‘less’ are predicated of '
              'different things, according as they resemble in their different '
              'ways something which is the maximum.”',
          primaryQuoteAttribution:
              'St. Thomas Aquinas, Summa Theologiae I, q. 2, a. 3',
          summary:
              'Objective degrees of goodness, truth, and nobility imply a '
              'supreme standard from which all lesser goods derive.',
          whatWeLearn:
              'God is not merely one good being among others — He is Goodness, '
              'Truth, and Being itself.',
          libraryLink: ConfirmationLibraryLink(
            id: 'summa_i_q2_a3_perfection',
            bookId: 'summa_theologiae',
            volumeKey: 'prima_pars',
            sectionId: 'q_2',
            itemIndex: 33,
            label: 'Read Summa I, q. 2, a. 3',
            subtitle: 'The Fourth Way — Gradation of Being',
          ),
        ),
        GodArgumentEntry(
          id: 'aquinas_design',
          shortLabel: '5. Design',
          title: 'The Fifth Way: Governance & Purpose',
          primaryQuote:
              '“Now whatever lacks intelligence cannot move towards an end, '
              'unless it be directed by some being endowed with knowledge and '
              'intelligence; as the arrow is shot to its mark by the archer.”',
          primaryQuoteAttribution:
              'St. Thomas Aquinas, Summa Theologiae I, q. 2, a. 3',
          summary:
              'Unconscious natural bodies consistently act toward ordered ends, '
              'pointing to a directing Intelligence.',
          whatWeLearn:
              'Cosmic order reflects a Supreme Mind who knows and governs all '
              'creation.',
          libraryLink: ConfirmationLibraryLink(
            id: 'summa_i_q2_a3_design',
            bookId: 'summa_theologiae',
            volumeKey: 'prima_pars',
            sectionId: 'q_2',
            itemIndex: 34,
            label: 'Read Summa I, q. 2, a. 3',
            subtitle: 'The Fifth Way — Governance of the World',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'anselm',
      tabLabel: 'St. Anselm',
      author: 'St. Anselm of Canterbury (1033–1109)',
      workTitle: 'Proslogion, Ch. 2–3',
      icon: Icons.psychology_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'anselm_ontological',
          shortLabel: 'Ontological',
          title: 'The Ontological Argument (Perfection Itself)',
          primaryQuote:
              '“And indeed, we believe that you are a being than which nothing '
              'greater can be conceived... And it assuredly exists so truly, '
              'that it cannot be conceived not to exist.”',
          primaryQuoteAttribution:
              'St. Anselm of Canterbury, Proslogion, Ch. 2–3',
          summary:
              'A being existing only in the mind is lesser than one existing in '
              'reality; therefore the greatest conceivable being must exist.',
          whatWeLearn:
              'God is not a finite creature inside the universe — He is '
              'infinite perfection itself.',
          libraryLink: ConfirmationLibraryLink(
            id: 'anselm_proslogion_ch2',
            bookId: 'anselm_proslogion',
            sectionId: 'sec_anselm_proslogion_2',
            label: 'Read Proslogion Ch. 2',
            subtitle: 'St. Anselm · Faith Seeking Understanding',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'augustine',
      tabLabel: 'St. Augustine',
      author: 'St. Augustine of Hippo (354–430)',
      workTitle: 'The Confessions, Book I, Ch. 1',
      icon: Icons.favorite_border_rounded,
      arguments: [
        GodArgumentEntry(
          id: 'augustine_restless_heart',
          shortLabel: 'Restless Heart',
          title: 'The Argument from Infinite Desire (The Restless Heart)',
          primaryQuote:
              '“You move us to delight in praising You; for You have made us '
              'for Yourself, and our hearts are restless until they rest in '
              'You.”',
          primaryQuoteAttribution:
              'St. Augustine of Hippo, Confessions I.1 (AD 397)',
          summary:
              'In Book X.6 he adds: “I asked the earth; and it answered, I am '
              'not He... I asked the heavens, the sun, moon, and stars: '
              'Neither, say they, are we the God whom you seek.”',
          whatWeLearn:
              'No finite creature satisfies the soul’s longing for infinite '
              'truth and love.',
          libraryLink: ConfirmationLibraryLink(
            id: 'augustine_confessions_b1',
            bookId: 'augustine_confessions',
            volumeKey: 'book1',
            sectionId: 'sec_augustine_confessions_b1_1',
            label: 'Read Confessions Book I',
            subtitle: 'St. Augustine · Book I, Ch. 1',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'bonaventure',
      tabLabel: 'St. Bonaventure',
      author: 'St. Bonaventure (1221–1274)',
      workTitle: 'The Mind’s Road to God',
      icon: Icons.wb_sunny_outlined,
      subArgumentsHeading: 'TWO STEPS UP THE LADDER',
      arguments: [
        GodArgumentEntry(
          id: 'bonaventure_vestiges',
          shortLabel: '1. Footprints',
          title: 'Footprints of God in Creation',
          workTitle: 'The Mind’s Road to God — Stage I',
          primaryQuote:
              '“Considering created things in their weight, number, and '
              'measure, we perceive that they are vestiges of the Creator... '
              'power in the magnitude and vastness of things, wisdom in their '
              'beauty and variety, and goodness in their utility and bounty.”',
          primaryQuoteAttribution:
              'St. Bonaventure, Itinerarium Mentis in Deum I.11 (1259)',
          summary:
              'Written on Mount La Verna, tracing the Creator’s power, wisdom, '
              'and goodness directly through the visible universe.',
          whatWeLearn:
              'Creation is a mirror of God’s power, wisdom, and generosity '
              '(Wisdom 11:21).',
          libraryLink: ConfirmationLibraryLink(
            id: 'bonaventure_vestiges_link',
            bookId: 'bonaventure_minds_road_to_god',
            sectionId: 'sec_bonaventure_minds_road_2',
            itemIndex: 7,
            label: 'Read Mind’s Road · Stage I',
            subtitle: 'St. Bonaventure · Weight, Number & Measure',
          ),
        ),
        GodArgumentEntry(
          id: 'bonaventure_being',
          shortLabel: '2. Pure Being',
          title: 'The Light of Pure Being (“I AM WHO AM”)',
          workTitle: 'The Mind’s Road to God — Stage V',
          primaryQuote:
              '“For Being itself is so primary, simple, absolute, and necessary '
              'that it cannot even be conceived not to be. Non-being is only '
              'understood through the privation of being, just as darkness is '
              'only understood through the absence of light.”',
          primaryQuoteAttribution:
              'St. Bonaventure, Itinerarium Mentis in Deum V.3 (1259)',
          summary:
              'Even denying existence presupposes the concept of Pure Being.',
          whatWeLearn:
              'God is Pure Being itself — the first light of the intellect.',
          libraryLink: ConfirmationLibraryLink(
            id: 'bonaventure_being_link',
            bookId: 'bonaventure_minds_road_to_god',
            sectionId: 'sec_bonaventure_minds_road_6',
            itemIndex: 2,
            label: 'Read Mind’s Road · Stage V',
            subtitle: 'St. Bonaventure · Contemplating Pure Being',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'gregory_nazianzus',
      tabLabel: 'St. Gregory of Nazianzus',
      author: 'St. Gregory of Nazianzus (c. 329–390)',
      workTitle: 'Second Theological Oration, Ch. 6',
      icon: Icons.music_note_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'gregory_lute',
          shortLabel: 'The Lute',
          title: 'The Lute & the Lutemaker',
          primaryQuote:
              '“Now our very eyes and the Law of Nature teach us that God '
              'exists and that He is the Efficient and Maintaining Cause of all '
              'things... For how could this Universe have come into being or '
              'been put together, unless God had called it into existence, and '
              'held it together?”',
          primaryQuoteAttribution:
              'St. Gregory of Nazianzus, Oration 28, Ch. 6 (AD 380)',
          summary:
              'He compares the cosmos to a well-made lute whose music reveals '
              'both a lutemaker and a musician even when unseen.',
          whatWeLearn:
              'Natural reason recognizes the Creator through visible cosmic '
              'order.',
          libraryLink: ConfirmationLibraryLink(
            id: 'gregory_oration2_ch6',
            bookId: 'gregory_theological_orations',
            volumeKey: 'oration2',
            sectionId: 'sec_gregory_theological_orations_oration2_6',
            itemIndex: 0,
            label: 'Read Oration II, Ch. 6',
            subtitle: 'St. Gregory the Theologian · Visible Order & God',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'damascene',
      tabLabel: 'St. John Damascene',
      author: 'St. John of Damascus (c. 675–749)',
      workTitle: 'Exact Exposition of the Orthodox Faith, I.3',
      icon: Icons.public_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'damascene_harmony',
          shortLabel: 'Cosmic Harmony',
          title: 'Mutability & Cosmic Harmony',
          primaryQuote:
              '“All things, that exist, are either created or uncreated. If, '
              'then, things are created, it follows that they are also wholly '
              'mutable... And even the very continuity of the creation, and its '
              'preservation and government, teach us that there does exist a '
              'Deity.”',
          primaryQuoteAttribution:
              'St. John of Damascus, De Fide Orthodoxa I.3 (8th cent.)',
          summary:
              'Opposing elements — fire, water, air, and earth — remain united '
              'in one ordered world rather than tearing apart.',
          whatWeLearn:
              'A mutable universe requires an uncreated, unchanging Creator who '
              'holds it together.',
          libraryLink: ConfirmationLibraryLink(
            id: 'damascene_orthodox_b1_ch3',
            bookId: 'john_damascene_orthodox_faith',
            volumeKey: 'book1',
            sectionId: 'sec_damascene_orthodox_faith_b1_3',
            label: 'Read Orthodox Faith I.3',
            subtitle: 'Proof that there is a God',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'vatican_i',
      tabLabel: 'Vatican I',
      author: 'First Vatican Council (1870)',
      workTitle: 'Dei Filius, Ch. 2 (Of Revelation)',
      icon: Icons.church_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'vatican_i_natural_reason',
          shortLabel: 'Natural Reason',
          title: 'Knowing God by the Natural Light of Reason',
          primaryQuote:
              '“The same holy Mother Church holds and teaches that God, the '
              'beginning and end of all things, may be certainly known by the '
              'natural light of human reason, by means of created things.”',
          primaryQuoteAttribution:
              'First Vatican Council, Dei Filius, Ch. 2 (1870)',
          summary:
              'Citing Romans 1:20, the Council defines that human reason can '
              'genuinely know God’s existence from creation.',
          whatWeLearn:
              'Catholic doctrine rejects “blind faith”: reason reaches God, and '
              'revelation builds upon reason.',
          libraryLink: ConfirmationLibraryLink(
            id: 'vatican_i_dei_filius_ch2',
            bookId: 'vatican_i_constitutions',
            sectionId: 'sec_vatican_i_dei_filius',
            itemIndex: 17,
            label: 'Read Dei Filius, Ch. 2',
            subtitle: 'Dogmatic Constitution on the Catholic Faith',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'chesterton',
      tabLabel: 'G. K. Chesterton',
      author: 'G. K. Chesterton (1874–1936)',
      workTitle: 'Orthodoxy (1908) & The Everlasting Man (1925)',
      icon: Icons.auto_stories_outlined,
      subArgumentsHeading: 'THREE ARGUMENTS FROM CHESTERTON',
      arguments: [
        GodArgumentEntry(
          id: 'chesterton_reason',
          shortLabel: '1. Reason',
          title: 'The Argument from Reason (The Suicide of Thought)',
          workTitle: 'Orthodoxy (1908), Ch. III',
          primaryQuote:
              '“There is a thought that stops thought. That is the only '
              'thought that ought to be stopped... If evolution destroys '
              'anything, it does not destroy religion but rationalism.”',
          primaryQuoteAttribution:
              'G. K. Chesterton, Orthodoxy, Ch. III (1908)',
          summary:
              'Written on his road to Catholicism (received 1922): pure '
              'materialism undercuts our trust in human thought itself.',
          whatWeLearn:
              'Trusting logic and science presupposes a rational Mind behind '
              'the universe.',
          libraryLink: ConfirmationLibraryLink(
            id: 'chesterton_orthodoxy_ch3',
            bookId: 'chesterton_orthodoxy',
            sectionId: 'ch_3',
            itemIndex: 8,
            label: 'Read Orthodoxy Ch. III',
            subtitle: 'Chapter III — The Suicide of Thought',
          ),
        ),
        GodArgumentEntry(
          id: 'chesterton_gratitude',
          shortLabel: '2. Wonder',
          title: 'The Argument from Wonder & Gratitude',
          workTitle: 'Orthodoxy (1908), Ch. IV',
          primaryQuote:
              '“I felt in my bones; first, that this world does not explain '
              'itself... Second, I came to feel as if magic must have a '
              'meaning, and meaning must have some one to mean it. There was '
              'something personal in the world, as in a work of art.”',
          primaryQuoteAttribution: 'G. K. Chesterton, Orthodoxy, Ch. IV (1908)',
          summary:
              'Existence feels less like an accidental machine than a gift '
              'calling forth gratitude toward a Maker.',
          whatWeLearn:
              'Creation bears the mark of personal intention, not blind chance.',
          libraryLink: ConfirmationLibraryLink(
            id: 'chesterton_orthodoxy_ch4',
            bookId: 'chesterton_orthodoxy',
            sectionId: 'ch_4',
            itemIndex: 32,
            label: 'Read Orthodoxy Ch. IV',
            subtitle: 'Chapter IV — The Ethics of Elfland',
          ),
        ),
        GodArgumentEntry(
          id: 'chesterton_humanity',
          shortLabel: '3. Humanity',
          title: 'The Man in the Cave (“Art Is the Signature of Man”)',
          workTitle: 'The Everlasting Man (1925), Part I, Ch. I',
          primaryQuote:
              '“It is the simple truth that man does differ from the brutes in '
              'kind and not in degree; and the proof of it is here; that it '
              'sounds like a truism to say that the most primitive man drew a '
              'picture of a monkey, and that it sounds like a joke to say that '
              'the most intelligent monkey drew a picture of a man... Art is '
              'the signature of man.”',
          primaryQuoteAttribution:
              'G. K. Chesterton, The Everlasting Man I.1 (1925)',
          summary:
              'Written after his conversion to Catholicism: prehistoric cave '
              'art reveals a sharp qualitative gap between humanity and beasts.',
          whatWeLearn:
              'Human creativity and worship reflect being made in the image of '
              'the Creator (Genesis 1:27).',
          libraryLink: ConfirmationLibraryLink(
            id: 'chesterton_everlasting_man_ch1',
            bookId: 'chesterton_everlasting_man',
            sectionId: 'sec_3',
            itemIndex: 13,
            label: 'Read Everlasting Man I.1',
            subtitle: 'Part I, Chapter I — The Man in the Cave',
          ),
        ),
      ],
    ),
  ];

  // ---------------------------------------------------------------------------
  // Step 2: Why Is Christianity True? (Historical & Patristic Case)
  // ---------------------------------------------------------------------------

  static const List<({String id, String label, BiblePassageLink link})>
  christianityBibleLinks = [
    (
      id: '1cor_15_3_8',
      label: '1 Cor 15:3–8',
      link: BiblePassageLink(
        bookName: '1 Corinthians',
        chapter: 15,
        startVerse: 3,
        endVerse: 8,
      ),
    ),
    (
      id: 'isa_53_3_7',
      label: 'Isaiah 53:3–7',
      link: BiblePassageLink(
        bookName: 'Isaiah',
        chapter: 53,
        startVerse: 3,
        endVerse: 7,
      ),
    ),
    (
      id: 'luke_3_1_2',
      label: 'Luke 3:1–2',
      link: BiblePassageLink(
        bookName: 'Luke',
        chapter: 3,
        startVerse: 1,
        endVerse: 2,
      ),
    ),
  ];

  static const List<GodThinkerGroup> christianityPillars = [
    GodThinkerGroup(
      id: 'josephus_tacitus',
      tabLabel: 'Josephus & Tacitus',
      author: 'Flavius Josephus (AD 93) & Tacitus (AD 116)',
      workTitle: 'Antiquities 18.3.3, 20.9.1 · Annals 15.44',
      icon: Icons.history_edu_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'christ_josephus_tacitus',
          shortLabel: 'Outside Historians',
          question: '“Do any non-Christian historians confirm Jesus existed?”',
          title: 'Independent 1st-Century Historians Confirm the Gospel Core',
          primaryQuote:
              '“Now there was about this time Jesus, a wise man... for he was '
              'a doer of wonderful works, a teacher of such men as receive the '
              'truth with pleasure... And when Pilate, at the suggestion of '
              'the principal men amongst us, had condemned him to the cross, '
              'those that loved him at the first did not forsake him... And '
              'the tribe of Christians, so named from him, are not extinct at '
              'this day.”',
          primaryQuoteAttribution:
              'Flavius Josephus, Antiquities of the Jews 18.3.3 (AD 93, Trans. Whiston)',
          summary:
              'In Antiquities 20.9.1 Josephus also records the stoning of '
              '“the brother of Jesus, who was called Christ, whose name was '
              'James,” and in 18.5.2 the execution of John the Baptist.',
          whatWeLearn:
              'Roman senator Tacitus (Annals 15.44, AD 116): “Christus, from '
              'whom the name had its origin, suffered the extreme penalty '
              'during the reign of Tiberius at the hands of one of our '
              'procurators, Pontius Pilatus.”',
          bibleLink: BiblePassageLink(
            bookName: 'Luke',
            chapter: 3,
            startVerse: 1,
            endVerse: 2,
          ),
          bibleLabel: 'Luke 3:1–2',
          libraryLink: ConfirmationLibraryLink(
            id: 'josephus_antiquities_18_3',
            bookId: 'josephus_antiquities',
            volumeKey: 'book18',
            sectionId: 'sec_josephus_antiquities_b18_3',
            itemIndex: 2,
            label: 'Read Josephus · Antiquities 18.3',
            subtitle:
                'Flavius Josephus · Testimonium Flavianum (Book XVIII, Ch. 3)',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'dead_sea_scrolls',
      tabLabel: 'Dead Sea Scrolls',
      author: 'Qumran Caves (1947) · St. Justin Martyr (AD 155)',
      workTitle: 'Qumran Isaiah Scrolls (1QIsa-a & 1Q8, c. 125–50 BC)',
      icon: Icons.article_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'christ_dead_sea_scrolls',
          shortLabel: 'Dead Sea Scrolls',
          question:
              '“Did Christians edit Old Testament prophecies after Jesus died?”',
          title: 'The Dead Sea Scrolls Prove Prophecy Predates Christ',
          primaryQuote:
              '“But he was wounded for our iniquities, he was bruised for our '
              'sins: the chastisement of our peace was upon him, and by his '
              'bruises we are healed.”',
          primaryQuoteAttribution:
              'Isaiah 53:5 (Douay-Rheims · preserved in Qumran Isaiah scrolls)',
          summary:
              'Discovered at Qumran in 1947, pre-Christian Cave 1 Isaiah '
              'manuscripts — the Great Isaiah Scroll (1QIsa-a, ~125 BC) and '
              '1Q8 (1QIsa-b) — preserve Isaiah 53 over a century before Christ.',
          whatWeLearn:
              'St. Justin Martyr (First Apology 31, AD 155): “In these books, '
              'then, of the prophets we found Jesus our Christ foretold as '
              'coming, born of a virgin... and crucified, and dying, and '
              'rising again, and ascending into heaven.”',
          bibleLink: BiblePassageLink(
            bookName: 'Isaiah',
            chapter: 53,
            startVerse: 3,
            endVerse: 7,
          ),
          bibleLabel: 'Isaiah 53:3–7',
          libraryLink: ConfirmationLibraryLink(
            id: 'dead_sea_scrolls_isaiah',
            bookId: 'dead_sea_scrolls',
            volumeKey: 'isaiah_1q8',
            label: 'Explore Qumran Isaiah (1Q8)',
            subtitle:
                'Israel Antiquities Authority · Qumran Cave 1 Isaiah (1Q8 / 1QIsa-b)',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'resurrection',
      tabLabel: 'The Resurrection',
      author: 'St. Paul (AD 55) & St. Athanasius (AD 318)',
      workTitle: '1 Corinthians 15:3–8 · On the Incarnation, Ch. 29',
      icon: Icons.wb_sunny_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'christ_resurrection',
          shortLabel: 'Resurrection',
          question: '“How do we know Jesus actually rose from the dead?”',
          title: 'The Empty Tomb & Fearless Eyewitnesses',
          primaryQuote:
              '“For I delivered unto you first of all, which I also received: '
              'how that Christ died for our sins, according to the scriptures: '
              'And that he was buried, and that he rose again the third day... '
              'And that he was seen by Cephas; and after that by the eleven. '
              'Then he was seen by more than five hundred brethren at once.”',
          primaryQuoteAttribution: 'St. Paul, 1 Corinthians 15:3–6 (c. AD 55)',
          summary:
              'Historians date this creed to within a few years of the '
              'Crucifixion, naming living witnesses who could be questioned.',
          whatWeLearn:
              'St. Athanasius (On the Incarnation 29, AD 318): “Now if by the '
              'sign of the Cross, and by faith in Christ, death is trampled '
              'down, it must be evident before the tribunal of truth that it '
              'is none other than Christ Himself that has displayed trophies '
              'and triumphs over death.”',
          bibleLink: BiblePassageLink(
            bookName: '1 Corinthians',
            chapter: 15,
            startVerse: 3,
            endVerse: 8,
          ),
          bibleLabel: '1 Cor 15:3–8',
          libraryLink: ConfirmationLibraryLink(
            id: 'athanasius_incarnation_ch29',
            bookId: 'athanasius_on_the_incarnation',
            sectionId: 'sec_athanasius_incarnation_29',
            itemIndex: 0,
            label: 'Read On the Incarnation 29',
            subtitle: 'St. Athanasius on Christ’s victory over death',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'who_is_jesus',
      tabLabel: 'Who Is Jesus?',
      author: 'G. K. Chesterton (1874–1936)',
      workTitle: 'The Everlasting Man (1925), Part II, Ch. II',
      icon: Icons.auto_stories_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'christ_trilemma',
          shortLabel: 'The Trilemma',
          question: '“Wasn’t Jesus just a great moral teacher?”',
          title: 'Not Merely a Good Teacher',
          primaryQuote:
              '“It were better to rend our robes with a great cry against '
              'blasphemy, like Caiaphas in the judgment, or to lay hold of the '
              'man as a maniac possessed of devils... rather than to stand '
              'stupidly debating fine shades of pantheism... when a strolling '
              'carpenter’s apprentice said calmly and almost carelessly, like '
              'one looking over his shoulder: ‘Before Abraham was, I am.’”',
          primaryQuoteAttribution:
              'G. K. Chesterton, The Everlasting Man II.2 (1925)',
          summary:
              'Jesus forgave sins in His own name, accepted worship, and spoke '
              'the divine Name (“I AM”, John 8:58).',
          whatWeLearn:
              'Chesterton (same chapter): “The merely human Christ is a '
              'made-up figure, a piece of artificial selection.”',
          bibleLink: BiblePassageLink(
            bookName: 'John',
            chapter: 8,
            startVerse: 58,
          ),
          bibleLabel: 'John 8:58',
          libraryLink: ConfirmationLibraryLink(
            id: 'chesterton_everlasting_riddles',
            bookId: 'chesterton_everlasting_man',
            sectionId: 'sec_12',
            itemIndex: 13,
            label: 'Read Everlasting Man II.2',
            subtitle: 'Part II, Chapter II — The Riddles of the Gospel',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'why_the_cross',
      tabLabel: 'Why the Cross?',
      author: 'St. Anselm of Canterbury (1033–1109)',
      workTitle: 'Cur Deus Homo (Why God Became Man), Book II, Ch. 6',
      icon: Icons.favorite_border_rounded,
      arguments: [
        GodArgumentEntry(
          id: 'christ_incarnation_cross',
          shortLabel: 'Incarnation',
          question: '“Why would God become human and suffer on a Cross?”',
          title: 'God Enters Our Suffering to Heal Us',
          primaryQuote:
              '“If it be necessary, therefore, as it appears, that the '
              'heavenly kingdom be made up of men, and this cannot be effected '
              'unless the aforesaid satisfaction be made, which none but God '
              'can make and none but man ought to make, it is necessary for '
              'the God-man to make it.”',
          primaryQuoteAttribution:
              'St. Anselm of Canterbury, Cur Deus Homo II.6 (1098)',
          summary:
              'Only one who is truly human can stand for humanity, and only '
              'one who is truly God can heal the infinite wound of sin.',
          whatWeLearn:
              'Philippians 2:7–8 (Douay-Rheims): “But emptied himself, taking '
              'the form of a servant... He humbled himself, becoming obedient '
              'unto death, even to the death of the cross.”',
          bibleLink: BiblePassageLink(
            bookName: 'Philippians',
            chapter: 2,
            startVerse: 5,
            endVerse: 11,
          ),
          bibleLabel: 'Phil 2:5–11',
          libraryLink: ConfirmationLibraryLink(
            id: 'anselm_cur_deus_homo_b2_6',
            bookId: 'anselm_cur_deus_homo',
            volumeKey: 'book2',
            sectionId: 'sec_anselm_cur_deus_b2_6',
            itemIndex: 8,
            label: 'Read Cur Deus Homo II.6',
            subtitle: 'St. Anselm · Why redemption required the God-Man',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'world_transformed',
      tabLabel: 'World Transformed',
      author: 'St. Thomas Aquinas (1225–1274)',
      workTitle: 'Summa Contra Gentiles, Book I, Ch. 6',
      icon: Icons.public_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'christ_world_converted',
          shortLabel: 'Conversion of Rome',
          question: '“Isn’t Christianity just a cultural accident?”',
          title: 'Twelve Unarmed Fishermen Overcame an Empire',
          primaryQuote:
              '“Without violence of arms, without promise of pleasures, and, '
              'most wonderful thing of all, in the midst of the violence of '
              'persecutors, a countless multitude, not only of the uneducated '
              'but of the wisest men, flocked to the Christian faith.”',
          primaryQuoteAttribution:
              'St. Thomas Aquinas, Summa Contra Gentiles I.6 (c. 1260)',
          summary:
              'Preaching a crucified Savior through three centuries of '
              'persecution, twelve disciples converted the Roman Empire.',
          whatWeLearn:
              'St. Thomas Aquinas (same chapter): “It would be more wonderful '
              'than all other miracles, if without miraculous signs the world '
              'had been induced by simple and low-born men to believe truths '
              'so arduous, to do works so difficult, to hope for reward so '
              'high.”',
          bibleLink: BiblePassageLink(
            bookName: 'Acts',
            chapter: 5,
            startVerse: 38,
            endVerse: 39,
          ),
          bibleLabel: 'Acts 5:38–39',
          libraryLink: ConfirmationLibraryLink(
            id: 'aquinas_scg_b1_ch6',
            bookId: 'summa_contra_gentiles',
            volumeKey: 'book_1',
            sectionId: 'b1_ch_6',
            itemIndex: 0,
            label: 'Read Summa Contra Gentiles I.6',
            subtitle: 'St. Thomas Aquinas · Why faith is not foolishness',
          ),
        ),
      ],
    ),
  ];

  // ---------------------------------------------------------------------------
  // Step 3: Why the Catholic Church? (Biblical, Patristic & Miraculous Case)
  // ---------------------------------------------------------------------------

  static const List<({String id, String label, BiblePassageLink link})>
  catholicismBibleLinks = [
    (
      id: 'matt_16_18_19',
      label: 'Mt 16:18–19',
      link: BiblePassageLink(
        bookName: 'Matthew',
        chapter: 16,
        startVerse: 18,
        endVerse: 19,
      ),
    ),
    (
      id: 'john_17_20_21',
      label: 'Jn 17:20–21',
      link: BiblePassageLink(
        bookName: 'John',
        chapter: 17,
        startVerse: 20,
        endVerse: 21,
      ),
    ),
    (
      id: '1tim_3_15',
      label: '1 Tim 3:15',
      link: BiblePassageLink(bookName: '1 Timothy', chapter: 3, startVerse: 15),
    ),
  ];

  static const List<GodThinkerGroup> catholicismPillars = [
    GodThinkerGroup(
      id: 'founded_on_peter',
      tabLabel: 'Founded on Peter',
      author: 'Matthew 16:18–19 · Pope St. Clement of Rome (AD 96)',
      workTitle: 'First Epistle of Clement, Ch. 42',
      icon: Icons.key_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'catholic_peter_keys',
          shortLabel: 'Rock & Keys',
          question: '“Didn’t Jesus just start a general spiritual movement?”',
          title: 'One Visible Church Built on Peter',
          primaryQuote:
              '“And I say to thee: That thou art Peter; and upon this rock I '
              'will build my church, and the gates of hell shall not prevail '
              'against it. And I will give to thee the keys of the kingdom of '
              'heaven.”',
          primaryQuoteAttribution: 'Matthew 16:18–19 (Douay-Rheims)',
          summary:
              'Writing from Rome in AD 96 while the Apostle John still lived, '
              'Pope St. Clement intervened in Corinth appealing to apostolic '
              'office.',
          whatWeLearn:
              'Pope St. Clement (1 Clement 42, AD 96): “The Apostles received '
              'the Gospel for us from the Lord Jesus Christ... So preaching '
              'everywhere in country and town, they appointed their '
              'firstfruits, when they had proved them by the Spirit, to be '
              'bishops and deacons unto them that should believe.”',
          bibleLink: BiblePassageLink(
            bookName: 'Matthew',
            chapter: 16,
            startVerse: 18,
            endVerse: 19,
          ),
          bibleLabel: 'Mt 16:18–19',
          libraryLink: ConfirmationLibraryLink(
            id: 'first_clement_ch42',
            bookId: 'first_clement_lightfoot',
            sectionId: 'sec_first_clement_42',
            itemIndex: 3,
            label: 'Read 1 Clement Ch. 42',
            subtitle: 'Pope St. Clement (AD 96) on Apostolic authority',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'apostolic_succession',
      tabLabel: 'Apostolic Succession',
      author: 'St. Irenaeus of Lyons (c. AD 180)',
      workTitle: 'Against Heresies, Book III, Ch. 3',
      icon: Icons.account_tree_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'catholic_irenaeus_succession',
          shortLabel: 'Succession',
          question: '“How do we know which church goes back to the Apostles?”',
          title: 'An Unbroken Line of Bishops Since AD 33',
          primaryQuote:
              '“By indicating that tradition derived from the apostles, of the '
              'very great, the very ancient, and universally known Church '
              'founded and organized at Rome by the two most glorious '
              'apostles, Peter and Paul... For it is a matter of necessity '
              'that every Church should agree with this Church, on account of '
              'its preeminent authority.”',
          primaryQuoteAttribution:
              'St. Irenaeus of Lyons, Against Heresies III.3.2 (c. AD 180)',
          summary:
              'St. Irenaeus — taught by St. Polycarp, disciple of the Apostle '
              'John — then lists every Bishop of Rome in order from Peter '
              'through Linus, Anacletus, and Clement down to his own day.',
          whatWeLearn:
              'St. Irenaeus (III.3.1): “We are in a position to reckon up '
              'those who were by the apostles instituted bishops in the '
              'Churches, and to demonstrate the succession of these men to '
              'our own times.”',
          bibleLink: BiblePassageLink(
            bookName: '2 Timothy',
            chapter: 2,
            startVerse: 2,
          ),
          bibleLabel: '2 Tim 2:2',
          libraryLink: ConfirmationLibraryLink(
            id: 'irenaeus_b3_ch3',
            bookId: 'irenaeus_against_heresies',
            volumeKey: 'book3',
            sectionId: 'sec_irenaeus_book3_3',
            itemIndex: 1,
            label: 'Read Against Heresies III.3',
            subtitle: 'St. Irenaeus · Unbroken succession of Rome’s bishops',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'four_marks',
      tabLabel: 'The Four Marks',
      author: 'St. Ignatius of Antioch (AD 107)',
      workTitle: 'Epistle to the Smyrnaeans, Ch. 8 · Nicene Creed',
      icon: Icons.church_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'catholic_four_marks',
          shortLabel: 'Four Marks',
          question: '“Aren’t all Christian denominations basically the same?”',
          title: 'One, Holy, Catholic & Apostolic',
          primaryQuote:
              '“Wheresoever the bishop shall appear, there let the people be; '
              'even as where Jesus may be, there is the universal [Greek: '
              'katholikē] Church. It is not lawful apart from the bishop '
              'either to baptize or to hold a love-feast.”',
          primaryQuoteAttribution:
              'St. Ignatius of Antioch, To the Smyrnaeans 8 (AD 107)',
          summary:
              'Written on his way to martyrdom in Rome by a direct disciple of '
              'the Apostle John — the earliest surviving use of the name '
              '“Catholic Church.”',
          whatWeLearn:
              'John 17:21: “That they all may be one, as thou, Father, in me, '
              'and I in thee... that the world may believe that thou hast '
              'sent me.”',
          bibleLink: BiblePassageLink(
            bookName: 'John',
            chapter: 17,
            startVerse: 20,
            endVerse: 21,
          ),
          bibleLabel: 'Jn 17:20–21',
          libraryLink: ConfirmationLibraryLink(
            id: 'ignatius_smyrnaeans_ch8',
            bookId: 'ignatius_epistles',
            volumeKey: 'smyrnaeans',
            sectionId: 'sec_ignatius_smyrnaeans_8',
            itemIndex: 1,
            label: 'Read Ignatius · Smyrnaeans 8',
            subtitle: 'St. Ignatius of Antioch (AD 107) on the Catholic Church',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'real_presence',
      tabLabel: 'Real Presence',
      author: 'St. Justin Martyr (AD 155)',
      workTitle: 'First Apology, Ch. 66 · John 6:51–58',
      icon: Icons.local_fire_department_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'catholic_real_presence',
          shortLabel: 'Eucharist',
          question: '“Isn’t Communion just a symbol?”',
          title: 'The Mass & Real Presence from the Very First Century',
          primaryQuote:
              '“For not as common bread and common drink do we receive these; '
              'but... so likewise have we been taught that the food which is '
              'blessed by the prayer of His word, and from which our blood and '
              'flesh by transmutation are nourished, is the flesh and blood of '
              'that Jesus who was made flesh.”',
          primaryQuoteAttribution:
              'St. Justin Martyr, First Apology 66 (AD 155)',
          summary:
              'Written to Emperor Antoninus Pius describing Sunday Mass in '
              'Rome — echoing John 6:56 verbatim.',
          whatWeLearn:
              'John 6:56 (Douay-Rheims): “For my flesh is meat indeed: and my '
              'blood is drink indeed.”',
          bibleLink: BiblePassageLink(
            bookName: 'John',
            chapter: 6,
            startVerse: 51,
            endVerse: 58,
          ),
          bibleLabel: 'Jn 6:51–58',
          libraryLink: ConfirmationLibraryLink(
            id: 'justin_apology_ch66_eucharist',
            bookId: 'justin_martyr_apologies',
            volumeKey: 'first_apology',
            sectionId: 'sec_justin_first_apology_66',
            itemIndex: 0,
            label: 'Read First Apology Ch. 66',
            subtitle: 'St. Justin Martyr (AD 155) on the Eucharist',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'scripture_tradition',
      tabLabel: 'Scripture & Tradition',
      author: 'St. Vincent of Lérins (AD 434)',
      workTitle: 'The Commonitory, Ch. 2 · 2 Thessalonians 2:14 [15]',
      icon: Icons.menu_book_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'catholic_scripture_tradition',
          shortLabel: 'Tradition',
          question: '“Why isn’t the Bible alone (Sola Scriptura) enough?”',
          title: 'Scripture, Living Tradition & Teaching Authority',
          primaryQuote:
              '“Moreover, in the Catholic Church itself, all possible care '
              'must be taken, that we hold that faith which has been believed '
              'everywhere, always, by all. For that is truly and in the '
              'strictest sense Catholic, which, as the name itself and the '
              'reason of the thing declare, comprehends all universally.”',
          primaryQuoteAttribution:
              'St. Vincent of Lérins, The Commonitory, Ch. 2 (AD 434)',
          summary:
              'In the previous paragraph St. Vincent notes that Arians, '
              'Donatists, and Novatians all cited Scripture in conflicting '
              'senses — showing why Scripture needs the Church’s Tradition.',
          whatWeLearn:
              '2 Thessalonians 2:14 (Douay-Rheims; 2:15 modern): “Therefore, '
              'brethren, stand fast; and hold the traditions which you have '
              'learned, whether by word, or by our epistle.”',
          bibleLink: BiblePassageLink(
            bookName: '2 Thessalonians',
            chapter: 2,
            startVerse: 14,
          ),
          bibleLabel: '2 Thess 2:14',
          libraryLink: ConfirmationLibraryLink(
            id: 'vincent_commonitory_ch2',
            bookId: 'vincent_commonitory',
            sectionId: 'sec_vincent_commonitory_2',
            itemIndex: 2,
            label: 'Read Commonitory Ch. 2',
            subtitle: 'St. Vincent of Lérins · The Vincentian Canon',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'biblical_canon',
      tabLabel: 'The Bible’s Canon',
      author: 'St. Augustine (AD 397) · Councils of Rome, Hippo & Carthage',
      workTitle: 'Against the Epistle of Manichaeus 5 · Dei Verbum §8',
      icon: Icons.library_books_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'catholic_bible_canon',
          shortLabel: '73 Books',
          question: '“Where did the Bible come from in the first place?”',
          title: 'The Catholic Church Discerned the Biblical Canon',
          primaryQuote:
              '“For my part, I should not believe the gospel except as moved '
              'by the authority of the Catholic Church.”',
          primaryQuoteAttribution:
              'St. Augustine of Hippo, Against the Epistle of Manichaeus, Ch. 5 (AD 397)',
          summary:
              'The 73-book biblical canon was formally discerned by Catholic '
              'councils at Rome (382), Hippo (393), and Carthage (397) — over '
              '300 years after Christ.',
          whatWeLearn:
              '1 Timothy 3:15 (Douay-Rheims): “The church of the living God, '
              'the pillar and ground of the truth.”',
          bibleLink: BiblePassageLink(
            bookName: '2 Peter',
            chapter: 1,
            startVerse: 20,
            endVerse: 21,
          ),
          bibleLabel: '2 Pet 1:20–21',
          libraryLink: ConfirmationLibraryLink(
            id: 'vatican_ii_dei_verbum',
            bookId: 'vatican_ii_documents',
            volumeKey: 'dei_verbum',
            webParagraph: '8',
            label: 'Read Dei Verbum §7–10',
            subtitle: 'Vatican II · Sacred Tradition & Sacred Scripture',
          ),
        ),
      ],
    ),
    GodThinkerGroup(
      id: 'miracles_and_signs',
      tabLabel: 'Miracles & Signs',
      author: 'Primary Eyewitness, Medical & Forensic Records',
      workTitle: 'Fatima · Lourdes · Lanciano · St. Padre Pio',
      icon: Icons.auto_awesome_outlined,
      subArgumentsHeading: 'FOUR DOCUMENTED MIRACLES',
      arguments: [
        GodArgumentEntry(
          id: 'miracle_fatima',
          shortLabel: '1. Fatima',
          workTitle: 'Fatima, Portugal · October 13, 1917',
          question: '“Does God still work public miracles in the Church?”',
          title: 'Our Lady of Fatima & the Miracle of the Sun',
          primaryQuote:
              '“Before the astonished eyes of the crowd... the sun trembled, '
              'made sudden incredible movements outside all cosmic laws — the '
              'sun ‘danced’ according to the typical expression of the people.”',
          primaryQuoteAttribution:
              'Avelino de Almeida, editor of secular Lisbon daily O Século (Oct 15, 1917)',
          summary:
              'Predicted months earlier by three shepherd children for noon on '
              'October 13, 1917; witnessed by ~70,000 people including secular '
              'reporters after torrential rain stopped abruptly.',
          whatWeLearn:
              'CCC §67: Private revelations “do not belong to the deposit of '
              'faith. It is not their role to improve or complete Christ’s '
              'definitive Revelation, but to help live more fully by it.”',
          bibleLink: BiblePassageLink(
            bookName: 'Revelation',
            chapter: 12,
            startVerse: 1,
          ),
          bibleLabel: 'Rev 12:1',
          libraryLink: ConfirmationLibraryLink(
            id: 'ccc_67_private_revelation',
            bookId: 'ccc_usccb',
            webUrl: 'https://www.vatican.va/archive/ENG0015/__PH.HTM',
            webParagraph: '67',
            label: 'Read Catechism §67',
            subtitle: 'CCC §67 · How the Church discerns private revelations',
          ),
        ),
        GodArgumentEntry(
          id: 'miracle_lourdes',
          shortLabel: '2. Lourdes',
          workTitle: 'Lourdes, France · 1858–Present',
          question:
              '“Have Catholic healing miracles survived medical scrutiny?”',
          title: 'Lourdes & 70+ Scientifically Certified Cures',
          primaryQuote:
              '“She lifted up her eyes to heaven, joining her hands as though '
              'in prayer, and said to me: ‘Que soy era Immaculada Councepciou’ '
              '— ‘I am the Immaculate Conception.’”',
          primaryQuoteAttribution:
              'St. Bernadette Soubirous, testimony of March 25, 1858',
          summary:
              'Since the 1858 apparitions, the Lourdes Medical Bureau (est. '
              '1883) and International Medical Committee (CMIL) have reviewed '
              '7,000+ dossiers and certified over 70 sudden, permanent, '
              'medically unexplained cures.',
          whatWeLearn:
              'Every recognized Lourdes cure requires multi-year independent '
              'examination by secular and believing physicians ruling out all '
              'known natural causes (CCC §67).',
          bibleLink: BiblePassageLink(
            bookName: 'Luke',
            chapter: 1,
            startVerse: 28,
          ),
          bibleLabel: 'Luke 1:28',
          saintId: 'bernadette-soubirous',
          saintActionLabel: 'Meet St. Bernadette',
          libraryLink: ConfirmationLibraryLink(
            id: 'ccc_67_lourdes',
            bookId: 'ccc_usccb',
            webUrl: 'https://www.vatican.va/archive/ENG0015/__PH.HTM',
            webParagraph: '67',
            label: 'Read Catechism §67',
            subtitle: 'CCC §67 · Church discernment of approved apparitions',
          ),
        ),
        GodArgumentEntry(
          id: 'miracle_lanciano',
          shortLabel: '3. Lanciano',
          workTitle: 'Lanciano, Italy · c. 750 AD (Tested 1970–71)',
          question: '“Is there physical evidence for the Real Presence?”',
          title: 'The Eucharistic Miracle of Lanciano',
          primaryQuote:
              '“The Flesh is real Flesh. The Blood is real Blood. The Flesh '
              'and the Blood belong to the human species. The Flesh consists '
              'of the muscular tissue of the heart... Both the Flesh and the '
              'Blood have the same blood-type: AB.”',
          primaryQuoteAttribution:
              'Prof. Odoardo Linoli, University of Siena Histological Report (March 4, 1971)',
          summary:
              'Blinded 1970–71 laboratory analysis of the 8th-century Host and '
              'blood found human myocardium and fresh AB blood proteins with '
              'no preservatives.',
          whatWeLearn:
              'St. Cyril of Jerusalem (quoted in Summa Theologiae III, q. 75, '
              'a. 1): “Doubt not whether this be true; but take rather the '
              'Saviour’s words with faith; for since He is the Truth, He lieth '
              'not.”',
          bibleLink: BiblePassageLink(
            bookName: 'John',
            chapter: 6,
            startVerse: 51,
            endVerse: 58,
          ),
          bibleLabel: 'Jn 6:51–58',
          libraryLink: ConfirmationLibraryLink(
            id: 'summa_iii_q75_eucharist',
            bookId: 'summa_theologiae',
            volumeKey: 'tertia_pars',
            sectionId: 'q_75',
            itemIndex: 16,
            label: 'Read Summa III, q. 75',
            subtitle:
                'St. Thomas Aquinas on the Real Presence in the Eucharist',
          ),
        ),
        GodArgumentEntry(
          id: 'miracle_padre_pio',
          shortLabel: '4. Padre Pio',
          workTitle: 'San Giovanni Rotondo · 1887–1968',
          question: '“What about documented miracles in living memory?”',
          title: 'St. Padre Pio: Stigmata, Confession & Healing',
          primaryQuote:
              '“My hands, feet, and side were pierced and were dripping with '
              'blood. Imagine the agony I experienced and continue to '
              'experience almost every day.”',
          primaryQuoteAttribution:
              'St. Padre Pio, letter to Fr. Benedetto (October 22, 1918)',
          summary:
              'Bore the bleeding stigmata for 50 years (1918–1968) under '
              'repeated medical inspection — never infected, vanishing without '
              'scars at his death — alongside documented healings such as '
              'Gemma di Giorgi.',
          whatWeLearn:
              'Galatians 6:17 (Douay-Rheims): “From henceforth let no man be '
              'troublesome to me; for I bear the marks of the Lord Jesus in my '
              'body.”',
          bibleLink: BiblePassageLink(
            bookName: 'Galatians',
            chapter: 6,
            startVerse: 17,
          ),
          bibleLabel: 'Gal 6:17',
          saintId: 'padre-pio',
          saintActionLabel: 'Meet St. Padre Pio',
          libraryLink: ConfirmationLibraryLink(
            id: 'ccc_828_holiness_saints',
            bookId: 'ccc_usccb',
            webUrl: 'https://www.vatican.va/archive/ENG0015/__P29.HTM',
            webParagraph: '828',
            label: 'Read Catechism §828',
            subtitle: 'CCC §823–829 · The Church’s holiness & canonized saints',
          ),
        ),
      ],
    ),
  ];

  /// Returns the ordered list of apologetic voices/pillars for [stage].
  static List<GodThinkerGroup> apologeticGroupsForStage(
    ConfirmationApologeticStage stage,
  ) {
    switch (stage) {
      case ConfirmationApologeticStage.godExists:
        return godExistenceThinkers;
      case ConfirmationApologeticStage.whyChristianity:
        return christianityPillars;
      case ConfirmationApologeticStage.whyCatholicism:
        return catholicismPillars;
    }
  }

  /// Returns the stage-specific curated Scripture links for [stage].
  static List<({String id, String label, BiblePassageLink link})>
  apologeticBibleLinksForStage(ConfirmationApologeticStage stage) {
    switch (stage) {
      case ConfirmationApologeticStage.godExists:
        return godExistenceBibleLinks;
      case ConfirmationApologeticStage.whyChristianity:
        return christianityBibleLinks;
      case ConfirmationApologeticStage.whyCatholicism:
        return catholicismBibleLinks;
    }
  }

  static const String _isaiah11Text =
      'And there shall come forth a rod out of the root of Jesse, and a '
      'flower shall rise up out of his root. And the spirit of the Lord '
      'shall rest upon him: the spirit of wisdom, and of understanding, '
      'the spirit of counsel, and of fortitude, the spirit of knowledge, '
      'and of godliness. And he shall be filled with the spirit of the '
      'fear of the Lord.';

  static const String _acts8Text =
      'Now when the apostles, who were in Jerusalem, had heard that '
      'Samaria had received the word of God, they sent unto them Peter '
      'and John. Who, when they were come, prayed for them, that they '
      'might receive the Holy Ghost. For he was not as yet come upon any '
      'of them; but they were only baptized in the name of the Lord Jesus. '
      'Then they laid their hands upon them, and they received the Holy '
      'Ghost.';

  static const String _twoCor1Text =
      'Now he that confirmeth us with you in Christ, and that hath '
      'anointed us, is God: Who also hath sealed us, and given the pledge '
      'of the Spirit in our hearts.';

  static const String _acts1Text =
      'But you shall receive the power of the Holy Ghost coming upon you, '
      'and you shall be witnesses unto me in Jerusalem, and in all Judea, '
      'and Samaria, and even to the uttermost part of the earth.';

  static const String _acts2Text =
      'And when the days of the Pentecost were accomplished, they were all '
      'together in one place: And suddenly there came a sound from heaven, '
      'as of a mighty wind coming, and it filled the whole house where '
      'they were sitting. And there appeared to them parted tongues as it '
      'were of fire, and it sat upon every one of them: And they were all '
      'filled with the Holy Ghost, and they began to speak with divers '
      'tongues, according as the Holy Ghost gave them to speak.';

  static const String _eph1Text =
      'In whom you also, after you had heard the word of truth, (the '
      'gospel of your salvation;) in whom also believing, you were signed '
      'with the holy Spirit of promise, Who is the pledge of our '
      'inheritance, unto the redemption of acquisition, unto the praise '
      'of his glory.';

  static const String _twoTim1Text =
      'For which cause I admonish thee, that thou stir up the grace of '
      'God which is in thee, by the imposition of my hands. For God hath '
      'not given us the spirit of fear: but of power, and of love, and of '
      'sobriety.';

  static const String _john14Text =
      'But the Paraclete, the Holy Ghost, whom the Father will send in my '
      'name, he will teach you all things, and bring all things to your '
      'mind, whatsoever I shall have said to you.';

  static const String _acts19Text =
      'Having heard these things, they were baptized in the name of the '
      'Lord Jesus. And when Paul had imposed his hands on them, the Holy '
      'Ghost came upon them, and they spoke with tongues and prophesied.';

  static const String _romans8Text =
      'For whosoever are led by the Spirit of God, they are the sons of '
      'God. For you have not received the spirit of bondage again in fear; '
      'but you have received the spirit of adoption of sons, whereby we '
      'cry: Abba (Father). For the Spirit himself giveth testimony to our '
      'spirit, that we are the sons of God.';

  static const String _gal5Text =
      'But the fruit of the Spirit is, charity, joy, peace, patience, '
      'benignity, goodness, longanimity, mildness, faith, modesty, '
      'continency, chastity. Against such there is no law.';

  static const String _heb12Text =
      'And therefore we also having so great a cloud of witnesses over '
      'our head, laying aside every weight and sin which surrounds us, '
      'let us run by patience to the fight proposed to us.';

  /// Curated public-domain Sacred Scripture passages (Douay-Rheims) illuminating
  /// Confirmation, the Seven Gifts, the laying on of hands, and the Cloud of
  /// Witnesses. Each passage carries a [BiblePassageLink] to jump directly to
  /// the Bible tab in context and includes every cited verse verbatim.
  static final List<ThematicPassage> scripturePassages = List.unmodifiable([
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Isaiah 11:1–3',
      sectionId: 'confirmation_scripture_isaiah_11',
      sectionTitle: 'The Seven Gifts of the Spirit',
      itemIndex: 0,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['theology.holy_spirit_grace'],
      keyExcerpt: _isaiah11Text,
      oneSentenceSummary:
          'Isaiah foretells the sevenfold outpouring of the Holy Spirit resting '
          'upon the Messiah — the very gifts bestowed upon the faithful in '
          'Confirmation.',
      fullText: _isaiah11Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Isaiah',
        chapter: 11,
        startVerse: 1,
        endVerse: 3,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Acts 8:14–17',
      sectionId: 'confirmation_scripture_acts_8',
      sectionTitle: 'The Laying On of Hands',
      itemIndex: 1,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['ecclesiology.apostolic_succession'],
      keyExcerpt: _acts8Text,
      oneSentenceSummary:
          'Even after Baptism in Samaria, the Apostles Peter and John laid '
          'hands on the new believers to impart the fullness of the Holy '
          'Spirit — the apostolic origin of Confirmation.',
      fullText: _acts8Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Acts',
        chapter: 8,
        startVerse: 14,
        endVerse: 17,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: '2 Corinthians 1:21–22',
      sectionId: 'confirmation_scripture_2cor_1',
      sectionTitle: 'Anointed and Sealed by God',
      itemIndex: 2,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['theology.holy_spirit_grace'],
      keyExcerpt: _twoCor1Text,
      oneSentenceSummary:
          'St. Paul unites the very vocabulary of Confirmation — confirming, '
          'anointing, and sealing — as the work of God in the Christian soul.',
      fullText: _twoCor1Text,
      bibleLink: const BiblePassageLink(
        bookName: '2 Corinthians',
        chapter: 1,
        startVerse: 21,
        endVerse: 22,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Acts 1:8',
      sectionId: 'confirmation_scripture_acts_1',
      sectionTitle: 'Power to Be Witnesses',
      itemIndex: 3,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['theology.holy_spirit_grace'],
      keyExcerpt: _acts1Text,
      oneSentenceSummary:
          'Confirmation equips the baptized with Pentecostal strength to bear '
          'courageous witness to Christ in every corner of daily life.',
      fullText: _acts1Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Acts',
        chapter: 1,
        startVerse: 8,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Acts 2:1–4',
      sectionId: 'confirmation_scripture_acts_2',
      sectionTitle: 'The Outpouring at Pentecost',
      itemIndex: 4,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['theology.holy_spirit_grace'],
      keyExcerpt: _acts2Text,
      oneSentenceSummary:
          'Confirmation perpetuates the grace of Pentecost in the Church, '
          'sending forth each disciple with the fire of the Spirit.',
      fullText: _acts2Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Acts',
        chapter: 2,
        startVerse: 1,
        endVerse: 4,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Ephesians 1:13–14',
      sectionId: 'confirmation_scripture_eph_1',
      sectionTitle: 'Signed with the Spirit of Promise',
      itemIndex: 5,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['theology.holy_spirit_grace'],
      keyExcerpt: _eph1Text,
      oneSentenceSummary:
          'Being signed with the Holy Spirit is God’s own pledge and down '
          'payment of eternal life with Him.',
      fullText: _eph1Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Ephesians',
        chapter: 1,
        startVerse: 13,
        endVerse: 14,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: '2 Timothy 1:6–7',
      sectionId: 'confirmation_scripture_2tim_1',
      sectionTitle: 'Stir Up the Grace of God',
      itemIndex: 6,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['combat.spiritual_warfare'],
      keyExcerpt: _twoTim1Text,
      oneSentenceSummary:
          'St. Paul reminds St. Timothy to fan into flame the grace received '
          'through the laying on of hands — a spirit of courage, love, and '
          'self-mastery.',
      fullText: _twoTim1Text,
      bibleLink: const BiblePassageLink(
        bookName: '2 Timothy',
        chapter: 1,
        startVerse: 6,
        endVerse: 7,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'John 14:26',
      sectionId: 'confirmation_scripture_john_14',
      sectionTitle: 'The Paraclete Will Teach You',
      itemIndex: 7,
      primaryTheme: 'theology.holy_spirit_grace',
      secondaryThemes: const ['sacraments.confirmation'],
      keyExcerpt: _john14Text,
      oneSentenceSummary:
          'Jesus promises the Paraclete — Advocate and Teacher — to make His '
          'words living and interior in the heart of every disciple.',
      fullText: _john14Text,
      bibleLink: const BiblePassageLink(
        bookName: 'John',
        chapter: 14,
        startVerse: 26,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Acts 19:5–6',
      sectionId: 'confirmation_scripture_acts_19',
      sectionTitle: 'Baptism and the Seal of the Spirit',
      itemIndex: 8,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['sacraments.baptism'],
      keyExcerpt: _acts19Text,
      oneSentenceSummary:
          'At Ephesus, St. Paul distinguishes Baptism in Christ from the '
          'apostolic imposition of hands that seals believers with the Spirit.',
      fullText: _acts19Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Acts',
        chapter: 19,
        startVerse: 5,
        endVerse: 6,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Romans 8:14–16',
      sectionId: 'confirmation_scripture_romans_8',
      sectionTitle: 'Led by the Spirit of Adoption',
      itemIndex: 9,
      primaryTheme: 'theology.holy_spirit_grace',
      secondaryThemes: const ['sacraments.confirmation'],
      keyExcerpt: _romans8Text,
      oneSentenceSummary:
          'The Spirit confirms our identity as beloved sons and daughters of '
          'the Father, freeing us from fear.',
      fullText: _romans8Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Romans',
        chapter: 8,
        startVerse: 14,
        endVerse: 16,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Galatians 5:22–23',
      sectionId: 'confirmation_scripture_gal_5',
      sectionTitle: 'The Fruits of the Spirit',
      itemIndex: 10,
      primaryTheme: 'theology.holy_spirit_grace',
      secondaryThemes: const ['virtues.faith_hope_charity'],
      keyExcerpt: _gal5Text,
      oneSentenceSummary:
          'When we cooperate with the Gifts of the Holy Spirit, our lives '
          'ripen with these twelve unmistakable spiritual fruits.',
      fullText: _gal5Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Galatians',
        chapter: 5,
        startVerse: 22,
        endVerse: 23,
      ),
    ),
    ThematicPassage(
      bookId: 'bible',
      bookTitle: 'Sacred Scripture',
      author: 'Hebrews 12:1',
      sectionId: 'confirmation_scripture_heb_12',
      sectionTitle: 'A Great Cloud of Witnesses',
      itemIndex: 11,
      primaryTheme: 'devotion.angels_communion_of_saints',
      secondaryThemes: const ['sacraments.confirmation'],
      keyExcerpt: _heb12Text,
      oneSentenceSummary:
          'In choosing a Confirmation patron, you join the Communion of Saints '
          '— a living cloud of witnesses cheering you on toward heaven.',
      fullText: _heb12Text,
      bibleLink: const BiblePassageLink(
        bookName: 'Hebrews',
        chapter: 12,
        startVerse: 1,
      ),
    ),
  ]);

  /// Interleaves curated [scripture] passages with [patristic] quotes via
  /// [ThematicHelper.interleavePassages].
  static List<ThematicPassage> interleavePassages({
    required List<ThematicPassage> scripture,
    required List<ThematicPassage> patristic,
    int patristicPerScripture = 2,
  }) => ThematicHelper.interleavePassages(
    curated: scripture,
    streamItems: patristic,
    streamPerCurated: patristicPerScripture,
  );
}
