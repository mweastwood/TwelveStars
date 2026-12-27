import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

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

/// Concise catechetical overview of the Sacrament of Confirmation & Patron
/// Saint discernment, grounded in Sacred Scripture and the Catechism
/// (CCC 1285–1316).
class ConfirmationGuideData {
  const ConfirmationGuideData._();

  static const String heroTitle = 'Sealed with the Gift of the Holy Spirit';
  static const String heroSubtitle =
      'Prepare your heart for the outpouring of the Spirit, meditate on '
      'Scripture and the Church Fathers, and discern a Confirmation patron '
      'saint to walk beside you.';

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

  static const List<({String title, String body})> riteAndMeaningPoints = [
    (
      title: 'Anointing with Sacred Chrism',
      body:
          'Consecrated by the bishop at the Chrism Mass, olive oil mixed with '
          'fragrant balsam signifies healing, strength, and the sweet aroma of '
          'Christ conferred upon the confirmed soul.',
    ),
    (
      title: 'The Indelible Spiritual Seal',
      body:
          'Like Baptism, Confirmation imprints an eternal character on the soul '
          '— the mark of belonging totally to Christ and being commissioned for '
          'His mission in the world (2 Cor 1:21–22).',
    ),
    (
      title: 'The Words of the Rite',
      body:
          'Tracing the Sign of the Cross on your forehead with Chrism, the '
          'minister speaks your chosen name and says: "Be sealed with the Gift '
          'of the Holy Spirit." You reply: "Amen."',
    ),
  ];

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

