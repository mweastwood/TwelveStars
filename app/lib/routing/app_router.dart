import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/lectionary_resolver.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/reader/reader_node_id.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/thematic_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/bible_passage_screen.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import 'package:twelve_stars/screens/focused_prayer_screen.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/missal_day_screen.dart';
import 'package:twelve_stars/screens/novena_detail_screen.dart';
import 'package:twelve_stars/screens/novenas_screen.dart';
import 'package:twelve_stars/screens/rosary_screen.dart';
import 'package:twelve_stars/screens/saints_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/screens/text_sources_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';

/// Canonical URL paths and builders for Twelve Stars.
class AppRoutes {
  static const String root = '/';
  static const String missal = '/missal';
  static const String missalView = '/missal/view';
  static const String prayers = '/prayers';
  static const String prayerView = '/prayers/view';
  static const String rosary = '/prayers/rosary';
  static const String novenas = '/prayers/novenas';
  static const String bible = '/bible';
  static const String bibleRead = '/bible/read';
  static const String notes = '/notes';
  static const String bibleNotes = '/bible/notes';
  static const String library = '/library';
  static const String libraryBook = '/library/book';
  static const String libraryThemes = '/library/themes';
  static const String libraryWeb = '/library/web';
  static const String search = '/search';
  static const String saints = '/saints';
  static const String examination = '/examination';
  static const String discernment = '/discernment';
  static const String confirmationAlias = '/confirmation';
  static const String settings = '/settings';
  static const String textSources = '/settings/sources';

  static String novenaDetailPath(String novenaId) =>
      '$novenas/${Uri.encodeComponent(novenaId)}';

  static String novenaDayPath(String novenaId, int day) =>
      '${novenaDetailPath(novenaId)}/day/$day';

  static String tabPath(int index) {
    switch (index) {
      case 0:
        return missal;
      case 1:
        return prayers;
      case 2:
        return bible;
      case 3:
        return library;
      default:
        return missal;
    }
  }

  static int tabIndexForPath(String path) {
    if (path.startsWith(prayers)) return 1;
    if (path.startsWith(bible)) return 2;
    if (path.startsWith(library)) return 3;
    return 0;
  }

