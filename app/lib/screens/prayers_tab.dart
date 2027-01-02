import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/widgets/prayer_card.dart';
import 'package:twelve_stars/widgets/scripture_footer_quote.dart';
import 'package:twelve_stars/widgets/two_column_sliver_list.dart';

/// Displays the searchable list or widescreen 2-column grid of Catholic prayers
/// in the Prayers tab of [HomeScreen].
class PrayersTab extends StatelessWidget {
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  final List<Prayer>? prayers;
  final PrayerLanguage primaryLanguage;
  final PrayerLanguage? compareLanguage;
  final UserSettings? settings;
  final double fontSize;
  final String searchQuery;
  final VoidCallback onClearSearch;
  final String? focusedPrayerId;
  final VoidCallback? onClearFocusedPrayer;
  final ScrollController scrollController;
  final Animation<double> languageSelectorAnimation;
  final double topSpacerHeight;
  final bool isWide;

  const PrayersTab({
    super.key,
    required this.prayers,
    required this.primaryLanguage,
    required this.compareLanguage,
    required this.settings,
    required this.fontSize,
    required this.searchQuery,
    required this.onClearSearch,
    this.focusedPrayerId,
    this.onClearFocusedPrayer,
    required this.scrollController,
    required this.languageSelectorAnimation,
    this.topSpacerHeight = 92.0,
    required this.isWide,
  });

  Widget _buildPrayerCard(Prayer prayer) {
    final initialVersion =
        settings?.getPrayerVersionIndex(prayer.prayerId, primaryLanguage) ?? 0;

    return RepaintBoundary(
      child: PrayerCard(
        key: ValueKey(prayer.prayerId),
        prayer: prayer,
        selectedLanguage: primaryLanguage,
        compareLanguage: compareLanguage,
        initialVersionIndex: initialVersion,
        fontSize: fontSize,
        onVersionChanged: (newIndex) async {
          await UserSettingsController.instance.savePrayerVersionIndex(
            prayer.prayerId,
            primaryLanguage,
            newIndex,
          );
        },
      ),
    );
  }

  Widget _buildFooterQuote() {
    return const ScriptureFooterQuote(
      quote:
          '“A great sign appeared in heaven: a woman clothed with the sun, with the moon under her feet, and on her head a crown of twelve stars.”',
      attribution: '— Revelation 12:1',
    );
  }

  @override
  Widget build(BuildContext context) {
    final allPrayers = prayers;
    if (allPrayers == null || allPrayers.isEmpty) {
      return const AppEmptyState(
        icon: Icons.volunteer_activism_outlined,
        title: 'No prayers found.',
      );
    }

    final theme = Theme.of(context);
    final query = searchQuery.trim().toLowerCase();
    final queryWords = query.isEmpty
        ? const <String>[]
        : query.split(_whitespaceRegex).where((w) => w.isNotEmpty).toList();

    final filteredPrayers = allPrayers.where((prayer) {
      if (focusedPrayerId != null && focusedPrayerId!.isNotEmpty) {
        return prayer.prayerId == focusedPrayerId;
      }
      if (prayer.category == 'liturgy') return false;
      final transList = prayer.translations[primaryLanguage];
      if (transList == null || transList.isEmpty) return false;
      if (queryWords.isEmpty) return true;

      final compareList =
          (compareLanguage != null && compareLanguage != primaryLanguage)
          ? (prayer.translations[compareLanguage!] ??
                const <PrayerTranslation>[])
          : const <PrayerTranslation>[];
      final defaultTitle = prayer.defaultTitle.toLowerCase();

      bool matchesTranslation(PrayerTranslation trans, String word) {
        return trans.title.toLowerCase().contains(word) ||
            trans.subtitle.toLowerCase().contains(word) ||
            trans.text.toLowerCase().contains(word);
      }

      return queryWords.every((word) {
        return defaultTitle.contains(word) ||
            transList.any((t) => matchesTranslation(t, word)) ||
            compareList.any((t) => matchesTranslation(t, word));
      });
    }).toList();

    if (focusedPrayerId != null &&
        focusedPrayerId!.isNotEmpty &&
        filteredPrayers.isNotEmpty) {
      return ListView(
        controller: scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        children: [
          SizeTransition(
            sizeFactor: languageSelectorAnimation,
            alignment: Alignment.topCenter,
            child: SizedBox(height: topSpacerHeight),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                ActionChip(
                  key: const Key('prayers_show_all_chip'),
                  avatar: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('Show all prayers'),
                  onPressed: onClearFocusedPrayer ?? onClearSearch,
                ),
              ],
            ),
          ),
          for (final prayer in filteredPrayers) _buildPrayerCard(prayer),
        ],
      );
    }

    if (filteredPrayers.isEmpty) {
      return ListView(
        controller: scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        children: [
          SizeTransition(
            sizeFactor: languageSelectorAnimation,
            alignment: Alignment.topCenter,
            child: SizedBox(height: topSpacerHeight),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 48),
                Text(
                  'No prayers matching "$searchQuery"',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onClearSearch,
                  child: const Text('Clear search'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (isWide) {
      return CustomScrollView(
        controller: scrollController,
        scrollCacheExtent: const ScrollCacheExtent.pixels(10000.0),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                top: 12.0,
              ),
              child: SizeTransition(
                sizeFactor: languageSelectorAnimation,
                alignment: Alignment.topCenter,
                child: SizedBox(height: topSpacerHeight),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            sliver: TwoColumnSliverList(
              itemCount: filteredPrayers.length,
              itemBuilder: (context, index) =>
                  _buildPrayerCard(filteredPrayers[index]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                bottom: 12.0,
              ),
              child: _buildFooterQuote(),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      controller: scrollController,
      scrollCacheExtent: const ScrollCacheExtent.pixels(10000.0),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      itemCount: filteredPrayers.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return SizeTransition(
            sizeFactor: languageSelectorAnimation,
            alignment: Alignment.topCenter,
            child: SizedBox(height: topSpacerHeight),
          );
        }
        if (index == filteredPrayers.length + 1) {
          return _buildFooterQuote();
        }

        final prayer = filteredPrayers[index - 1];
        return _buildPrayerCard(prayer);
      },
    );
  }
}