  /// Curated public-domain Sacred Scripture passages (Douay-Rheims) illuminating
  /// Confirmation, the Seven Gifts, the laying on of hands, and the Cloud of
  /// Witnesses. Each passage carries a [BiblePassageLink] to jump directly to
  /// the Bible tab in context.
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
      keyExcerpt:
          'And the spirit of the Lord shall rest upon him: the spirit of '
          'wisdom, and of understanding, the spirit of counsel, and of '
          'fortitude, the spirit of knowledge, and of godliness. And he shall '
          'be filled with the spirit of the fear of the Lord.',
      oneSentenceSummary:
          'Isaiah foretells the sevenfold outpouring of the Holy Spirit resting '
          'upon the Messiah — the very gifts bestowed upon the faithful in '
          'Confirmation.',
      fullText:
          'And there shall come forth a rod out of the root of Jesse, and a '
          'flower shall rise up out of his root. And the spirit of the Lord '
          'shall rest upon him: the spirit of wisdom, and of understanding, '
          'the spirit of counsel, and of fortitude, the spirit of knowledge, '
          'and of godliness. And he shall be filled with the spirit of the '
          'fear of the Lord.',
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
      keyExcerpt:
          'Now when the apostles, who were in Jerusalem, had heard that '
          'Samaria had received the word of God, they sent unto them Peter '
          'and John. Who, when they were come, prayed for them, that they '
          'might receive the Holy Ghost... Then they laid their hands upon '
          'them, and they received the Holy Ghost.',
      oneSentenceSummary:
          'Even after Baptism in Samaria, the Apostles Peter and John laid '
          'hands on the new believers to impart the fullness of the Holy '
          'Spirit — the apostolic origin of Confirmation.',
      fullText:
          'Now when the apostles, who were in Jerusalem, had heard that '
          'Samaria had received the word of God, they sent unto them Peter '
          'and John. Who, when they were come, prayed for them, that they '
          'might receive the Holy Ghost. For he was not as yet come upon any '
          'of them; but they were only baptized in the name of the Lord Jesus. '
          'Then they laid their hands upon them, and they received the Holy '
          'Ghost.',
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
      keyExcerpt:
          'Now he that confirmeth us with you in Christ, and that hath '
          'anointed us, is God: Who also hath sealed us, and given the pledge '
          'of the Spirit in our hearts.',
      oneSentenceSummary:
          'St. Paul unites the very vocabulary of Confirmation — confirming, '
          'anointing, and sealing — as the work of God in the Christian soul.',
      fullText:
          'Now he that confirmeth us with you in Christ, and that hath '
          'anointed us, is God: Who also hath sealed us, and given the pledge '
          'of the Spirit in our hearts.',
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
      keyExcerpt:
          'But you shall receive the power of the Holy Ghost coming upon you, '
          'and you shall be witnesses unto me in Jerusalem, and in all Judea, '
          'and Samaria, and even to the uttermost part of the earth.',
      oneSentenceSummary:
          'Confirmation equips the baptized with Pentecostal strength to bear '
          'courageous witness to Christ in every corner of daily life.',
      fullText:
          'But you shall receive the power of the Holy Ghost coming upon you, '
          'and you shall be witnesses unto me in Jerusalem, and in all Judea, '
          'and Samaria, and even to the uttermost part of the earth.',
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
      keyExcerpt:
          'And there appeared to them parted tongues as it were of fire, and '
          'it sat upon every one of them: And they were all filled with the '
          'Holy Ghost, and they began to speak with divers tongues, according '
          'as the Holy Ghost gave them to speak.',
      oneSentenceSummary:
          'Confirmation perpetuates the grace of Pentecost in the Church, '
          'sending forth each disciple with the fire of the Spirit.',
      fullText:
          'And when the days of the Pentecost were accomplished, they were all '
          'together in one place: And suddenly there came a sound from heaven, '
          'as of a mighty wind coming, and it filled the whole house where '
          'they were sitting. And there appeared to them parted tongues as it '
          'were of fire, and it sat upon every one of them: And they were all '
          'filled with the Holy Ghost, and they began to speak with divers '
          'tongues, according as the Holy Ghost gave them to speak.',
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
      keyExcerpt:
          'In whom you also, after you had heard the word of truth, (the '
          'gospel of your salvation;) in whom also believing, you were signed '
          'with the holy Spirit of promise, Who is the pledge of our '
          'inheritance.',
      oneSentenceSummary:
          'Being signed with the Holy Spirit is God’s own pledge and down '
          'payment of eternal life with Him.',
      fullText:
          'In whom you also, after you had heard the word of truth, (the '
          'gospel of your salvation;) in whom also believing, you were signed '
          'with the holy Spirit of promise, Who is the pledge of our '
          'inheritance, unto the redemption of acquisition, unto the praise '
          'of his glory.',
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
      keyExcerpt:
          'For which cause I admonish thee, that thou stir up the grace of '
          'God which is in thee, by the imposition of my hands. For God hath '
          'not given us the spirit of fear: but of power, and of love, and of '
          'sobriety.',
      oneSentenceSummary:
          'St. Paul reminds St. Timothy to fan into flame the grace received '
          'through the laying on of hands — a spirit of courage, love, and '
          'self-mastery.',
      fullText:
          'For which cause I admonish thee, that thou stir up the grace of '
          'God which is in thee, by the imposition of my hands. For God hath '
          'not given us the spirit of fear: but of power, and of love, and of '
          'sobriety.',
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
      keyExcerpt:
          'But the Paraclete, the Holy Ghost, whom the Father will send in my '
          'name, he will teach you all things, and bring all things to your '
          'mind, whatsoever I shall have said to you.',
      oneSentenceSummary:
          'Jesus promises the Paraclete — Advocate and Teacher — to make His '
          'words living and interior in the heart of every disciple.',
      fullText:
          'But the Paraclete, the Holy Ghost, whom the Father will send in my '
          'name, he will teach you all things, and bring all things to your '
          'mind, whatsoever I shall have said to you.',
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
      keyExcerpt:
          'Having heard these things, they were baptized in the name of the '
          'Lord Jesus. And when Paul had imposed his hands on them, the Holy '
          'Ghost came upon them.',
      oneSentenceSummary:
          'At Ephesus, St. Paul distinguishes Baptism in Christ from the '
          'apostolic imposition of hands that seals believers with the Spirit.',
      fullText:
          'Having heard these things, they were baptized in the name of the '
          'Lord Jesus. And when Paul had imposed his hands on them, the Holy '
          'Ghost came upon them, and they spoke with tongues and prophesied.',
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
      keyExcerpt:
          'For whosoever are led by the Spirit of God, they are the sons of '
          'God. For you have not received the spirit of bondage again in fear; '
          'but you have received the spirit of adoption of sons, whereby we '
          'cry: Abba (Father).',
      oneSentenceSummary:
          'The Spirit confirms our identity as beloved sons and daughters of '
          'the Father, freeing us from fear.',
      fullText:
          'For whosoever are led by the Spirit of God, they are the sons of '
          'God. For you have not received the spirit of bondage again in fear; '
          'but you have received the spirit of adoption of sons, whereby we '
          'cry: Abba (Father). For the Spirit himself giveth testimony to our '
          'spirit, that we are the sons of God.',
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
      keyExcerpt:
          'But the fruit of the Spirit is, charity, joy, peace, patience, '
          'benignity, goodness, longanimity, mildness, faith, modesty, '
          'continency, chastity.',
      oneSentenceSummary:
          'When we cooperate with the Gifts of the Holy Spirit, our lives '
          'ripen with these twelve unmistakable spiritual fruits.',
      fullText:
          'But the fruit of the Spirit is, charity, joy, peace, patience, '
          'benignity, goodness, longanimity, mildness, faith, modesty, '
          'continency, chastity. Against such there is no law.',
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
      keyExcerpt:
          'And therefore we also having so great a cloud of witnesses over '
          'our head, laying aside every weight and sin which surrounds us, '
          'let us run by patience to the fight proposed to us.',
      oneSentenceSummary:
          'In choosing a Confirmation patron, you join the Communion of Saints '
          '— a living cloud of witnesses cheering you on toward heaven.',
      fullText:
          'And therefore we also having so great a cloud of witnesses over '
          'our head, laying aside every weight and sin which surrounds us, '
          'let us run by patience to the fight proposed to us.',
      bibleLink: const BiblePassageLink(
        bookName: 'Hebrews',
        chapter: 12,
        startVerse: 1,
      ),
    ),
  ]);

  /// Interleaves curated [scripture] passages with [patristic] quotes (1 Bible
  /// passage followed by [patristicPerScripture] patristic passages) so a
  /// vertical swipe reader flows naturally between Sacred Scripture and the
  /// Church Fathers.
  static List<ThematicPassage> interleavePassages({
    required List<ThematicPassage> scripture,
    required List<ThematicPassage> patristic,
    int patristicPerScripture = 2,
  }) {
    if (scripture.isEmpty) return List<ThematicPassage>.from(patristic);
    if (patristic.isEmpty) return List<ThematicPassage>.from(scripture);
    final step = patristicPerScripture < 1 ? 1 : patristicPerScripture;
    final combined = <ThematicPassage>[];
    int sIdx = 0;
    int pIdx = 0;

    while (sIdx < scripture.length || pIdx < patristic.length) {
      if (sIdx < scripture.length) {
        combined.add(scripture[sIdx++]);
      }
      for (int k = 0; k < step && pIdx < patristic.length; k++) {
        combined.add(patristic[pIdx++]);
      }
    }
    return combined;
  }
}
