class TocEntry {
  final String id;
  final String title;

  TocEntry({required this.id, required this.title});

  factory TocEntry.fromJson(Map<String, dynamic> json) {
    return TocEntry(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
    );
  }
}

class ContentItem {
  final String type; // 'qa', 'text', or 'heading'
  final int? questionNumber;
  final int? articleNumber;
  final int? crossRefQNum;
  final String? question;
  final String? answer;
  final String? explanation;
  final String? text;

  ContentItem({
    required this.type,
    this.questionNumber,
    this.articleNumber,
    this.crossRefQNum,
    this.question,
    this.answer,
    this.explanation,
    this.text,
  });

  factory ContentItem.fromJson(Map<String, dynamic> json) {
    return ContentItem(
      type: json['type'] as String? ?? 'text',
      questionNumber: json['questionNumber'] as int?,
      articleNumber: json['articleNumber'] as int?,
      crossRefQNum: json['crossRefQNum'] as int?,
      question: json['question'] as String?,
      answer: json['answer'] as String?,
      explanation: json['explanation'] as String?,
      text: json['text'] as String?,
    );
  }
}

class BookSection {
  final String id;
  final String title;
  final String subtitle;
  final List<ContentItem> content;

  BookSection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.content,
  });

  factory BookSection.fromJson(Map<String, dynamic> json) {
    final rawList = json['content'] as List<dynamic>? ?? [];
    return BookSection(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      content: rawList
          .map((c) => ContentItem.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ParsedBookData {
  final String bookId;
  final String title;
  final String subtitle;
  final String author;
  final String verseSystem;
  final List<TocEntry> toc;
  final List<BookSection> sections;

  ParsedBookData({
    required this.bookId,
    required this.title,
    required this.subtitle,
    required this.author,
    this.verseSystem = 'vulgate',
    required this.toc,
    required this.sections,
  });

  factory ParsedBookData.fromJson(Map<String, dynamic> json) {
    final rawToc = json['toc'] as List<dynamic>? ?? [];
    final rawSec = json['sections'] as List<dynamic>? ?? [];
    return ParsedBookData(
      bookId: json['bookId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      author: json['author'] as String? ?? '',
      verseSystem: json['verseSystem'] as String? ?? 'vulgate',
      toc: rawToc
          .map((t) => TocEntry.fromJson(t as Map<String, dynamic>))
          .toList(),
      sections: rawSec
          .map((s) => BookSection.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BaltimoreVolume {
  final String volumeKey;
  final String name;
  final String shortName;
  final String description;
  final String assetPath;
  final String? webUrl;

  const BaltimoreVolume({
    required this.volumeKey,
    required this.name,
    required this.shortName,
    required this.description,
    this.assetPath = '',
    this.webUrl,
  });

  bool get isWeb => webUrl != null && webUrl!.isNotEmpty;
}

enum LibraryRightsType { publicDomain, officialWebEdition }

/// Structured bibliographic translation, edition, and provenance metadata for a
/// [LibraryBookItem].
class LibraryEditionInfo {
  /// Human-readable translation or edition credit
  /// (e.g., `'Trans. William Whiston (1737)'`).
  final String translation;

  /// Concise copyright or institutional provenance label
  /// (e.g., `'Public Domain'`, `'Public Domain (US)'`,
  /// `'Official Web Edition (Vatican.va)'`).
  final String rightsStatus;

  /// Categorized provenance type used for filtering and badges.
  final LibraryRightsType rightsType;

  /// Optional book-specific editorial or provenance note.
  final String? editorialNote;

  const LibraryEditionInfo({
    required this.translation,
    required this.rightsStatus,
    this.rightsType = LibraryRightsType.publicDomain,
    this.editorialNote,
  });

  bool get isPublicDomain => rightsType == LibraryRightsType.publicDomain;
  bool get isOfficialWeb => rightsType == LibraryRightsType.officialWebEdition;
}

class LibraryBookItem {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String author;
  final String? authorSaintId;
  final String description;
  final String? era;
  final String? defaultAssetPath;
  final List<BaltimoreVolume>? volumes;
  final String verseSystem;
  final String? webUrl;
  final LibraryEditionInfo? editionInfo;

  const LibraryBookItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.author,
    this.authorSaintId,
    required this.description,
    this.era,
    this.defaultAssetPath,
    this.volumes,
    this.verseSystem = 'vulgate',
    this.webUrl,
    this.editionInfo,
  });

  bool get isWeb =>
      (webUrl != null && webUrl!.isNotEmpty) ||
      (volumes != null &&
          volumes!.isNotEmpty &&
          volumes!.every((v) => v.isWeb));

  bool get isSeries => volumes != null && volumes!.isNotEmpty;

  /// Resolves the official web URL and display title for a web-backed book or
  /// volume.
  ///
  /// Resolution priority:
  /// 1. Explicitly requested volume's [BaltimoreVolume.webUrl] (if web-backed).
  /// 2. Book-level [webUrl] (if set).
  /// 3. First web-backed volume's URL when [isWeb] and [isSeries] (e.g. a
  ///    collection of official documents without a single landing page).
  ({String url, String title, String? volumeKey})? resolveWebTarget({
    String? volumeKey,
    String? assetPath,
  }) {
    if (isSeries) {
      final selectedVol = resolveVolume(
        volumeKey: volumeKey,
        assetPath: assetPath,
        fallbackToFirst: false,
      );
      if (selectedVol != null && selectedVol.isWeb) {
        return (
          url: selectedVol.webUrl!,
          title: selectedVol.name,
          volumeKey: selectedVol.volumeKey,
        );
      }
    }
    if (webUrl != null && webUrl!.isNotEmpty) {
      return (url: webUrl!, title: title, volumeKey: null);
    }
    if (isSeries && isWeb && volumes != null) {
      for (final v in volumes!) {
        if (v.isWeb) {
          return (url: v.webUrl!, title: v.name, volumeKey: v.volumeKey);
        }
      }
    }
    return null;
  }

  List<String> get allAssetPaths {
    if (isSeries && volumes != null) {
      return volumes!
          .map((v) => v.assetPath)
          .where((p) => p.isNotEmpty)
          .toList();
    } else if (defaultAssetPath != null && defaultAssetPath!.isNotEmpty) {
      return [defaultAssetPath!];
    }
    return const [];
  }

  static String assetStem(String path) {
    final slash = path.lastIndexOf('/');
    final fileName = slash >= 0 ? path.substring(slash + 1) : path;
    if (fileName.endsWith('.json.gz')) {
      return fileName.substring(0, fileName.length - 8);
    }
    return fileName.endsWith('.json')
        ? fileName.substring(0, fileName.length - 5)
        : fileName;
  }

  static bool matchesAssetExact(String candidatePath, String query) {
    if (candidatePath.isEmpty || query.isEmpty) return false;
    if (candidatePath == query ||
        candidatePath.endsWith('/$query') ||
        candidatePath.endsWith('/$query.json') ||
        candidatePath.endsWith('/$query.json.gz')) {
      return true;
    }
    return assetStem(candidatePath) == assetStem(query);
  }

  static bool matchesAssetBoundarySubstring(
    String candidatePath,
    String query,
  ) {
    if (candidatePath.isEmpty || query.isEmpty) return false;
    int start = 0;
    while (true) {
      final idx = candidatePath.indexOf(query, start);
      if (idx < 0) return false;
      final afterIdx = idx + query.length;
      final followedByDigit =
          afterIdx < candidatePath.length &&
          candidatePath.codeUnitAt(afterIdx) >= 0x30 &&
          candidatePath.codeUnitAt(afterIdx) <= 0x39;
      if (!followedByDigit) {
        return true;
      }
      start = idx + 1;
    }
  }

  /// Resolves a [BaltimoreVolume] for a series book by [volumeKey] or [assetPath].
  ///
  /// When [fallbackToFirst] is `true`, returns `volumes!.first` if no specific
  /// volume matches.
  BaltimoreVolume? resolveVolume({
    String? volumeKey,
    String? assetPath,
    bool fallbackToFirst = true,
  }) {
    if (!isSeries || volumes == null || volumes!.isEmpty) {
      return null;
    }
    if (volumeKey != null && volumeKey.isNotEmpty) {
      for (final v in volumes!) {
        if (v.volumeKey == volumeKey) return v;
      }
    }
    if (assetPath != null && assetPath.isNotEmpty) {
      for (final v in volumes!) {
        if (v.assetPath.isNotEmpty &&
            matchesAssetExact(v.assetPath, assetPath)) {
          return v;
        }
      }
      for (final v in volumes!) {
        if (v.assetPath.isNotEmpty &&
            matchesAssetBoundarySubstring(v.assetPath, assetPath)) {
          return v;
        }
      }
    }
    return fallbackToFirst ? volumes!.first : null;
  }
}

/// Represents a resolved [LibraryBookItem] and optional [BaltimoreVolume]
/// target within the library catalog.
class ResolvedLibraryTarget {
  final LibraryBookItem book;
  final BaltimoreVolume? volume;
  final String? volumeKey;
  final String? assetPath;
  final String? webUrl;

  const ResolvedLibraryTarget({
    required this.book,
    this.volume,
    this.volumeKey,
    this.assetPath,
    this.webUrl,
  });

  bool get isWeb => webUrl != null && webUrl!.isNotEmpty;
}

class BookSearchResult {
  final String bookTitle;
  final String sectionId;
  final String sectionTitle;
  final String matchedSnippet;
  final String? bookId;
  final String? volumeKey;
  final String? assetPath;
  final int? itemIndex;
  final int? subIndex;
  final int? questionNumber;

  BookSearchResult({
    required this.bookTitle,
    required this.sectionId,
    required this.sectionTitle,
    required this.matchedSnippet,
    this.bookId,
    this.volumeKey,
    this.assetPath,
    this.itemIndex,
    this.subIndex,
    this.questionNumber,
  });
}
