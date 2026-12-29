import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/library_database.dart';

/// Consolidated bookshelf sections displayed on the Library tab.
///
/// Maps all granular catalog categories onto five timeless shelves while
/// preserving each book's exact [LibraryBookItem.category] badge inside
/// the Book Detail Sheet and global search.
enum LibraryShelf {
  spiritualClassics('Spiritual Classics', Icons.self_improvement_rounded),
  catechisms('Catechisms', Icons.menu_book_rounded),
  councilsAndMagisterium(
    'Councils & Magisterium',
    Icons.account_balance_rounded,
  ),
  churchFathers('Church Fathers', Icons.church_rounded),
  doctorsOfTheChurch('Doctors of the Church', Icons.school_rounded);

  final String title;
  final IconData icon;

  const LibraryShelf(this.title, this.icon);

  /// Resolves the consolidated shelf for [book].
  static LibraryShelf forBook(LibraryBookItem book) {
    switch (book.category) {
      case 'Catechisms':
        return LibraryShelf.catechisms;
      case 'Ecumenical Councils':
      case 'Papal Encyclicals':
      case 'Magisterium':
        return LibraryShelf.councilsAndMagisterium;
      case 'Spiritual Classics':
      case 'Marian & Spiritual Classics':
      case 'Monastic & Spiritual Classics':
      case 'Doctors of the Church / Spiritual Classics':
      case 'Catholic Apologetics':
        return LibraryShelf.spiritualClassics;
      case 'Doctors of the Church':
        return LibraryShelf.doctorsOfTheChurch;
      case 'Apostolic Fathers':
      case 'Early Apologists':
      case 'Church Fathers':
      case 'Patristics':
      case 'Historical Sources':
      default:
        return LibraryShelf.churchFathers;
    }
  }

  /// Groups [catalog] into non-empty shelves ordered by [LibraryShelf.values].
  static Map<LibraryShelf, List<LibraryBookItem>> groupCatalog(
    List<LibraryBookItem> catalog,
  ) {
    final grouped = <LibraryShelf, List<LibraryBookItem>>{};
    for (final shelf in LibraryShelf.values) {
      grouped[shelf] = <LibraryBookItem>[];
    }
    for (final book in catalog) {
      grouped[forBook(book)]!.add(book);
    }
    grouped.removeWhere((_, books) => books.isEmpty);
    return grouped;
  }
}

/// Visual binding metadata used to render a book as a tactile leather/cloth
/// spine or face-out illuminated hardcover.
class LibraryBookVisualStyle {
  final String shortTitle;
  final Color bindingColor;
  final Color inkColor;
  final Color accentGold;
  final double spineWidth;
  final double spineHeight;
  final bool isLightBinding;

  const LibraryBookVisualStyle({
    required this.shortTitle,
    required this.bindingColor,
    required this.inkColor,
    required this.accentGold,
    required this.spineWidth,
    required this.spineHeight,
    this.isLightBinding = false,
  });
}

/// Curated monastic/liturgical binding palette and readable short spine titles
/// for all catalog titles, with deterministic fallbacks for any custom entries.
class LibraryBookStyles {
  const LibraryBookStyles._();

  // Traditional leather & cloth binding hues.
  static const Color _burgundy = Color(0xFF7B1E26);
  static const Color _crimson = Color(0xFF8C2630);
  static const Color _marianNavy = Color(0xFF1B3B6F);
  static const Color _slateIndigo = Color(0xFF27426B);
  static const Color _monasticGreen = Color(0xFF1F4F3C);
  static const Color _oliveCedar = Color(0xFF354D32);
  static const Color _walnut = Color(0xFF523220);
  static const Color _espresso = Color(0xFF42281B);
  static const Color _royalPlum = Color(0xFF4E2659);
  static const Color _vellum = Color(0xFFE3D6BA);

  static const Color _ivoryInk = Color(0xFFF7E9CE);
  static const Color _vellumInk = Color(0xFF352414);
  static const Color _warmGold = Color(0xFFE8C87A);
  static const Color _darkGold = Color(0xFF634614);

  static const List<Color> _fallbackPalette = [
    _burgundy,
    _marianNavy,
    _monasticGreen,
    _walnut,
    _royalPlum,
    _vellum,
    _crimson,
    _slateIndigo,
  ];