  static String _formatDateSegment(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String missalPath({DateTime? date}) {
    if (date == null) return missal;
    return '$missal?date=${_formatDateSegment(date)}';
  }

  static String missalViewPath(DateTime date) {
    return '$missalView/${_formatDateSegment(date)}';
  }

  static String prayerViewPath(String prayerId) {
    return '$prayerView/${Uri.encodeComponent(prayerId)}';
  }

  static String _buildBibleLocation(
    String prefix, {
    required String bookSlug,
    required int chapter,
    int? verse,
    int? endVerse,
  }) {
    final base = '$prefix/${Uri.encodeComponent(bookSlug)}/$chapter';
    if (verse != null) {
      if (endVerse != null && endVerse > verse) {
        return '$base?v=$verse&end=$endVerse';
      }
      return '$base?v=$verse';
    }
    return base;
  }

  static String biblePath({
    String? bookSlug,
    int? chapter,
    int? verse,
    int? endVerse,
  }) {
    if (bookSlug == null || chapter == null) return bible;
    return _buildBibleLocation(
      bible,
      bookSlug: bookSlug,
      chapter: chapter,
      verse: verse,
      endVerse: endVerse,
    );
  }

  static String bibleReadPath({
    required String bookSlug,
    required int chapter,
    int? verse,
    int? endVerse,
  }) {
    return _buildBibleLocation(
      bibleRead,
      bookSlug: bookSlug,
      chapter: chapter,
      verse: verse,
      endVerse: endVerse,
    );
  }

  static String libraryBookPath(
    String bookId, {
    String? volumeKey,
    String? sectionId,
    int? questionNumber,
    int? itemIndex,
    int? subIndex,
  }) {
    final encodedId = Uri.encodeComponent(bookId);
    final path = (volumeKey != null && volumeKey.isNotEmpty)
        ? '$libraryBook/$encodedId/${Uri.encodeComponent(volumeKey)}'
        : '$libraryBook/$encodedId';
    final query = <String, String>{};
    if (sectionId != null && sectionId.isNotEmpty) {
      query['section'] = sectionId;
    }
    if (questionNumber != null) {
      query['q'] = questionNumber.toString();
    }
    if (itemIndex != null) {
      query['item'] = itemIndex.toString();
    }
    if (subIndex != null && subIndex >= 0) {
      query['sub'] = subIndex.toString();
    }
    if (query.isEmpty) return path;
    return Uri(path: path, queryParameters: query).toString();
  }

  static String libraryThemePath(String themeId) {
    return '$libraryThemes/${Uri.encodeComponent(themeId)}';
  }

  static String libraryWebPath(String url, {String? title, String? paragraph}) {
    final query = <String, String>{'url': url};
    if (title != null && title.isNotEmpty) {
      query['title'] = title;
    }
    if (paragraph != null && paragraph.isNotEmpty) {
      query['paragraph'] = paragraph;
    }
    return Uri(path: libraryWeb, queryParameters: query).toString();
  }

  static String searchPath({
    String? query,
    SearchCorpus? corpus,
    String? bookId,
    String? bookTitle,
  }) {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (corpus != null) {
      params['corpus'] = corpus.dbValue;
    }
    if (bookId != null && bookId.isNotEmpty) {
      params['bookId'] = bookId;
    }
    if (bookTitle != null && bookTitle.isNotEmpty) {
      params['bookTitle'] = bookTitle;
    }
    if (params.isEmpty) return search;
    return Uri(path: search, queryParameters: params).toString();
  }

  static String bookSlug(BibleBook book) {
    return book.bookName.toLowerCase().replaceAll(RegExp(r'\s+'), '-');
  }

  static BibleBook? findBibleBook(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final asInt = int.tryParse(normalized);
    for (final book in catholicBooks) {
      if (asInt != null && book.bookNumber == asInt) return book;
      if (book.abbrev.toLowerCase() == normalized) return book;
      if (bookSlug(book) == normalized) return book;
      if (book.bookName.toLowerCase() == normalized) return book;
    }
    return null;
  }

  static BibleDeepLinkTarget? bibleTargetForLink(BiblePassageLink link) {
    final book = findBibleBook(link.bookName);
    if (book == null || link.chapter < 1 || link.chapter > book.chaptersCount) {
      return null;
    }
    final endVerse =
        (link.endVerse != null && link.endVerse! >= link.startVerse)
        ? link.endVerse
        : null;
    return BibleDeepLinkTarget(
      book: book,
      chapter: link.chapter,
      verse: link.startVerse,
      endVerse: endVerse,
    );
  }

  /// Resolves a [BiblePassageLink] to its canonical `/bible/...` route path, or
  /// `null` if the book name or chapter is invalid.
  static String? biblePathForLink(BiblePassageLink link) {
    final target = bibleTargetForLink(link);
    if (target == null) return null;
    return biblePath(
      bookSlug: bookSlug(target.book),
      chapter: target.chapter,
      verse: target.verse,
      endVerse: target.endVerse,
    );
  }

  /// Resolves a [BiblePassageLink] to a pushable `/bible/read/...` path, or
  /// `null` if the book name or chapter is invalid.
  static String? bibleReadPathForLink(BiblePassageLink link) {
    final target = bibleTargetForLink(link);
    if (target == null) return null;
    return bibleReadPath(
      bookSlug: bookSlug(target.book),
      chapter: target.chapter,
      verse: target.verse,
      endVerse: target.endVerse,
    );
  }

  /// Opens [link] on a pushable [BiblePassageScreen] (using [onOpenBibleLink]
  /// if provided) so pressing Back returns cleanly to the calling screen.
  static void openBiblePassageLink(
    BuildContext context,
    BiblePassageLink link, {
    void Function(BiblePassageLink link)? onOpenBibleLink,
  }) {
    if (onOpenBibleLink != null) {
      onOpenBibleLink(link);
      return;
    }
    final target = bibleTargetForLink(link);
    if (target == null) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        bibleReadPath(
          bookSlug: bookSlug(target.book),
          chapter: target.chapter,
          verse: target.verse,
          endVerse: target.endVerse,
        ),
      );
      return;
    }
    final navigator = Navigator.maybeOf(context);
    if (navigator != null) {
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => BiblePassageScreen(target: target),
        ),
      );
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text('Open ${link.citation} in the Bible tab'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  static String biblePathForFavorite(FavoritePassage fav) {
    final book = catholicBooksByNumber[fav.bookNumber];
    if (book == null || fav.chapter < 1 || fav.chapter > book.chaptersCount) {
      return bible;
    }
    return biblePath(
      bookSlug: bookSlug(book),
      chapter: fav.chapter,
      verse: fav.startVerse,
      endVerse: fav.endVerse,
    );
  }

  static String? bibleReadPathForFavorite(FavoritePassage fav) {
    final book = catholicBooksByNumber[fav.bookNumber];
    if (book == null || fav.chapter < 1 || fav.chapter > book.chaptersCount) {
      return null;
    }
    return bibleReadPath(
      bookSlug: bookSlug(book),
      chapter: fav.chapter,
      verse: fav.startVerse,
      endVerse: fav.endVerse,
    );
  }

  static String biblePathForComment(UserComment comment) {
    final book =
        catholicBooksByAbbrev[comment.documentId.toUpperCase()] ??
        findBibleBook(comment.documentId);
    if (book == null ||
        comment.sectionIndex < 1 ||
        comment.sectionIndex > book.chaptersCount) {
      return bible;
    }
    final verse = ReaderNodeId.parseBibleVerseNumber(comment.nodeId);
    return biblePath(
      bookSlug: bookSlug(book),
      chapter: comment.sectionIndex,
      verse: verse,
    );
  }

  static String? bibleReadPathForComment(UserComment comment) {
    final book =
        catholicBooksByAbbrev[comment.documentId.toUpperCase()] ??
        findBibleBook(comment.documentId);
    if (book == null ||
        comment.sectionIndex < 1 ||
        comment.sectionIndex > book.chaptersCount) {
      return null;
    }
    final verse = ReaderNodeId.parseBibleVerseNumber(comment.nodeId);
    return bibleReadPath(
      bookSlug: bookSlug(book),
      chapter: comment.sectionIndex,
      verse: verse,
    );
  }

  static BibleDeepLinkTarget? bibleTargetForReading(LectionaryReading reading) {
    final target = resolveReadingBibleTarget(
      bookNumber: reading.bookNumber,
      defaultChapter: reading.chapter,
      defaultVerseRange: reading.verseRange,
      citation: reading.citation,
    );
    final book = catholicBooksByNumber[target.bookNumber];
    if (book == null ||
        target.chapter < 1 ||
        target.chapter > book.chaptersCount) {
      return null;
    }
    return BibleDeepLinkTarget(
      book: book,
      chapter: target.chapter,
      verse: target.startVerse,
      endVerse: target.endVerse,
    );
  }

  static String? biblePathForReading(LectionaryReading reading) {
    final target = bibleTargetForReading(reading);
    if (target == null) return null;
    return biblePath(
      bookSlug: bookSlug(target.book),
      chapter: target.chapter,
      verse: target.verse,
      endVerse: target.endVerse,
    );
  }

  static DateTime? parseDateQuery(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw.trim());
    if (match == null) return null;
    final y = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final d = int.tryParse(match.group(3)!);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, m, d);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }
}

