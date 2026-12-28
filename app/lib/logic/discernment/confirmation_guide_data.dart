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

/// A single plain-English argument for the existence of God paired with what it
/// reveals about God's nature and a direct link into Twelve Stars' Library.
class GodArgumentEntry {
  final String id;
  final String shortLabel;
  final String title;
  final String? workTitle;
  final String summary;
  final String whatWeLearn;
  final ConfirmationLibraryLink libraryLink;

  const GodArgumentEntry({
    required this.id,
    required this.shortLabel,
    required this.title,
    this.workTitle,
    required this.summary,
    required this.whatWeLearn,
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
          summary:
              'Things around us are constantly changing from potential to '
              'actual — a cold mug only warms up because something already hot '
              'heats it. A chain of purely borrowed movers cannot start '
              'itself; there must be an Unchanged Source of all change.',
          whatWeLearn:
              'God is not one more domino inside the universe — He is Pure '
              'Actuality, actively sustaining every moment of existence right '
              'now.',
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
          summary:
              'Every dependent cause relies on something else to operate right '
              'now — like a lamp depending on wiring, depending on a power '
              'plant. Remove a First Uncaused Cause and nothing downstream '
              'could act or exist at all.',
          whatWeLearn:
              'God is the independent foundation behind every law of physics, '
              'every star, and every breath we take.',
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
          summary:
              'Everything we see — trees, planets, you and me — comes into '
              'being and can pass away; none of us had to exist. If every '
              'single thing in reality were optional (“contingent”), nothing '
              'would explain why anything exists instead of pure nothingness.',
          whatWeLearn:
              'God is the one Necessary Being whose very essence is to exist '
              '(“I AM WHO AM”, Exodus 3:14).',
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
          summary:
              'We instinctively recognize that some actions are genuinely '
              'more just, truthful, or noble than others. Measuring “more” and '
              '“less” points toward a real, ultimate standard of Goodness and '
              'Truth itself.',
          whatWeLearn:
              'God is not merely “a good person” — He is Goodness, Truth, and '
              'Beauty itself, the source of every virtue we admire.',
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
          summary:
              'Even non-conscious things — electrons, DNA, gravity — act with '
              'remarkable regularity toward ordered ends. Just as an arrow '
              'only hits a target because an archer directs it, cosmic order '
              'points to a guiding Intelligence.',
          whatWeLearn:
              'The universe is not random noise; it reflects a Supreme Mind '
              'who knows, orders, and wills your existence.',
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
          summary:
              'Anselm defines God as “that than which nothing greater can be '
              'conceived.” Even a skeptic grasps that idea — yet a being who '
              'exists only in your imagination is smaller than one who truly '
              'exists in reality.',
          whatWeLearn:
              'God is not a giant superhero floating inside the universe. If '
              'someone imagines an old man in the clouds, that is not the '
              'infinite Being Catholics worship.',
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
          summary:
              'After years searching for truth through pleasure, ambition, and '
              'rival philosophies, Augustine realized no finite good ever '
              'satisfies the human soul. Even our desire to seek and praise '
              'God is stirred up by God Himself.',
          whatWeLearn:
              'Your hunger for infinite love, justice, and meaning is not a '
              'flaw — it is a compass pointing home: “You have made us for '
              'Yourself, and our heart is restless until it rests in You.”',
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
          summary:
              'Every created thing bears weight, number, and measure — leaving '
              'the Creator’s “vestiges” (footprints) across the universe. '
              'Vastness reveals His power, beauty and variety reveal His '
              'wisdom, and abundance reveals His goodness.',
          whatWeLearn:
              'Nature is not dead matter — it is a bright mirror through which '
              'the Creator invites your mind and heart to climb toward Him.',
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
          summary:
              'Non-being can only be understood as the absence of being — just '
              'as darkness only makes sense as the absence of light. Pure, '
              'eternal Being is the first light of the mind; we miss Him only '
              'as a bat’s eyes are dazzled by the noon sun.',
          whatWeLearn:
              'God is not hard to find because He is distant or obscure — He '
              'is Pure Being itself, closer to your mind than anything else.',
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
          summary:
              'Anyone who sees a finely crafted lute or hears its melody '
              'immediately knows there is a lutemaker and a musician, even '
              'without seeing them. In the same way, our eyes and natural '
              'reason look at the stability and harmony of the cosmos and '
              'recognize its unseen Author.',
          whatWeLearn:
              'Reason reliably points to the Creator who makes and preserves '
              'everything — yet God is infinitely greater than any sketch we '
              'imagine, which is why we also need the Holy Spirit (1 Cor 2:10).',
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
          summary:
              'Everything in the cosmos is changeable and therefore created — '
              'pointing to an Uncreated, Unchanging Creator. Even opposing '
              'elements like fire, water, earth, and air hold together in one '
              'habitable world instead of tearing apart by chance.',
          whatWeLearn:
              'Creation is not an accident of blind chaos — it is actively '
              'held together by one wise, eternal Creator who also implanted '
              'an innate awareness of Himself in every human soul.',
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
      workTitle: 'Dei Filius, Ch. 2 & Canon II.1 (On Revelation)',
      icon: Icons.church_outlined,
      arguments: [
        GodArgumentEntry(
          id: 'vatican_i_natural_reason',
          shortLabel: 'Natural Reason',
          title: 'Knowing God by the Natural Light of Reason',
          summary:
              'The Catholic Church solemnly teaches that the one true God, our '
              'Creator and Lord, can be known with certainty through created '
              'things by the natural light of human reason — while divine '
              'revelation helps everyone grasp these truths easily, with firm '
              'assurance, and without error.',
          whatWeLearn:
              'Catholicism never asks for “blind faith.” Reason can genuinely '
              'reach God on its own, and grace builds on top of reason rather '
              'than replacing it.',
          libraryLink: ConfirmationLibraryLink(
            id: 'vatican_i_dei_filius_canon1',
            bookId: 'vatican_i_constitutions',
            sectionId: 'sec_vatican_i_dei_filius',
            itemIndex: 68,
            label: 'Read Dei Filius (Vatican I)',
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
          summary:
              'Written on his journey into the Catholic Church (received 1922): '
              'if human thoughts were purely blind collisions of atoms shaped '
              'only for survival, materialism would undermine the validity of '
              'thinking itself — leaving no reason to trust our own reasoning, '
              'even when arguing against God.',
          whatWeLearn:
              'Faith is not turning off your brain; believing in a rational '
              'Creator is what makes logic, science, and honest inquiry '
              'trustworthy.',
          libraryLink: ConfirmationLibraryLink(
            id: 'chesterton_orthodoxy_ch3',
            bookId: 'chesterton_orthodoxy',
            sectionId: 'ch_3',
            label: 'Read Orthodoxy Ch. III',
            subtitle: 'Chapter III — The Suicide of Thought',
          ),
        ),
        GodArgumentEntry(
          id: 'chesterton_gratitude',
          shortLabel: '2. Wonder',
          title: 'The Argument from Wonder & Gratitude',
          workTitle: 'Orthodoxy (1908), Ch. IV',
          summary:
              'Why is the sky blue, why does the sun rise every morning, and '
              'why do we feel a deep urge to thank someone when life is '
              'beautiful? Chesterton argued that existence looks less like a '
              'dead machine and more like a gift from a joyful Maker.',
          whatWeLearn:
              'God does not sustain the universe out of boredom or bare duty — '
              'creation is an intentional gift, and gratitude is the truest '
              'response to reality.',
          libraryLink: ConfirmationLibraryLink(
            id: 'chesterton_orthodoxy_ch4',
            bookId: 'chesterton_orthodoxy',
            sectionId: 'ch_4',
            label: 'Read Orthodoxy Ch. IV',
            subtitle: 'Chapter IV — The Ethics of Elfland',
          ),
        ),
        GodArgumentEntry(
          id: 'chesterton_humanity',
          shortLabel: '3. Humanity',
          title: 'The Man in the Cave (“Art Is the Signature of Man”)',
          workTitle: 'The Everlasting Man (1925), Part I, Ch. I',
          summary:
              'Written after his conversion to Catholicism: prehistoric people '
              'painted reindeer on cave walls simply for the joy of beauty, '
              'yet no animal has ever drawn a picture of a man. Humanity is '
              'different in kind, not merely degree — a creator as well as a '
              'creature.',
          whatWeLearn:
              'You are not an accidental smart animal; your capacity for art, '
              'meaning, humor, and worship reflects being made in the image of '
              'the Creator.',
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
