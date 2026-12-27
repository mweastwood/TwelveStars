import 'package:material_ui/material_ui.dart';

/// Stable identifiers for all nine hidden Catholic Easter eggs in Twelve Stars.
enum EasterEggId {
  twelveStarsCrown('twelve_stars_crown'),
  angelusBell('angelus_bell'),
  stAnthonyLostFound('st_anthony_lost_found'),
  latinAcclamation('latin_acclamation'),
  tolleLege('tolle_lege'),
  crownOfRoses('crown_of_roses'),
  shortestVerse('shortest_verse'),
  litanyOfSaints('litany_of_saints'),
  stLawrenceHumor('st_lawrence_humor');

  final String storageKey;

  const EasterEggId(this.storageKey);

  static EasterEggId? fromStorageKey(String key) {
    for (final id in EasterEggId.values) {
      if (id.storageKey == key) return id;
    }
    return null;
  }
}

/// Optional Scripture jump target attached to an Easter egg dialog.
class EasterEggBibleTarget {
  final String bookAbbrev;
  final int chapter;
  final int verse;
  final int? endVerse;
  final String label;

  const EasterEggBibleTarget({
    required this.bookAbbrev,
    required this.chapter,
    required this.verse,
    this.endVerse,
    required this.label,
  });
}

/// Metadata and content for a discoverable Catholic Easter egg.
class EasterEggDefinition {
  final EasterEggId id;
  final String title;
  final String latinMotto;
  final String quote;
  final String quoteAttribution;
  final String lore;
  final String hint;
  final String locationLabel;
  final IconData icon;
  final String? saintId;
  final EasterEggBibleTarget? bibleTarget;

  const EasterEggDefinition({
    required this.id,
    required this.title,
    required this.latinMotto,
    required this.quote,
    required this.quoteAttribution,
    required this.lore,
    required this.hint,
    required this.locationLabel,
    required this.icon,
    this.saintId,
    this.bibleTarget,
  });
}

/// A matched Latin Catholic motto searched in Unified Search.
class LatinMottoMatch {
  final String latin;
  final String translation;
  final String attribution;
  final String lore;

  const LatinMottoMatch({
    required this.latin,
    required this.translation,
    required this.attribution,
    required this.lore,
  });
}

/// Result of matching a user search query against search-based Easter eggs.
class EasterEggSearchMatch {
  final EasterEggDefinition definition;
  final LatinMottoMatch? latinMotto;

  const EasterEggSearchMatch({required this.definition, this.latinMotto});
}

/// Central catalog and query matchers for Twelve Stars' 9 Catholic Easter eggs.
class EasterEggCatalog {
  EasterEggCatalog._();