/// Optional route extras passed during in-app navigation to preserve
/// already-loaded state while still keeping clean shareable URLs.
class RosaryRouteExtra {
  final List<Prayer>? prayers;
  final PrayerLanguage primaryLanguage;
  final PrayerLanguage? compareLanguage;
  final DateTime? initialDate;
  final bool? hapticsEnabled;
  final double fontSize;

  const RosaryRouteExtra({
    this.prayers,
    required this.primaryLanguage,
    this.compareLanguage,
    this.initialDate,
    this.hapticsEnabled,
    this.fontSize = kDefaultReaderFontSize,
  });
}

class ThematicBrowserRouteExtra {
  final ThematicPassage? initialPassage;
  final List<ThematicPassage>? curatedPassages;
  final bool curatedPassagesOnly;
  final String? customStreamTitle;
  final void Function(BiblePassageLink link)? onOpenBibleLink;

  const ThematicBrowserRouteExtra({
    this.initialPassage,
    this.curatedPassages,
    this.curatedPassagesOnly = false,
    this.customStreamTitle,
    this.onOpenBibleLink,
  });
}

class LibraryReaderRouteExtra {
  final LibraryBookItem bookItem;
  final String? initialAssetPath;
  final String? initialVolumeKey;
  final String? initialSectionId;
  final int? initialSectionIndex;
  final int? initialQuestionNumber;
  final int? initialItemIndex;
  final int? initialSubIndex;
  final String? initialHighlightText;
  final String? navigationSessionId;
  final VoidCallback? onFavoriteSaved;

