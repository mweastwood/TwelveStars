import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/reader/library_reader_adapter.dart';
import 'package:twelve_stars/logic/reader/reader_models.dart';
import 'package:twelve_stars/widgets/reader/reader_toc_bottom_sheet.dart';

class LibraryTocDrawer extends StatelessWidget {
  final ParsedBookData book;
  final int currentSectionIndex;
  final ValueChanged<int> onSectionSelected;
  final List<LibraryRibbon>? ribbons;
  final String? volumeKey;
  final String? defaultVolumeKey;
  final bool isSeries;

  const LibraryTocDrawer({
    super.key,
    required this.book,
    required this.currentSectionIndex,
    required this.onSectionSelected,
    this.ribbons,
    this.volumeKey,
    this.defaultVolumeKey,
    this.isSeries = false,
  });

  static List<ReaderTocEntry> entriesFromBook(
    ParsedBookData book, {
    List<LibraryRibbon>? ribbons,
    String? volumeKey,
    String? defaultVolumeKey,
    bool isSeries = false,
  }) => LibraryReaderAdapter.buildTocEntries(
    book,
    ribbons: ribbons,
    volumeKey: volumeKey,
    defaultVolumeKey: defaultVolumeKey,
    isSeries: isSeries,
  );

  static Future<void> show(
    BuildContext context, {
    required ParsedBookData book,
    required int currentSectionIndex,
    required ValueChanged<int> onSectionSelected,
    List<LibraryRibbon>? ribbons,
    String? volumeKey,
    String? defaultVolumeKey,
    bool isSeries = false,
  }) {
    return ReaderTocBottomSheet.show(
      context,
      tocEntries: entriesFromBook(
        book,
        ribbons: ribbons,
        volumeKey: volumeKey,
        defaultVolumeKey: defaultVolumeKey,
        isSeries: isSeries,
      ),
      currentSectionIndex: currentSectionIndex,
      onSectionSelected: onSectionSelected,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ReaderTocBottomSheet(
      tocEntries: entriesFromBook(
        book,
        ribbons: ribbons,
        volumeKey: volumeKey,
        defaultVolumeKey: defaultVolumeKey,
        isSeries: isSeries,
      ),
      currentSectionIndex: currentSectionIndex,
      onSectionSelected: onSectionSelected,
      popOnSelect: false,
    );
  }
}