  static const Map<String, ({String shortTitle, Color color, double height})>
  _curated = {
    // Sacred Scripture (used by curated Bible cards in the vertical reader)
    'sacred-scripture': (
      shortTitle: 'Sacred\nScripture',
      color: _crimson,
      height: 132,
    ),

    // Catechisms
    'baltimore_catechism': (
      shortTitle: 'Baltimore\nCatechism',
      color: _marianNavy,
      height: 126,
    ),
    'council_of_trent': (
      shortTitle: 'Roman\nCatechism',
      color: _burgundy,
      height: 132,
    ),
    'ccc_usccb': (shortTitle: 'Catechism\n(CCC)', color: _walnut, height: 128),

    // Councils & Magisterium
    'seven_ecumenical_councils': (
      shortTitle: 'Seven\nCouncils',
      color: _royalPlum,
      height: 132,
    ),
    'council_of_trent_canons': (
      shortTitle: 'Trent\nCanons',
      color: _burgundy,
      height: 128,
    ),
    'vatican_i_constitutions': (
      shortTitle: 'Vatican\nCouncil I',
      color: _marianNavy,
      height: 122,
    ),
    'vatican_ii_documents': (
      shortTitle: 'Vatican\nCouncil II',
      color: _vellum,
      height: 130,
    ),
    'classic_papal_encyclicals': (
      shortTitle: 'Classic\nEncyclicals',
      color: _crimson,
      height: 126,
    ),
    'modern_papal_encyclicals': (
      shortTitle: 'Modern\nEncyclicals',
      color: _slateIndigo,
      height: 128,
    ),
    'code_of_canon_law': (
      shortTitle: 'Canon\nLaw (1983)',
      color: _monasticGreen,
      height: 124,
    ),

    // Spiritual Classics
    'john_cross_ascent_mount_carmel': (
      shortTitle: 'Ascent of\nMt. Carmel',
      color: _burgundy,
      height: 124,
    ),
    'john_cross_dark_night_soul': (
      shortTitle: 'Dark Night\nof the Soul',
      color: _espresso,
      height: 118,
    ),
    'montfort_true_devotion': (
      shortTitle: 'True\nDevotion',
      color: _marianNavy,
      height: 120,
    ),
    'benedict_rule': (
      shortTitle: 'Rule of\nSt. Benedict',
      color: _monasticGreen,
      height: 122,
    ),
    'francis_de_sales_devout_life': (
      shortTitle: 'Devout\nLife',
      color: _walnut,
      height: 126,
    ),
    'francis_de_sales_love_of_god': (
      shortTitle: 'Love of\nGod',
      color: _royalPlum,
      height: 130,
    ),
    'teresa_interior_castle': (
      shortTitle: 'Interior\nCastle',
      color: _slateIndigo,
      height: 124,
    ),
    'teresa_way_of_perfection': (
      shortTitle: 'Way of\nPerfection',
      color: _vellum,
      height: 128,
    ),
    'kempis_imitation_of_christ': (
      shortTitle: 'Imitation\nof Christ',
      color: _crimson,
      height: 126,
    ),
    'therese_story_of_a_soul': (
      shortTitle: 'Story of\na Soul',
      color: _vellum,
      height: 122,
    ),
    'catherine_dialogue': (
      shortTitle: 'Dialogue of\nSt. Catherine',
      color: _burgundy,
      height: 130,
    ),
    'ignatius_spiritual_exercises': (
      shortTitle: 'Spiritual\nExercises',
      color: _espresso,
      height: 124,
    ),
    'scupoli_spiritual_combat': (
      shortTitle: 'Spiritual\nCombat',
      color: _oliveCedar,
      height: 122,
    ),
    'chesterton_orthodoxy': (
      shortTitle: 'Orthodoxy',
      color: _marianNavy,
      height: 120,
    ),
    'chesterton_everlasting_man': (
      shortTitle: 'Everlasting\nMan',
      color: _walnut,
      height: 128,
    ),

    // Church Fathers (Apostolic, Apologists, Patristics, Fathers)
    'didache_lightfoot': (
      shortTitle: 'The\nDidache',
      color: _vellum,
      height: 114,
    ),
    'first_clement_lightfoot': (
      shortTitle: 'First\nClement',
      color: _burgundy,
      height: 118,
    ),
    'second_clement_lightfoot': (
      shortTitle: 'Second\nClement',
      color: _walnut,
      height: 114,
    ),
    'ignatius_epistles': (
      shortTitle: 'St.\nIgnatius',
      color: _marianNavy,
      height: 122,
    ),
    'polycarp_writings': (
      shortTitle: 'St.\nPolycarp',
      color: _monasticGreen,
      height: 118,
    ),
    'diognetus_lightfoot': (
      shortTitle: 'To\nDiognetus',
      color: _royalPlum,
      height: 114,
    ),
    'justin_martyr_apologies': (
      shortTitle: 'Justin\nApologies',
      color: _crimson,
      height: 122,
    ),
    'justin_dialogue_trypho': (
      shortTitle: 'Dialogue\nw/ Trypho',
      color: _oliveCedar,
      height: 126,
    ),
    'irenaeus_against_heresies': (
      shortTitle: 'Against\nHeresies',
      color: _slateIndigo,
      height: 132,
    ),
    'athanasius_on_the_incarnation': (
      shortTitle: 'On the\nIncarnation',
      color: _vellum,
      height: 120,
    ),
    'athanasius_life_of_anthony': (
      shortTitle: 'Life of\nSt. Anthony',
      color: _walnut,
      height: 118,
    ),
    'augustine_confessions': (
      shortTitle: 'The\nConfessions',
      color: _burgundy,
      height: 132,
    ),
    'augustine_city_of_god': (
      shortTitle: 'City of\nGod',
      color: _marianNavy,
      height: 134,
    ),
    'cyril_catechetical_lectures': (
      shortTitle: 'Cyril\nLectures',
      color: _monasticGreen,
      height: 128,
    ),
    'basil_on_the_holy_spirit': (
      shortTitle: 'On the\nHoly Spirit',
      color: _royalPlum,
      height: 122,
    ),
    'gregory_theological_orations': (
      shortTitle: 'Theological\nOrations',
      color: _crimson,
      height: 126,
    ),
    'chrysostom_on_the_priesthood': (
      shortTitle: 'On the\nPriesthood',
      color: _espresso,
      height: 124,
    ),
    'ambrose_mysteries_and_sacraments': (
      shortTitle: 'Mysteries &\nSacraments',
      color: _slateIndigo,
      height: 122,
    ),
    'vincent_commonitory': (
      shortTitle: 'The\nCommonitory',
      color: _vellum,
      height: 116,
    ),
    'leo_great_tome_and_sermons': (
      shortTitle: 'Pope Leo\nTome',
      color: _burgundy,
      height: 124,
    ),
    'gregory_pastoral_rule': (
      shortTitle: 'Pastoral\nRule',
      color: _oliveCedar,
      height: 126,
    ),
    'cyprian_unity_of_church': (
      shortTitle: 'Unity of\nthe Church',
      color: _royalPlum,
      height: 122,
    ),
    'john_damascene_orthodox_faith': (
      shortTitle: 'Orthodox\nFaith',
      color: _marianNavy,
      height: 130,
    ),

    // Doctors of the Church
    'anselm_proslogion': (
      shortTitle: 'Proslogion',
      color: _walnut,
      height: 116,
    ),
    'anselm_cur_deus_homo': (
      shortTitle: 'Cur Deus\nHomo',
      color: _burgundy,
      height: 122,
    ),
    'summa_theologiae': (
      shortTitle: 'Summa\nTheologiae',
      color: _espresso,
      height: 132,
    ),
    'summa_contra_gentiles': (
      shortTitle: 'Summa Contra\nGentiles',
      color: _slateIndigo,
      height: 130,
    ),
    'aquinas_compendium_of_theology': (
      shortTitle: 'Compendium\nof Theology',
      color: _monasticGreen,
      height: 128,
    ),
    'aquinas_catechetical_instructions': (
      shortTitle: 'Aquinas\nCatechetical',
      color: _marianNavy,
      height: 126,
    ),
    'bonaventure_minds_road_to_god': (
      shortTitle: "Mind's Road\nto God",
      color: _royalPlum,
      height: 120,
    ),

    // Historical Sources
    'josephus_antiquities': (
      shortTitle: 'Josephus\nAntiquities',
      color: _walnut,
      height: 132,
    ),
    'dead_sea_scrolls': (
      shortTitle: 'Dead Sea\nScrolls',
      color: _vellum,
      height: 124,
    ),
  };