  const LibraryReaderRouteExtra({
    required this.bookItem,
    this.initialAssetPath,
    this.initialVolumeKey,
    this.initialSectionId,
    this.initialSectionIndex,
    this.initialQuestionNumber,
    this.initialItemIndex,
    this.initialSubIndex,
    this.initialHighlightText,
    this.navigationSessionId,
    this.onFavoriteSaved,
  });
}

class BibleNotesRouteExtra {
  final NotesCorpus? initialCorpus;
  final ValueChanged<FavoritePassage>? onSelectFavorite;
  final ValueChanged<UserComment>? onSelectComment;
  final LibraryAnnotationSelectCallback? onSelectLibraryAnnotation;
  final VoidCallback? onFavoritesOrCommentsChanged;
  final BibleBook? currentBook;
  final int? currentChapter;
  final List<LibraryBookItem>? libraryCatalog;
  final String? currentLibraryBookId;

  const BibleNotesRouteExtra({
    this.initialCorpus,
    this.onSelectFavorite,
    this.onSelectComment,
    this.onSelectLibraryAnnotation,
    this.onFavoritesOrCommentsChanged,
    this.currentBook,
    this.currentChapter,
    this.libraryCatalog,
    this.currentLibraryBookId,
  });
}

class BibleDeepLinkTarget {
  final BibleBook book;
  final int chapter;
  final int? verse;
  final int? endVerse;