  static const List<EasterEggDefinition> all = [
    EasterEggDefinition(
      id: EasterEggId.twelveStarsCrown,
      title: 'Crown of Twelve Stars',
      latinMotto: 'Corona Stellarum Duodecim',
      quote:
          '“And a great sign appeared in heaven: a woman clothed with the sun, '
          'and the moon under her feet, and on her head a crown of twelve stars.”',
      quoteAttribution: 'Revelation 12:1',
      lore:
          'This vision of Our Lady, Queen of Heaven — crowned with the twelve '
          'tribes of Israel and the twelve Apostles — gives Twelve Stars its '
          'name.',
      hint:
          'Open the menu and tap the app version as many times as the stars '
          'in Our Lady’s crown.',
      locationLabel: 'Menu',
      icon: Icons.auto_awesome_rounded,
      bibleTarget: EasterEggBibleTarget(
        bookAbbrev: 'REV',
        chapter: 12,
        verse: 1,
        label: 'Read Revelation 12:1',
      ),
    ),
    EasterEggDefinition(
      id: EasterEggId.angelusBell,
      title: 'The Angelus Bell',
      latinMotto: 'Angelus Domini nuntiavit Mariae',
      quote:
          '“The Angel of the Lord declared unto Mary — and she conceived of '
          'the Holy Spirit.”',
      quoteAttribution: 'Traditional Devotion (6 AM · Noon · 6 PM)',
      lore:
          'For centuries, church bells have rung three triple strokes at dawn, '
          'noon, and dusk, inviting the faithful to pause their work and '
          'remember the Incarnation. During Eastertide, the Church sings the '
          'Regina Caeli in its place.',
      hint:
          'In the Missal, ring the liturgical day card three times like a '
          'parish bell at noon.',
      locationLabel: 'Missal',
      icon: Icons.notifications_active_rounded,
    ),
    EasterEggDefinition(
      id: EasterEggId.stAnthonyLostFound,
      title: 'St. Anthony’s Lost & Found',
      latinMotto: 'Sancte Antoni, ora pro nobis',
      quote: '“Tony, Tony, look around — something’s lost and must be found!”',
      quoteAttribution: 'Popular Catholic Rhyming Prayer',
      lore:
          'When a runaway novice once took St. Anthony of Padua’s treasured '
          'annotated Psalter, Anthony prayed fervently and the book was '
          'returned. Ever since, Catholics have entrusted lost keys, wallets, '
          'and peace of heart to his intercession.',
      hint:
          'Ask Search for help when your keys have gone missing — or call on '
          '“Tony, Tony”.',
      locationLabel: 'Search',
      icon: Icons.key_rounded,
      saintId: 'anthony-of-padua',
    ),
    EasterEggDefinition(
      id: EasterEggId.latinAcclamation,
      title: 'Sacred Mottoes of the Saints',
      latinMotto: 'Ad Majorem Dei Gloriam',
      quote:
          '“Pray and work; all for the greater glory of God — thanks be to God!”',
      quoteAttribution: 'Monastic & Saintly Tradition',
      lore:
          'Across two millennia, saints and religious orders distilled entire '
          'spiritualities into two or three Latin words — short sparks of '
          'prayer carried on the lips throughout the day.',
      hint:
          'Speak a timeless Latin motto into Search — such as “Deo Gratias”, '
          '“Ora et Labora”, “Totus Tuus”, or “AMDG”.',
      locationLabel: 'Search',
      icon: Icons.translate_rounded,
    ),
    EasterEggDefinition(
      id: EasterEggId.tolleLege,
      title: 'Tolle, Lege',
      latinMotto: 'Take Up and Read — Confessions VIII.12',
      quote:
          '“I heard from a neighboring house a voice, as of boy or girl, '
          'chanting and oft repeating, ‘Take up and read; take up and read.’”',
      quoteAttribution: 'St. Augustine of Hippo (AD 386)',
      lore:
          'Weeping beneath a fig tree in Milan, Augustine obeyed the child’s '
          'chant, opened St. Paul’s Letter to the Romans, and read the first '
          'lines his eyes met — the turning point of his conversion.',
      hint:
          'In the Library, linger with a long press on Today’s Passage to hear '
          'the voice from Augustine’s garden.',
      locationLabel: 'Library',
      icon: Icons.menu_book_rounded,
      saintId: 'augustine-of-hippo',
      bibleTarget: EasterEggBibleTarget(
        bookAbbrev: 'ROM',
        chapter: 13,
        verse: 13,
        endVerse: 14,
        label: 'Read Romans 13:13–14',
      ),
    ),
    EasterEggDefinition(
      id: EasterEggId.crownOfRoses,
      title: 'A Crown of Roses',
      latinMotto: 'Rosarium — A Garland of Roses',
      quote:
          '“Each Hail Mary well said is a mystic rose offered to Our Lady; '
          'fifty roses weave a heavenly crown.”',
      quoteAttribution: 'St. Louis-Marie Grignion de Montfort',
      lore:
          'The word Rosary comes from the Latin rosarium, a rose garden or '
          'garland. In Catholic devotion, every bead prayed with love blooms '
          'into a rose laid at the feet of the Blessed Mother.',
      hint:
          'While praying the Rosary, hold a finger gently on the bead chain to '
          'see what blooms from every Hail Mary.',
      locationLabel: 'Rosary',
      icon: Icons.local_florist_rounded,
    ),
    EasterEggDefinition(
      id: EasterEggId.shortestVerse,
      title: 'The Shortest Verse',
      latinMotto: 'Et lacrimatus est Iesus',
      quote: '“And Jesus wept.”',
      quoteAttribution: 'John 11:35',
      lore:
          'Just two words in Greek (Ἐδάκρυσεν ὁ Ἰησοῦς) and three in English — '
          'yet the shortest verse in Scripture reveals the tender heart of the '
          'Incarnation: Almighty God weeping beside the tomb of his friend '
          'Lazarus.',
      hint:
          'In the Bible reader, long-press the chapter bar at the bottom to '
          'uncover the shortest verse in all of Scripture.',
      locationLabel: 'Bible',
      icon: Icons.water_drop_rounded,
      bibleTarget: EasterEggBibleTarget(
        bookAbbrev: 'JHN',
        chapter: 11,
        verse: 35,
        label: 'Jump to John 11:35',
      ),
    ),
    EasterEggDefinition(
      id: EasterEggId.litanyOfSaints,
      title: 'Ora Pro Nobis',
      latinMotto: 'Sancti Dei omnes, intercedite pro nobis',
      quote:
          '“Therefore, since we are surrounded by so great a cloud of '
          'witnesses, let us run with perseverance the race set before us.”',
      quoteAttribution: 'Hebrews 12:1 · Litany of the Saints',
      lore:
          'Chanted at the Easter Vigil, ordinations, and papal conclaves, the '
          'Litany of the Saints unites the Church on earth with our friends in '
          'heaven in a single chorus of intercession.',
      hint:
          'Open any saint in the Communion of Saints and tap their portrait '
          'seven times to invoke the Litany.',
      locationLabel: 'Saints',
      icon: Icons.groups_rounded,
    ),
    EasterEggDefinition(
      id: EasterEggId.stLawrenceHumor,
      title: 'Turn Me Over, I’m Done!',
      latinMotto: 'Assum est, inquit, versa et manduca',
      quote: '“Turn me over — I’m done on this side!”',
      quoteAttribution: 'St. Lawrence of Rome (AD 258)',
      lore:
          'Ordered by the Roman prefect to hand over the “treasures of the '
          'Church,” Deacon Lawrence presented the poor, the sick, and the '
          'orphaned. Tradition recalls that even in martyrdom he kept his '
          'irrepressible wit — making him patron of cooks and comedians.',
      hint:
          'Find St. Lawrence of Rome among the saints and long-press his '
          'portrait for a martyr’s famous wit.',
      locationLabel: 'Saints',
      icon: Icons.local_fire_department_rounded,
      saintId: 'lawrence-of-rome',
    ),
  ];

