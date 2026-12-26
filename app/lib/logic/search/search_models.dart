import '../bible_citation_parser.dart';

/// Top-level searchable corpora across Twelve Stars.
enum SearchCorpus {
  bible('bible', 'Bible'),
  library('library', 'Library'),
  prayer('prayer', 'Prayers'),
  saint('saint', 'Saints'),
  notes('notes', 'My Notes');

  final String dbValue;
  final String label;

  const SearchCorpus(this.dbValue, this.label);

  static SearchCorpus? fromDbValue(String? value) {
    if (value == null) return null;
    for (final c in SearchCorpus.values) {
      if (c.dbValue == value) return c;
    }
    return null;
  }
}

/// Chronological era buckets for Refugia-style Timeline filtering & sorting.
enum SearchEra {
  scripture('scripture', 'Scripture'),
  apostolic('apostolic', 'Apostolic (to 150)'),
  anteNicene('ante_nicene', 'Ante-Nicene (151–325)'),
  nicene('nicene', 'Nicene (326–451)'),
  latePatristic('late_patristic', 'Late Patristic (452–800)'),
  medieval('medieval', 'Medieval (801–1500)'),
  modern('modern', 'Modern (1501+)'),
  liturgy('liturgy', 'Liturgy & Prayers');

  final String dbValue;
  final String label;

  const SearchEra(this.dbValue, this.label);

  static SearchEra? fromDbValue(String? value) {
    if (value == null) return null;
    for (final e in SearchEra.values) {
      if (e.dbValue == value) return e;
    }
    return null;
  }
}

/// Result sort ordering for unified search.
enum SearchSortMode { relevance, chronological }

/// A single highlighted or plain text segment inside a KWIC search snippet.
class SearchSnippetSpan {
  final String text;
  final bool isMatch;

  const SearchSnippetSpan(this.text, {this.isMatch = false});
}

/// Instant OneBox jump card for a matching Library Book, Saint, Prayer, or Theme.
class SearchEntityJump {
  final String entityType; // 'book' | 'saint' | 'prayer' | 'theme'
  final String id;
  final String title;
  final String subtitle;
  final String? description;
  final String? authorSaintId;
  final String? assetPath;
  final String? matchedLang;

  const SearchEntityJump({
    required this.entityType,
    required this.id,
    required this.title,
    required this.subtitle,
    this.description,
    this.authorSaintId,
    this.assetPath,
    this.matchedLang,
  });
}

/// A single Bible verse line inside a multi-passage Bible OneBox card.
class BibleOneBoxVerse {
  final int verseNumber;
  final String text;

  const BibleOneBoxVerse({required this.verseNumber, required this.text});
}

/// Parsed scholastic reference into St. Thomas Aquinas's *Summa Theologiae*
/// (e.g. `ST I, q. 2, a. 3`, `Summa I-II, q. 94, a. 2`, `ST Suppl., q. 71, a. 2`).
class SummaReference {
  final String partCode; // 'I', 'I–II', 'II–II', 'III', 'Suppl.'
  final String partName; // 'Prima Pars', 'Prima Secundae', etc.
  final String volumeKey; // 'prima_pars', 'prima_secundae', etc.
  final String assetPath;
  final int questionNumber;
  final int? articleNumber;

  const SummaReference({
    required this.partCode,
    required this.partName,
    required this.volumeKey,
    required this.assetPath,
    required this.questionNumber,
    this.articleNumber,
  });

  String get sectionId => 'q_$questionNumber';

  String get displayLabel => articleNumber != null
      ? 'ST $partCode, q. $questionNumber, a. $articleNumber'
      : 'ST $partCode, q. $questionNumber';
}

/// Instant OneBox jump card for a resolved *Summa Theologiae* reference.
class SummaOneBoxResult {
  final SummaReference reference;
  final String questionTitle;
  final String? articleTitle;
  final String previewText;
  final int itemIndex;

  const SummaOneBoxResult({
    required this.reference,
    required this.questionTitle,
    this.articleTitle,
    required this.previewText,
    required this.itemIndex,
  });
}

/// Instant OneBox card for a resolved Bible reference (including "Cited in Library").
class BibleOneBoxResult {
  final BibleCitation citation;
  final String translationCode;
  final List<BibleOneBoxVerse> verses;
  final List<SearchResultItem> citedInLibrary;
  final int totalCitedInLibrary;

  const BibleOneBoxResult({
    required this.citation,
    required this.translationCode,
    required this.verses,
    this.citedInLibrary = const [],
    this.totalCitedInLibrary = 0,
  });
}

/// One-tap offline Catholic synonym expansion suggestion chip.
class SynonymChipSuggestion {
  final String canonical;
  final String label;
  final List<String> terms;

  const SynonymChipSuggestion({
    required this.canonical,
    required this.label,
    required this.terms,
  });
}

/// A unified ranked search hit across Bible, Library, Prayers, Saints, or Notes.
class SearchResultItem {
  final int docId;
  final SearchCorpus corpus;
  final String groupKey;
  final String lang;
  final String translation;
  final SearchEra era;
  final int eraYear;
  final String bookId;
  final String? volumeKey;
  final String? assetPath;
  final String? sectionId;
  final int? chapter;
  final int? verse;
  final int? questionNumber;
  final String title;
  final String subtitle;
  final String body;
  final String summary;
  final String keyExcerpt;
  final String? primaryTheme;
  final List<String> secondaryThemes;
  final String? authorSaintId;
  final List<SearchSnippetSpan> snippetSpans;
  final double score;

  /// Optional hint explaining conceptual/theme/summary match when literal text
  /// did not contain every query word.
  final String? matchHint;

  /// True if the hit came from user's personal notes/favorites DB.
  final bool isPersonalFavorite;

  const SearchResultItem({
    required this.docId,
    required this.corpus,
    required this.groupKey,
    required this.lang,
    required this.translation,
    required this.era,
    required this.eraYear,
    required this.bookId,
    this.volumeKey,
    this.assetPath,
    this.sectionId,
    this.chapter,
    this.verse,
    this.questionNumber,
    required this.title,
    required this.subtitle,
    required this.body,
    this.summary = '',
    this.keyExcerpt = '',
    this.primaryTheme,
    this.secondaryThemes = const [],
    this.authorSaintId,
    this.snippetSpans = const [],
    this.score = 0.0,
    this.matchHint,
    this.isPersonalFavorite = false,
  });
}

/// Complete response returned by `SearchEngine.search(...)`.
class SearchResponse {
  final String query;
  final List<BibleOneBoxResult> bibleOneBox;
  final List<SummaOneBoxResult> summaOneBox;
  final List<SearchEntityJump> entityJumps;
  final List<SearchResultItem> results;
  final String? didYouMean;
  final List<SynonymChipSuggestion> synonymChips;
  final Map<SearchCorpus, int> countsByCorpus;
  final Map<SearchEra, int> countsByEra;
  final bool isPureBibleRefQuery;
  final bool isPureSummaRefQuery;

  const SearchResponse({
    required this.query,
    this.bibleOneBox = const [],
    this.summaOneBox = const [],
    this.entityJumps = const [],
    this.results = const [],
    this.didYouMean,
    this.synonymChips = const [],
    this.countsByCorpus = const {},
    this.countsByEra = const {},
    this.isPureBibleRefQuery = false,
    this.isPureSummaRefQuery = false,
  });

  bool get isEmpty =>
      bibleOneBox.isEmpty &&
      summaOneBox.isEmpty &&
      entityJumps.isEmpty &&
      results.isEmpty;
}