  const BibleDeepLinkTarget({
    required this.book,
    required this.chapter,
    this.verse,
    this.endVerse,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BibleDeepLinkTarget &&
          book.bookNumber == other.book.bookNumber &&
          chapter == other.chapter &&
          verse == other.verse &&
          endVerse == other.endVerse;

  @override
  int get hashCode => Object.hash(book.bookNumber, chapter, verse, endVerse);
}

BibleDeepLinkTarget? _parseBibleDeepLinkTarget(GoRouterState state) {
  final bookParam = state.pathParameters['book'];
  final chapterParam = state.pathParameters['chapter'];
  if (bookParam == null || chapterParam == null) return null;
  final book = AppRoutes.findBibleBook(bookParam);
  final chapter = int.tryParse(chapterParam);
  if (book == null ||
      chapter == null ||
      chapter < 1 ||
      chapter > book.chaptersCount) {
    return null;
  }
  final verse = int.tryParse(state.uri.queryParameters['v'] ?? '');
  final rawEndVerse = int.tryParse(state.uri.queryParameters['end'] ?? '');
  final endVerse =
      (verse != null && rawEndVerse != null && rawEndVerse >= verse)
      ? rawEndVerse
      : null;
  return BibleDeepLinkTarget(
    book: book,
    chapter: chapter,
    verse: verse,
    endVerse: endVerse,
  );
}

GoRouter createAppRouter({
  String? initialLocation,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: initialLocation ?? AppRoutes.missal,
    routes: [
      GoRoute(
        path: AppRoutes.root,
        redirect: (context, state) => AppRoutes.missal,
      ),
      ShellRoute(
        builder: (context, state, child) {
          final path = state.uri.path;
          final tabIndex = AppRoutes.tabIndexForPath(path);
          final initialDate = path.startsWith(AppRoutes.missal)
              ? AppRoutes.parseDateQuery(state.uri.queryParameters['date'])
              : null;

          final bibleTarget = path.startsWith(AppRoutes.bible)
              ? _parseBibleDeepLinkTarget(state)
              : null;

          final prayerIdParam = tabIndex == 1
              ? state.uri.queryParameters['id']?.trim()
              : null;

          return Stack(
            fit: StackFit.expand,
            children: [
              Offstage(child: ExcludeFocus(child: child)),
              HomeScreen(
                selectedTab: tabIndex,
                initialDate: initialDate,
                initialBibleTarget: bibleTarget,
                initialPrayerId:
                    (prayerIdParam != null && prayerIdParam.isNotEmpty)
                    ? prayerIdParam
                    : null,
              ),
            ],
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.missal,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SizedBox.shrink()),
          ),
          GoRoute(
            path: AppRoutes.prayers,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SizedBox.shrink()),
          ),
          GoRoute(
            path: AppRoutes.bible,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SizedBox.shrink()),
          ),
          GoRoute(
            path: '${AppRoutes.bible}/:book/:chapter',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SizedBox.shrink()),
          ),
          GoRoute(
            path: AppRoutes.library,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SizedBox.shrink()),
          ),
        ],
      ),
      GoRoute(
        path: '${AppRoutes.bibleRead}/:book/:chapter',
        redirect: (context, state) =>
            _parseBibleDeepLinkTarget(state) == null ? AppRoutes.bible : null,
        builder: (context, state) {
          final target = _parseBibleDeepLinkTarget(state)!;
          return BiblePassageScreen(target: target);
        },
      ),
      GoRoute(
        path: '${AppRoutes.prayerView}/:prayerId',
        redirect: (context, state) {
          final id = state.pathParameters['prayerId']?.trim() ?? '';
          return id.isEmpty ? AppRoutes.prayers : null;
        },
        builder: (context, state) {
          final prayerId = state.pathParameters['prayerId']!.trim();
          return FocusedPrayerScreen(
            key: ValueKey(prayerId),
            prayerId: prayerId,
          );
        },
      ),
      GoRoute(
        path: '${AppRoutes.missalView}/:date',
        redirect: (context, state) {
          final parsed = AppRoutes.parseDateQuery(state.pathParameters['date']);
          return parsed == null ? AppRoutes.missal : null;
        },
        builder: (context, state) {
          final date = AppRoutes.parseDateQuery(state.pathParameters['date'])!;
          return MissalDayScreen(
            key: ValueKey(state.pathParameters['date']),
            date: date,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.rosary,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is RosaryRouteExtra) {
            return RosaryScreen(
              prayers: extra.prayers,
              primaryLanguage: extra.primaryLanguage,
              compareLanguage: extra.compareLanguage,
              initialDate: extra.initialDate,
              hapticsEnabled: extra.hapticsEnabled,
              fontSize: extra.fontSize,
            );
          }
          final settings = UserSettingsController.instance.value;
          return RosaryScreen(
            primaryLanguage: settings.primaryLanguage,
            compareLanguage: settings.compareLanguage,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.novenas,
        builder: (context, state) => const NovenasScreen(),
        routes: [
          GoRoute(
            path: ':novenaId',
            builder: (context, state) {
              final extra = state.extra;
              final novenaId = state.pathParameters['novenaId'];
              return NovenaDetailScreen(
                key: novenaId != null ? ValueKey(novenaId) : null,
                novena: extra is Novena ? extra : null,
                novenaId: novenaId,
              );
            },
            routes: [
              GoRoute(
                path: 'day/:day',
                redirect: (context, state) {
                  final novenaId = state.pathParameters['novenaId'] ?? '';
                  final day = int.tryParse(state.pathParameters['day'] ?? '');
                  if (novenaId.isEmpty) return AppRoutes.novenas;
                  if (day == null || day < 1 || day > 9) {
                    return AppRoutes.novenaDetailPath(novenaId);
                  }
                  return null;
                },
                builder: (context, state) {
                  final extra = state.extra;
                  final novenaId = state.pathParameters['novenaId']!;
                  final day = int.parse(state.pathParameters['day']!);
                  return NovenaWebDayScreen(
                    key: ValueKey('$novenaId|$day'),
                    novena: extra is Novena ? extra : null,
                    novenaId: novenaId,
                    day: day,
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) =>
            _buildSearchScreenFromState(context, state),
      ),
      GoRoute(
        path: AppRoutes.notes,
        builder: (context, state) => _buildNotesScreenFromState(context, state),
      ),
      GoRoute(
        path: AppRoutes.bibleNotes,
        builder: (context, state) => _buildNotesScreenFromState(context, state),
      ),
      GoRoute(
        path: '${AppRoutes.libraryBook}/:bookId',
        redirect: _redirectLibraryBook,
        builder: (context, state) => _buildLibraryReaderFromState(state),
      ),
      GoRoute(
        path: '${AppRoutes.libraryBook}/:bookId/:volumeKey',
        redirect: _redirectLibraryBook,
        builder: (context, state) => _buildLibraryReaderFromState(state),
      ),
      GoRoute(
        path: AppRoutes.libraryThemes,
        redirect: (context, state) => AppRoutes.libraryThemePath('all'),
      ),
      GoRoute(
        path: '${AppRoutes.libraryThemes}/:themeId',
        builder: (context, state) {
          final themeId = state.pathParameters['themeId'];
          final extra = state.extra;
          final browserExtra = extra is ThematicBrowserRouteExtra
              ? extra
              : null;
          return ThematicQuoteBrowserScreen(
            key: ValueKey(
              '${browserExtra?.curatedPassagesOnly ?? false}|${browserExtra?.customStreamTitle ?? ''}',
            ),
            initialThemeId: themeId,
            initialPassage: browserExtra?.initialPassage,
            curatedPassages: browserExtra?.curatedPassages,
            curatedPassagesOnly: browserExtra?.curatedPassagesOnly ?? false,
            customStreamTitle: browserExtra?.customStreamTitle,
            onOpenBibleLink: browserExtra?.onOpenBibleLink,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.libraryWeb,
        redirect: (context, state) {
          final rawUrl = state.uri.queryParameters['url']?.trim() ?? '';
          if (rawUrl.isEmpty) return AppRoutes.library;
          final parsed = Uri.tryParse(rawUrl);
          if (parsed == null ||
              !parsed.hasScheme ||
              (parsed.scheme != 'http' && parsed.scheme != 'https') ||
              parsed.host.isEmpty) {
            return AppRoutes.library;
          }
          return null;
        },
        builder: (context, state) {
          final url = state.uri.queryParameters['url']!.trim();
          final title = state.uri.queryParameters['title'] ?? 'Resource';
          final paragraph = state.uri.queryParameters['paragraph']?.trim();
          final normalizedPara = (paragraph != null && paragraph.isNotEmpty)
              ? paragraph
              : null;
          return WebsiteViewerScreen(
            key: ValueKey('$url|${normalizedPara ?? ''}'),
            title: title,
            url: url,
            scrollToParagraph: normalizedPara,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.saints,
        builder: (context, state) => const SaintsScreen(),
      ),
      GoRoute(
        path: AppRoutes.examination,
        builder: (context, state) => const ExaminationOfConscienceScreen(),
      ),
      GoRoute(
        path: AppRoutes.discernment,
        builder: (context, state) => const ConfirmationDiscernmentScreen(),
      ),
      GoRoute(
        path: AppRoutes.confirmationAlias,
        redirect: (context, state) => AppRoutes.discernment,
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.textSources,
        builder: (context, state) => const TextSourcesScreen(),
      ),
    ],
    onException: (context, state, router) => router.go(AppRoutes.missal),
  );
}

String? _redirectLibraryBook(BuildContext context, GoRouterState state) {
  if (state.extra is LibraryReaderRouteExtra) return null;

  final bookId = state.pathParameters['bookId'] ?? '';
  final volumeKey = state.pathParameters['volumeKey'];
  final target = LibraryDatabase.resolveTarget(
    bookId: bookId,
    volumeKey: volumeKey,
  );
  final bookItem = target?.book ?? LibraryDatabase.findBookById(bookId);
  if (bookItem == null) {
    return AppRoutes.library;
  }
  final webTarget = bookItem.resolveWebTarget(volumeKey: volumeKey);
  if (webTarget != null) {
    return AppRoutes.libraryWebPath(webTarget.url, title: webTarget.title);
  }
  final volumes = bookItem.volumes;
  final resolvedVolumeKey =
      target?.volumeKey ??
      ((volumes != null && volumes.isNotEmpty)
          ? volumes.first.volumeKey
          : null);
  if (bookItem.isSeries &&
      (volumeKey == null || volumeKey.isEmpty) &&
      resolvedVolumeKey != null &&
      resolvedVolumeKey.isNotEmpty) {
    return AppRoutes.libraryBookPath(
      bookId,
      volumeKey: resolvedVolumeKey,
      sectionId: state.uri.queryParameters['section'],
      questionNumber: int.tryParse(state.uri.queryParameters['q'] ?? ''),
      itemIndex: int.tryParse(state.uri.queryParameters['item'] ?? ''),
      subIndex: int.tryParse(state.uri.queryParameters['sub'] ?? ''),
    );
  }
  return null;
}

Widget _buildLibraryReaderFromState(GoRouterState state) {
  final extra = state.extra;
  if (extra is LibraryReaderRouteExtra) {
    final webTarget = extra.bookItem.resolveWebTarget(
      volumeKey: extra.initialVolumeKey,
      assetPath: extra.initialAssetPath,
    );
    if (webTarget != null) {
      return WebsiteViewerScreen(
        key: ValueKey(webTarget.url),
        title: webTarget.title,
        url: webTarget.url,
      );
    }
    return LibraryReaderScreen(
      bookItem: extra.bookItem,
      initialAssetPath: extra.initialAssetPath,
      initialVolumeKey: extra.initialVolumeKey,
      initialSectionId: extra.initialSectionId,
      initialSectionIndex: extra.initialSectionIndex,
      initialQuestionNumber: extra.initialQuestionNumber,
      initialItemIndex: extra.initialItemIndex,
      initialSubIndex: extra.initialSubIndex,
      initialHighlightText: extra.initialHighlightText,
      navigationSessionId: extra.navigationSessionId,
      onFavoriteSaved: extra.onFavoriteSaved,
    );
  }

  final bookId = state.pathParameters['bookId'] ?? '';
  final volumeKey = state.pathParameters['volumeKey'];
  final sectionId = state.uri.queryParameters['section'];
  final questionNumber = int.tryParse(state.uri.queryParameters['q'] ?? '');
  final itemIndex = int.tryParse(state.uri.queryParameters['item'] ?? '');
  final subIndex = int.tryParse(state.uri.queryParameters['sub'] ?? '');

  final target = LibraryDatabase.resolveTarget(
    bookId: bookId,
    volumeKey: volumeKey,
  );

  final bookItem = target?.book ?? LibraryDatabase.findBookById(bookId);
  if (bookItem == null) {
    return const HomeScreen(selectedTab: 3);
  }
  final webTarget = bookItem.resolveWebTarget(volumeKey: volumeKey);
  if (webTarget != null) {
    return WebsiteViewerScreen(
      key: ValueKey(webTarget.url),
      title: webTarget.title,
      url: webTarget.url,
    );
  }

  return LibraryReaderScreen(
    bookItem: bookItem,
    initialAssetPath: target?.assetPath,
    initialVolumeKey: target?.volumeKey ?? volumeKey,
    initialSectionId: sectionId,
    initialQuestionNumber: questionNumber,
    initialItemIndex: itemIndex,
    initialSubIndex: subIndex,
  );
}

Widget _buildNotesScreenFromState(BuildContext context, GoRouterState state) {
  final extra = state.extra;
  final tabParam = state.uri.queryParameters['tab']?.toLowerCase();
  final NotesCorpus? queryCorpus = switch (tabParam) {
    'library' => NotesCorpus.library,
    'bible' => NotesCorpus.bible,
    _ =>
      state.matchedLocation == AppRoutes.bibleNotes ? NotesCorpus.bible : null,
  };

  if (extra is BibleNotesRouteExtra) {
    return BibleNotesScreen(
      initialCorpus: extra.initialCorpus,
      currentBook: extra.currentBook,
      currentChapter: extra.currentChapter,
      libraryCatalog: extra.libraryCatalog,
      currentLibraryBookId: extra.currentLibraryBookId,
      onSelectFavorite: extra.onSelectFavorite,
      onSelectComment: extra.onSelectComment,
      onSelectLibraryAnnotation: extra.onSelectLibraryAnnotation,
      onFavoritesOrCommentsChanged: extra.onFavoritesOrCommentsChanged,
    );
  }

  return BibleNotesScreen(initialCorpus: queryCorpus);
}

class SearchRouteExtra {
  final String? initialQuery;
  final SearchCorpus? initialCorpus;
  final String? bookIdFilter;
  final String? bookTitleFilter;
  final SearchBibleSelectCallback? onSelectBibleResult;
  final SearchLibrarySelectCallback? onSelectLibraryResult;
  final SearchPrayerSelectCallback? onSelectPrayerResult;

  const SearchRouteExtra({
    this.initialQuery,
    this.initialCorpus,
    this.bookIdFilter,
    this.bookTitleFilter,
    this.onSelectBibleResult,
    this.onSelectLibraryResult,
    this.onSelectPrayerResult,
  });
}

Widget _buildSearchScreenFromState(BuildContext context, GoRouterState state) {
  final extra = state.extra;
  if (extra is SearchRouteExtra) {
    return SearchScreen(
      initialQuery: extra.initialQuery,
      initialCorpus: extra.initialCorpus,
      bookIdFilter: extra.bookIdFilter,
      bookTitleFilter: extra.bookTitleFilter,
      onSelectBibleResult: extra.onSelectBibleResult,
      onSelectLibraryResult: extra.onSelectLibraryResult,
      onSelectPrayerResult: extra.onSelectPrayerResult,
    );
  }

  final q = state.uri.queryParameters['q'];
  final corpus = SearchCorpus.fromDbValue(
    state.uri.queryParameters['corpus']?.toLowerCase(),
  );
  final bookId = state.uri.queryParameters['bookId'];
  final bookTitle =
      state.uri.queryParameters['bookTitle'] ??
      (bookId != null ? LibraryDatabase.findBookById(bookId)?.title : null);

  return SearchScreen(
    initialQuery: q,
    initialCorpus: corpus,
    bookIdFilter: bookId,
    bookTitleFilter: bookTitle,
  );
}