  static final Map<EasterEggId, EasterEggDefinition> _byId = Map.unmodifiable({
    for (final egg in all) egg.id: egg,
  });

  static EasterEggDefinition byId(EasterEggId id) => _byId[id]!;

  /// 1-based index of [id] in [all] for display badges.
  static int numberFor(EasterEggId id) =>
      all.indexWhere((egg) => egg.id == id) + 1;

  static const Set<String> _stAnthonyExactQueries = {
    'lost keys',
    'my lost keys',
    'lost my keys',
    'i lost my keys',
    'find my keys',
    'where are my keys',
    'lost and found',
    'something is lost',
    'something s lost',
    'somethings lost',
    'tony tony',
    'tony tony look around',
    'i lost something',
    'lost something',
  };

  static const Map<String, LatinMottoMatch> _latinMottoes = {
    'deo gratias': LatinMottoMatch(
      latin: 'Deo Gratias',
      translation: 'Thanks be to God!',
      attribution: 'Response at Mass & Divine Office',
      lore:
          'The joyful response echoing at the end of every Scripture reading '
          'and at the dismissal of Mass — turning every ending into gratitude.',
    ),
    'fiat': LatinMottoMatch(
      latin: 'Fiat mihi secundum verbum tuum',
      translation: 'Let it be done to me according to thy word.',
      attribution: 'The Blessed Virgin Mary (Luke 1:38)',
      lore:
          'Mary’s humble “yes” at the Annunciation became the doorway of our '
          'salvation — the supreme model of Christian surrender to God’s will.',
    ),
    'ora et labora': LatinMottoMatch(
      latin: 'Ora et Labora',
      translation: 'Pray and work.',
      attribution: 'Benedictine Motto (Rule of St. Benedict)',
      lore:
          'Summarizes St. Benedict’s balanced monastic rhythm, sanctifying '
          'both quiet liturgy and ordinary daily labor as offerings to God.',
    ),
    'amdg': LatinMottoMatch(
      latin: 'Ad Majorem Dei Gloriam',
      translation: 'For the greater glory of God.',
      attribution: 'St. Ignatius of Loyola & Society of Jesus',
      lore:
          'Inscribed at the top of letters, essays, and exams for five '
          'centuries as a reminder to direct every effort toward God’s glory.',
    ),
    'ad majorem dei gloriam': LatinMottoMatch(
      latin: 'Ad Majorem Dei Gloriam',
      translation: 'For the greater glory of God.',
      attribution: 'St. Ignatius of Loyola & Society of Jesus',
      lore:
          'Inscribed at the top of letters, essays, and exams for five '
          'centuries as a reminder to direct every effort toward God’s glory.',
    ),
    'totus tuus': LatinMottoMatch(
      latin: 'Totus Tuus',
      translation: 'Totally yours.',
      attribution: 'St. John Paul II · St. Louis de Montfort',
      lore:
          'Short for “Totus tuus ego sum, et omnia mea tua sunt” — Pope St. '
          'John Paul II’s papal motto of total consecration to Jesus through '
          'Mary.',
    ),
    'memento mori': LatinMottoMatch(
      latin: 'Memento Mori',
      translation: 'Remember that you must die.',
      attribution: 'Christian Monastic & Ascetic Tradition',
      lore:
          'Not morbid, but liberating: remembering the brevity of earthly life '
          'awakens gratitude, humility, and urgency to love God and neighbor '
          'today.',
    ),
    'maranatha': LatinMottoMatch(
      latin: 'Maranatha!',
      translation: 'Come, Lord Jesus!',
      attribution: '1 Corinthians 16:22 · Revelation 22:20',
      lore:
          'One of the earliest Aramaic prayers preserved untranslated in the '
          'New Testament — the Church’s Advent longing for Christ’s return.',
    ),
  };

