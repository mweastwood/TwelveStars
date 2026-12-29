import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_translation_info.dart';
import 'package:twelve_stars/logic/catalog/library_catalog.dart';
import 'package:twelve_stars/logic/reader/library_models.dart';

enum _SourceFilter { all, bible, publicDomainLibrary, officialWeb }

/// Reference screen listing the exact translations, editions, and provenance
/// of every bundled Bible translation and Library work in TwelveStars.
class TextSourcesScreen extends StatefulWidget {
  const TextSourcesScreen({super.key});

  @override
  State<TextSourcesScreen> createState() => _TextSourcesScreenState();
}

class _TextSourcesScreenState extends State<TextSourcesScreen> {
  final TextEditingController _searchController = TextEditingController();
  _SourceFilter _filter = _SourceFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Token-based cross-field search so multi-word queries such as
  /// `"Josephus 1737"` or `"Augustine Pusey"` match across separate fields.
  bool _matchesQuery(Iterable<String?> fields) {
    final trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return true;
    final tokens = trimmed
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return true;
    final haystack = fields
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' ')
        .toLowerCase();
    for (final token in tokens) {
      if (!haystack.contains(token)) return false;
    }
    return true;
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _filter = _SourceFilter.all;
      _query = '';
    });
  }

  List<Widget> _buildResultEntries({
    required ThemeData theme,
    required ColorScheme scheme,
    required List<BibleTranslationInfo> filteredBibles,
    required Map<String, List<LibraryBookItem>> groupedBooks,
    required int totalFilteredBooks,
  }) {
    final entries = <Widget>[];
    if (filteredBibles.isNotEmpty) {
      entries.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _SectionHeader(
            title: 'Holy Scripture',
            count: filteredBibles.length,
            icon: Icons.auto_stories_outlined,
          ),
        ),
      );
      for (final translation in filteredBibles) {
        entries.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BibleSourceCard(translation: translation),
          ),
        );
      }
      if (totalFilteredBooks > 0) {
        entries.add(const SizedBox(height: 12));
      }
    }
    if (totalFilteredBooks > 0) {
      entries.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _SectionHeader(
            title: 'Catholic Library',
            count: totalFilteredBooks,
            icon: Icons.local_library_outlined,
          ),
        ),
      );
      for (final entry in groupedBooks.entries) {
        entries.add(
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Semantics(
              header: true,
              child: Text(
                '${entry.key.toUpperCase()} (${entry.value.length})',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.9,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
        for (final book in entry.value) {
          entries.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _LibrarySourceCard(book: book),
            ),
          );
        }
      }
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    const allBibles = BibleTranslationInfo.allTranslations;
    final allBooks = LibraryCatalog.getCatalog();
    final publicDomainBookCount = allBooks.where((b) => !b.isWeb).length;
    final officialWebBookCount = allBooks.where((b) => b.isWeb).length;

    // Apply search query first so chip counts dynamically reflect active search.
    final queryMatchedBibles = allBibles.where((t) {
      return _matchesQuery([
        t.code,
        t.name,
        t.shortName,
        t.publicationDate,
        t.publicDomainStatus,
        t.originDescription,
        t.languages.join(' '),
      ]);
    }).toList();

    final queryMatchedBooks = allBooks.where((book) {
      final edition = book.editionInfo;
      final volumes = book.volumes;
      return _matchesQuery([
        book.title,
        book.subtitle,
        book.author,
        book.category,
        book.era,
        book.description,
        edition?.translation,
        edition?.rightsStatus,
        edition?.editorialNote,
        if (volumes != null) ...volumes.map((v) => v.name),
        if (volumes != null) ...volumes.map((v) => v.shortName),
      ]);
    }).toList();

    final matchedPdCount = queryMatchedBooks.where((b) => !b.isWeb).length;
    final matchedWebCount = queryMatchedBooks.where((b) => b.isWeb).length;

    final filteredBibles =
        (_filter == _SourceFilter.all || _filter == _SourceFilter.bible)
        ? queryMatchedBibles
        : const <BibleTranslationInfo>[];

    final filteredBooks = _filter == _SourceFilter.bible
        ? const <LibraryBookItem>[]
        : queryMatchedBooks.where((book) {
            if (_filter == _SourceFilter.publicDomainLibrary && book.isWeb) {
              return false;
            }
            if (_filter == _SourceFilter.officialWeb && !book.isWeb) {
              return false;
            }
            return true;
          }).toList();

    // Preserve catalog category order while grouping filtered library works.
    final groupedBooks = <String, List<LibraryBookItem>>{};
    for (final book in filteredBooks) {
      groupedBooks
          .putIfAbsent(book.category, () => <LibraryBookItem>[])
          .add(book);
    }

    final resultEntries = _buildResultEntries(
      theme: theme,
      scheme: scheme,
      filteredBibles: filteredBibles,
      groupedBooks: groupedBooks,
      totalFilteredBooks: filteredBooks.length,
    );
    final hasResults = resultEntries.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Text Sources & Translations')),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          key: const Key('text_sources_list'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _EditorialProvenanceCard(
                      bibleCount: allBibles.length,
                      publicDomainCount: publicDomainBookCount,
                      officialWebCount: officialWebBookCount,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('text_sources_search_field'),
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Filter by title, translator, or source...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                key: const Key('text_sources_search_clear'),
                                icon: const Icon(Icons.close_rounded),
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: scheme.surfaceContainerLow,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: scheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: scheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          key: const Key('text_sources_filter_all'),
                          label: Text(
                            'All (${queryMatchedBibles.length + queryMatchedBooks.length})',
                          ),
                          selected: _filter == _SourceFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _SourceFilter.all),
                        ),
                        ChoiceChip(
                          key: const Key('text_sources_filter_bible'),
                          label: Text('Bible (${queryMatchedBibles.length})'),
                          selected: _filter == _SourceFilter.bible,
                          onSelected: (selected) => setState(
                            () => _filter = selected
                                ? _SourceFilter.bible
                                : _SourceFilter.all,
                          ),
                        ),
                        ChoiceChip(
                          key: const Key('text_sources_filter_pd'),
                          label: Text('Public Domain ($matchedPdCount)'),
                          selected:
                              _filter == _SourceFilter.publicDomainLibrary,
                          onSelected: (selected) => setState(
                            () => _filter = selected
                                ? _SourceFilter.publicDomainLibrary
                                : _SourceFilter.all,
                          ),
                        ),
                        ChoiceChip(
                          key: const Key('text_sources_filter_web'),
                          label: Text('Official Web ($matchedWebCount)'),
                          selected: _filter == _SourceFilter.officialWeb,
                          onSelected: (selected) => setState(
                            () => _filter = selected
                                ? _SourceFilter.officialWeb
                                : _SourceFilter.all,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!hasResults)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverToBoxAdapter(
                  child: _EmptySourcesState(onReset: _resetFilters),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList.builder(
                  itemCount: resultEntries.length,
                  itemBuilder: (context, index) => resultEntries[index],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EditorialProvenanceCard extends StatelessWidget {
  final int bibleCount;
  final int publicDomainCount;
  final int officialWebCount;

  const _EditorialProvenanceCard({
    required this.bibleCount,
    required this.publicDomainCount,
    required this.officialWebCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      key: const Key('text_sources_editorial_note'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Public Domain & Official Archives',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'All offline Scripture and Library volumes use public-domain editions formatted for mobile reading. Inline scholarly footnote markers are omitted for clarity, while Scripture references remain linked.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Modern Magisterial texts and the Dead Sea Scrolls open directly from their official institutional archives (Vatican.va, USCCB, and the Israel Antiquities Authority). Historical public-domain texts are gratefully drawn from open digitization archives including the Christian Classics Ethereal Library (CCEL) and public historical collections.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _SummaryPill(
                label: '$bibleCount Bible Editions',
                bgColor: scheme.primaryContainer,
                fgColor: scheme.onPrimaryContainer,
              ),
              _SummaryPill(
                label: '$publicDomainCount Public Domain Works',
                bgColor: scheme.secondaryContainer,
                fgColor: scheme.onSecondaryContainer,
              ),
              _SummaryPill(
                label: '$officialWebCount Official Web Archives',
                bgColor: scheme.tertiaryContainer,
                fgColor: scheme.onTertiaryContainer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      header: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                    ),
                  ),
                  TextSpan(
                    text: ' ($count)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BibleSourceCard extends StatelessWidget {
  final BibleTranslationInfo translation;

  const _BibleSourceCard({required this.translation});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      key: Key('text_source_bible_${translation.code}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                translation.name,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              _SummaryPill(
                label: translation.code,
                bgColor: scheme.surfaceContainerHighest,
                fgColor: scheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _SummaryPill(
                label: translation.publicDomainStatus,
                bgColor: scheme.secondaryContainer,
                fgColor: scheme.onSecondaryContainer,
              ),
              Text(
                '${translation.languages.join(', ')} · ${translation.publicationDate}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            translation.originDescription,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _LibrarySourceCard extends StatelessWidget {
  final LibraryBookItem book;

  const _LibrarySourceCard({required this.book});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final edition = book.editionInfo;
    final isOfficialWeb = edition?.isOfficialWeb ?? book.isWeb;
    final rightsStatus =
        edition?.rightsStatus ??
        (book.isWeb ? 'Official Web Edition' : 'Public Domain');
    final translation = edition?.translation ?? book.subtitle;

    return Container(
      key: Key('text_source_book_${book.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            book.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (book.author.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              book.author,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _SummaryPill(
                label: rightsStatus,
                bgColor: isOfficialWeb
                    ? scheme.tertiaryContainer
                    : scheme.secondaryContainer,
                fgColor: isOfficialWeb
                    ? scheme.onTertiaryContainer
                    : scheme.onSecondaryContainer,
              ),
              if (book.volumes != null && book.volumes!.length > 1)
                _SummaryPill(
                  label: book.isWeb
                      ? '${book.volumes!.length} Documents'
                      : '${book.volumes!.length} Volumes',
                  bgColor: scheme.surfaceContainerHighest,
                  fgColor: scheme.onSurfaceVariant,
                ),
            ],
          ),
          if (translation.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              translation,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ],
          if (edition?.editorialNote != null &&
              edition!.editorialNote!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              edition.editorialNote!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _SummaryPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fgColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptySourcesState extends StatelessWidget {
  final VoidCallback onReset;

  const _EmptySourcesState({required this.onReset});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      key: const Key('text_sources_empty_state'),
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 40,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            'No matching translations or sources',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Try searching for an author, translator, book title, or archive.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            key: const Key('text_sources_reset_filters'),
            onPressed: onReset,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reset filters'),
          ),
        ],
      ),
    );
  }
}