  /// Computes a deterministic [LibraryBookVisualStyle] for [book].
  static LibraryBookVisualStyle forBook(LibraryBookItem book) {
    final curated = _curated[book.id];
    final hash = _stableHash(book.id);
    final Color bindingColor =
        curated?.color ?? _fallbackPalette[hash % _fallbackPalette.length];
    final bool isLight = bindingColor == _vellum;
    final String shortTitle = curated?.shortTitle ?? _abbreviateTitle(book);

    final int volumeCount = book.volumes?.length ?? 1;
    final double baseWidth = volumeCount >= 6
        ? 64.0
        : (volumeCount > 1 ? 60.0 : 56.0);
    final double baseHeight = curated?.height ?? (116.0 + (hash % 4) * 4.0);

    return LibraryBookVisualStyle(
      shortTitle: shortTitle,
      bindingColor: bindingColor,
      inkColor: isLight ? _vellumInk : _ivoryInk,
      accentGold: isLight ? _darkGold : _warmGold,
      spineWidth: baseWidth,
      spineHeight: baseHeight,
      isLightBinding: isLight,
    );
  }

  /// Formats a positive integer volume count as a classic Roman numeral badge.
  static String toRomanNumeral(int value) {
    if (value <= 0) return '';
    const numerals = [
      (100, 'C'),
      (90, 'XC'),
      (50, 'L'),
      (40, 'XL'),
      (10, 'X'),
      (9, 'IX'),
      (5, 'V'),
      (4, 'IV'),
      (1, 'I'),
    ];
    var remaining = value;
    final buffer = StringBuffer();
    for (final (num, sym) in numerals) {
      while (remaining >= num) {
        buffer.write(sym);
        remaining -= num;
      }
    }
    return buffer.toString();
  }

  static int _stableHash(String input) {
    var hash = 0;
    for (var i = 0; i < input.length; i++) {
      hash = ((hash * 31) + input.codeUnitAt(i)) & 0x7fffffff;
    }
    return hash;
  }

  static String _abbreviateTitle(LibraryBookItem book) {
    final words = book.title
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length <= 2) return words.join('\n');
    return '${words[0]} ${words[1]}\n${words[2]}';
  }
}