  static const Map<String, String> _diacriticMap = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'ā': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'ē': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ī': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ō': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ū': 'u',
    'ñ': 'n',
    'ç': 'c',
    'æ': 'ae',
    'œ': 'oe',
  };

  /// Normalizes a raw user query for Easter egg phrase matching (folding
  /// common Latin diacritics, mapping `&` to `and`, and collapsing dotted
  /// initialisms like `A.M.D.G.` to `amdg`).
  static String normalizeQuery(String raw) {
    final lower = raw.trim().toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_diacriticMap[ch] ?? ch);
    }
    var normalized = buffer.toString();
    normalized = normalized.replaceAll('&', ' and ');
    // Collapse dotted initialisms such as "a.m.d.g." -> "amdg".
    normalized = normalized.replaceAllMapped(
      RegExp(r'\b(?:[a-z]\.){2,}[a-z]?\.?'),
      (m) => m.group(0)!.replaceAll('.', ''),
    );
    normalized = normalized.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return normalized.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Checks whether [rawQuery] triggers a search-based Easter egg.
  static EasterEggSearchMatch? matchSearchQuery(String rawQuery) {
    final normalized = normalizeQuery(rawQuery);
    if (normalized.isEmpty) return null;

    if (_stAnthonyExactQueries.contains(normalized) ||
        normalized.startsWith('tony tony')) {
      return EasterEggSearchMatch(
        definition: byId(EasterEggId.stAnthonyLostFound),
      );
    }

    final motto = _latinMottoes[normalized];
    if (motto != null) {
      return EasterEggSearchMatch(
        definition: byId(EasterEggId.latinAcclamation),
        latinMotto: motto,
      );
    }

    return null;
  }
}
