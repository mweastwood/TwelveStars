/// Centralized codec for constructing and parsing reader content and annotation
/// node identifiers across Scripture (Bible/Missal) and Library documents.
class ReaderNodeId {
  const ReaderNodeId._();

  /// Formats a canonical Bible verse node ID (`'<bookNumber>_<chapter>_<verseNumber>'`).
  static String bibleVerse(int bookNumber, int chapter, int verseNumber) =>
      '${bookNumber}_${chapter}_$verseNumber';

  /// Extracts the trailing 1-based verse number from a Bible [nodeId],
  /// returning [fallback] if parsing fails.
  static int parseBibleVerseNumber(String nodeId, {int fallback = 1}) {
    if (nodeId.isEmpty) return fallback;
    final lastPart = nodeId.split('_').last;
    return int.tryParse(lastPart) ?? fallback;
  }

  /// Formats a canonical Library item node ID
  /// (`'[<volumeKey>:]<sectionId>_<itemIndex>[.<subIndex>]'`).
  ///
  /// When [subIndex] is `null` or `0`, the suffix is omitted so IDs remain
  /// byte-for-byte identical to legacy item-level bookmarks and comments.
  static String libraryItem({
    required String sectionId,
    required int itemIndex,
    int? subIndex,
    String? volumeKey,
  }) {
    final prefix = (volumeKey != null && volumeKey.isNotEmpty)
        ? '$volumeKey:'
        : '';
    final subSuffix = (subIndex != null && subIndex > 0) ? '.$subIndex' : '';
    return '$prefix${sectionId}_$itemIndex$subSuffix';
  }

  static final RegExp _questionSuffixRegex = RegExp(r'_q(\d+)$');

  /// Parses a non-negative `<itemIndex>` or `<itemIndex>.<subIndex>` token.
  static (int? itemIndex, int? subIndex) _parseIndexToken(String token) {
    final dotIdx = token.indexOf('.');
    if (dotIdx > 0) {
      final item = int.tryParse(token.substring(0, dotIdx));
      final sub = int.tryParse(token.substring(dotIdx + 1));
      if (item != null && item >= 0 && sub != null && sub >= 0) {
        return (item, sub);
      }
      return (null, null);
    }
    final item = int.tryParse(token);
    if (item != null && item >= 0) {
      return (item, null);
    }
    return (null, null);
  }

  /// Parses a Library bookmark or comment [nodeId] into its full
  /// `(volumeKey, itemIndex, subIndex, questionNumber)` coordinates.
  static ({
    String? volumeKey,
    int? itemIndex,
    int? subIndex,
    int? questionNumber,
  })
  parseLibraryFull(String nodeId) {
    String? volumeKey;
    String rest = nodeId;
    if (rest.contains(':')) {
      final parts = rest.split(':');
      volumeKey = parts.first;
      rest = parts.sublist(1).join(':');
    }

    int? itemIndex;
    int? subIndex;
    int? questionNumber;

    final qMatch = _questionSuffixRegex.firstMatch(rest);
    if (qMatch != null) {
      questionNumber = int.tryParse(qMatch.group(1)!);
    } else if (rest.contains('_')) {
      final lastUnderscore = rest.lastIndexOf('_');
      final lastPart = rest.substring(lastUnderscore + 1);
      final (parsedItem, parsedSub) = _parseIndexToken(lastPart);
      itemIndex = parsedItem;
      subIndex = parsedSub;
      if (itemIndex == null &&
          !lastPart.startsWith('-') &&
          rest.contains('-')) {
        final (hyphenItem, hyphenSub) = _parseIndexToken(rest.split('-').last);
        itemIndex = hyphenItem;
        subIndex = hyphenSub;
      }
    } else if (rest.contains('-')) {
      final lastPart = rest.split('-').last;
      final (parsedItem, parsedSub) = _parseIndexToken(lastPart);
      itemIndex = parsedItem;
      subIndex = parsedSub;
    }

    return (
      volumeKey: volumeKey,
      itemIndex: itemIndex,
      subIndex: subIndex,
      questionNumber: questionNumber,
    );
  }

  /// Parses a Library bookmark or comment [nodeId] into its constituent
  /// `(volumeKey, itemIndex, questionNumber)` components.
  ///
  /// Supports canonical underscore-delimited (`sec_1_0` and `sec_1_0.2`),
  /// legacy hyphen-delimited (`sec_1-0`) item indices, question suffixes
  /// (`lesson_01_q42`), and volume prefixes (`no2:lesson_03_q15`).
  static (String? volumeKey, int? itemIndex, int? questionNumber) parseLibrary(
    String nodeId,
  ) {
    final parsed = parseLibraryFull(nodeId);
    return (parsed.volumeKey, parsed.itemIndex, parsed.questionNumber);
  }

  /// Extracts the `sectionId` portion from a Library bookmark or comment [nodeId],
  /// or returns `null` if it cannot be determined.
  static String? parseLibrarySectionId(String nodeId) {
    if (nodeId.isEmpty) return null;
    String rest = nodeId;
    if (rest.contains(':')) {
      rest = rest.split(':').sublist(1).join(':');
    }
    final qMatch = _questionSuffixRegex.firstMatch(rest);
    if (qMatch != null) {
      return qMatch.start > 0 ? rest.substring(0, qMatch.start) : null;
    }
    if (rest.contains('_')) {
      final lastUnderscore = rest.lastIndexOf('_');
      final afterUnderscore = rest.substring(lastUnderscore + 1);
      final (parsedItem, _) = _parseIndexToken(afterUnderscore);
      if (parsedItem != null) {
        return lastUnderscore > 0 ? rest.substring(0, lastUnderscore) : null;
      }
      if (afterUnderscore.startsWith('-')) {
        return null;
      }
    }
    if (rest.contains('-')) {
      final lastHyphen = rest.lastIndexOf('-');
      final (parsedItem, _) = _parseIndexToken(rest.substring(lastHyphen + 1));
      if (parsedItem != null) {
        return lastHyphen > 0 ? rest.substring(0, lastHyphen) : null;
      }
    }
    return null;
  }
}
