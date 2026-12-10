import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/bible_numbering_mapper.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/widgets/reader/reader_ribbons_widget.dart';

export 'reader_ribbons_widget.dart';

class BibleRibbonsWidget extends StatelessWidget {
  final List<BibleRibbonBookmark>? bookmarks;
  final void Function(int ribbonIndex, BibleRibbonBookmark? bookmark)
  onRibbonTap;
  final void Function(int ribbonIndex) onRibbonLongPress;
  final BibleNumberingSystem? numberingSystem;

  static const List<Color> ribbonColors = ReaderRibbonsBar.ribbonColors;
  static const List<String> ribbonNames = ReaderRibbonsBar.ribbonNames;

  const BibleRibbonsWidget({
    super.key,
    this.bookmarks,
    required this.onRibbonTap,
    required this.onRibbonLongPress,
    this.numberingSystem,
  });

  BibleRibbonBookmark? _bookmarkFor(int index) {
    if (bookmarks == null) return null;
    for (final b in bookmarks!) {
      if (b.ribbonIndex == index) return b;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveNumberingSystem =
        numberingSystem ??
        UserSettingsController.instance.value.bibleNumberingSystem;

    final resolvedBookmarks = List<BibleRibbonBookmark?>.generate(
      ribbonColors.length,
      _bookmarkFor,
    );

    final slots = List<ReaderRibbonSlot>.generate(ribbonColors.length, (index) {
      final bookmark = resolvedBookmarks[index];
      final String tooltipMessage;
      if (bookmark != null) {
        final book =
            catholicBooksByNumber[bookmark.bookNumber] ?? catholicBooks.first;
        final chapterRef = BibleVerseResolver.formatChapterReference(
          bookNumber: book.bookNumber,
          bookName: book.bookName,
          chapter: bookmark.chapter,
          numberingSystem: effectiveNumberingSystem,
        );
        tooltipMessage = '${ribbonNames[index]}: $chapterRef';
      } else {
        tooltipMessage = 'Ribbon ${index + 1}: Unassigned (Long press to set)';
      }
      return ReaderRibbonSlot(
        isAssigned: bookmark != null,
        tooltipMessage: tooltipMessage,
      );
    });

    return ReaderRibbonsBar(
      slots: slots,
      keyPrefix: 'bible_ribbon',
      onRibbonTap: (index) => onRibbonTap(index, resolvedBookmarks[index]),
      onRibbonLongPress: onRibbonLongPress,
    );
  }
}

class BiblePageRibbon extends StatelessWidget {
  final int ribbonIndex;

  const BiblePageRibbon({super.key, required this.ribbonIndex});

  @override
  Widget build(BuildContext context) {
    return ReaderPageRibbon(
      ribbonIndex: ribbonIndex,
      shapeKey: Key('bible_page_ribbon_$ribbonIndex'),
    );
  }
}

class BiblePageRibbonsWidget extends StatelessWidget {
  final List<BibleRibbonBookmark>? bookmarks;
  final int bookNumber;
  final int chapter;
  final double top;
  final double bottom;
  final double left;
  final double width;

  static const List<Color> ribbonColors = ReaderRibbonsBar.ribbonColors;

  const BiblePageRibbonsWidget({
    super.key,
    this.bookmarks,
    required this.bookNumber,
    required this.chapter,
    this.top = 0.0,
    this.bottom = 0.0,
    this.left = 4.0,
    this.width = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    int? matchingRibbonIndex;
    if (bookmarks != null && bookmarks!.isNotEmpty) {
      for (final b in bookmarks!) {
        if (b.bookNumber == bookNumber && b.chapter == chapter) {
          matchingRibbonIndex = b.ribbonIndex;
          break;
        }
      }
    }

    return ReaderPageRibbonOverlay(
      activeRibbonIndex: matchingRibbonIndex,
      ribbonBuilder: (index) => BiblePageRibbon(ribbonIndex: index),
      top: top,
      bottom: bottom,
      start: left,
      width: width,
    );
  }
}
