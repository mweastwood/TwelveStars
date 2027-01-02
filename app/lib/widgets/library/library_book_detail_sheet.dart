import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/widgets/library/library_book_cover.dart';
import 'package:twelve_stars/widgets/library/library_volume_picker_sheet.dart';
import 'package:twelve_stars/widgets/reader/reader_ribbons_widget.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';

/// Modal bottom sheet that opens whenever the user taps a book spine on a shelf
/// or a cover on "On Your Desk".
///
/// Presents the illuminated cover, bibliographic details, clickable Saint bio,
/// explicit "Add to Desk / Remove from Desk" toggle with inline confirmation,
/// active bookmark ribbons, quick volume chips for series, and a primary
/// Read/Resume action.
class LibraryBookDetailSheet {
  const LibraryBookDetailSheet._();

  static Future<void> show(
    BuildContext context, {
    required LibraryBookItem bookItem,
    required bool isOnDesk,
    BookReadingPosition? readingPosition,
    List<LibraryRibbon> ribbons = const [],
    FutureOr<void> Function(bool addToDesk)? onToggleDesk,
    VoidCallback? onSwipePassages,
    required void Function(
      LibraryBookItem book, {
      String? volumeKey,
      String? assetPath,
      String? sectionId,
      int? sectionIndex,
    })
    onOpenReader,
  }) async {
    var localOnDesk = isOnDesk;
    var isTogglingDesk = false;
    var isOpeningSaint = false;
    var hasNavigated = false;
    String? deskStatusMessage;
    var deskStatusIsError = false;

    final sortedRibbons = List<LibraryRibbon>.from(ribbons)
      ..sort((a, b) => a.ribbonIndex.compareTo(b.ribbonIndex));

    String primaryButtonLabel() {
      if (bookItem.isWeb) return 'Open Web Edition';
      if (readingPosition != null) {
        if (bookItem.isSeries && readingPosition.volumeKey != null) {
          final vol = bookItem.resolveVolume(
            volumeKey: readingPosition.volumeKey,
          );
          if (vol != null) {
            return 'Resume (${vol.shortName})';
          }
        }
        return 'Resume Reading';
      }
      return 'Read Book';
    }

    void navigateToReader(
      BuildContext modalCtx, {
      String? volumeKey,
      String? assetPath,
      String? sectionId,
      int? sectionIndex,
    }) {
      if (hasNavigated || !(ModalRoute.of(modalCtx)?.isCurrent ?? false)) {
        return;
      }
      hasNavigated = true;
      Navigator.of(modalCtx).pop();
      onOpenReader(
        bookItem,
        volumeKey: volumeKey,
        assetPath: assetPath,
        sectionId: sectionId,
        sectionIndex: sectionIndex,
      );
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final theme = Theme.of(modalCtx);
            final volumes = bookItem.volumes ?? const <BaltimoreVolume>[];
            final visibleVolumes = volumes.length > 6
                ? volumes.sublist(0, 6)
                : volumes;

            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(modalCtx).size.height * 0.85,
                ),
                child: SingleChildScrollView(
                  key: const Key('library_book_detail_sheet'),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drag handle
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      // Cover + Title + Author + Metadata
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LibraryBookCover(
                            bookItem: bookItem,
                            ribbons: sortedRibbons,
                            width: 76,
                            height: 108,
                            showFooterLabel: false,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        bookItem.title,
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              height: 1.2,
                                            ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close, size: 20),
                                      tooltip: 'Close',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        if (ModalRoute.of(
                                              modalCtx,
                                            )?.isCurrent ??
                                            false) {
                                          Navigator.of(modalCtx).pop();
                                        }
                                      },
                                    ),
                                  ],
                                ),
                                if (bookItem.subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    bookItem.subtitle,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                if (bookItem.authorSaintId != null)
                                  InkWell(
                                    key: const Key('book_sheet_author_saint'),
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () async {
                                      if (isOpeningSaint ||
                                          hasNavigated ||
                                          !(ModalRoute.of(
                                                modalCtx,
                                              )?.isCurrent ??
                                              false)) {
                                        return;
                                      }
                                      isOpeningSaint = true;
                                      try {
                                        final saint =
                                            await SaintDatabase.getSaintById(
                                              bookItem.authorSaintId!,
                                            );
                                        if (!modalCtx.mounted ||
                                            hasNavigated ||
                                            !(ModalRoute.of(
                                                  modalCtx,
                                                )?.isCurrent ??
                                                false)) {
                                          return;
                                        }
                                        if (saint != null) {
                                          await SaintDetailsSheet.show(
                                            modalCtx,
                                            saint,
                                          );
                                        }
                                      } finally {
                                        isOpeningSaint = false;
                                      }
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 40,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                'By ${bookItem.author}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: theme
                                                          .colorScheme
                                                          .primary,
                                                      fontStyle:
                                                          FontStyle.italic,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      decoration: TextDecoration
                                                          .underline,
                                                      decorationColor: theme
                                                          .colorScheme
                                                          .primary
                                                          .withValues(
                                                            alpha: 0.4,
                                                          ),
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              Icons.auto_awesome,
                                              size: 13,
                                              color: theme.colorScheme.primary,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                else if (bookItem.author.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      'By ${bookItem.author}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontStyle: FontStyle.italic,
                                          ),
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    if (bookItem.era != null &&
                                        bookItem.era!.isNotEmpty)
                                      _MetaPill(
                                        label: bookItem.era!,
                                        bgColor: theme
                                            .colorScheme
                                            .primaryContainer
                                            .withValues(alpha: 0.65),
                                        fgColor: theme
                                            .colorScheme
                                            .onPrimaryContainer,
                                      ),
                                    _MetaPill(
                                      label: bookItem.category,
                                      bgColor: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      fgColor:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                    if (volumes.length > 1)
                                      _MetaPill(
                                        label: bookItem.isWeb
                                            ? '${volumes.length} Documents'
                                            : '${volumes.length} Volumes',
                                        bgColor: theme
                                            .colorScheme
                                            .tertiaryContainer
                                            .withValues(alpha: 0.65),
                                        fgColor: theme
                                            .colorScheme
                                            .onTertiaryContainer,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Primary Action + Explicit Add/Remove Desk Toggle
                      LayoutBuilder(
                        builder: (btnCtx, constraints) {
                          final textScale = MediaQuery.textScalerOf(
                            btnCtx,
                          ).scale(1.0);
                          final stackButtons =
                              constraints.maxWidth < 420 || textScale > 1.25;

                          final readButton = FilledButton.icon(
                            key: const Key('book_sheet_read_button'),
                            onPressed: () {
                              if (bookItem.isWeb &&
                                  bookItem.isSeries &&
                                  (bookItem.webUrl == null ||
                                      bookItem.webUrl!.isEmpty)) {
                                if (hasNavigated ||
                                    !(ModalRoute.of(modalCtx)?.isCurrent ??
                                        false)) {
                                  return;
                                }
                                hasNavigated = true;
                                Navigator.of(modalCtx).pop();
                                LibraryVolumePickerSheet.show(
                                  context,
                                  bookItem: bookItem,
                                  onSelectVolume: (vol) => onOpenReader(
                                    bookItem,
                                    volumeKey: vol.volumeKey,
                                    assetPath: vol.assetPath.isNotEmpty
                                        ? vol.assetPath
                                        : null,
                                  ),
                                );
                                return;
                              }
                              if (readingPosition != null && !bookItem.isWeb) {
                                String? volKey;
                                String? assetPath;
                                if (bookItem.isSeries &&
                                    readingPosition.volumeKey != null) {
                                  final vol = bookItem.resolveVolume(
                                    volumeKey: readingPosition.volumeKey,
                                  );
                                  volKey = vol?.volumeKey;
                                  assetPath = vol?.assetPath;
                                }
                                navigateToReader(
                                  modalCtx,
                                  volumeKey: volKey,
                                  assetPath: assetPath,
                                  sectionIndex: readingPosition.sectionIndex,
                                  sectionId: readingPosition.sectionId,
                                );
                              } else {
                                navigateToReader(modalCtx);
                              }
                            },
                            icon: Icon(
                              bookItem.isWeb
                                  ? Icons.open_in_new_rounded
                                  : (readingPosition != null
                                        ? Icons.play_arrow_rounded
                                        : Icons.menu_book_rounded),
                              size: 18,
                            ),
                            label: Text(
                              primaryButtonLabel(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );

                          if (onToggleDesk == null) {
                            return readButton;
                          }

                          final deskButton = OutlinedButton.icon(
                            key: const Key('book_sheet_desk_toggle'),
                            onPressed: isTogglingDesk
                                ? null
                                : () async {
                                    final nextValue = !localOnDesk;
                                    setModalState(() {
                                      isTogglingDesk = true;
                                      deskStatusMessage = null;
                                      deskStatusIsError = false;
                                    });
                                    try {
                                      await onToggleDesk(nextValue);
                                      if (modalCtx.mounted) {
                                        setModalState(() {
                                          localOnDesk = nextValue;
                                          deskStatusMessage = nextValue
                                              ? 'Added to your Reading Desk'
                                              : 'Removed from your Reading Desk';
                                          deskStatusIsError = false;
                                        });
                                      }
                                    } catch (_) {
                                      if (modalCtx.mounted) {
                                        setModalState(() {
                                          deskStatusMessage =
                                              'Could not update Reading Desk. Please try again.';
                                          deskStatusIsError = true;
                                        });
                                      }
                                    } finally {
                                      if (modalCtx.mounted) {
                                        setModalState(() {
                                          isTogglingDesk = false;
                                        });
                                      }
                                    }
                                  },
                            icon: Icon(
                              localOnDesk
                                  ? Icons.bookmark_remove_outlined
                                  : Icons.bookmark_add_outlined,
                              size: 18,
                            ),
                            label: Text(
                              localOnDesk ? 'Remove from Desk' : 'Add to Desk',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );

                          if (stackButtons) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                readButton,
                                const SizedBox(height: 8),
                                deskButton,
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(child: readButton),
                              const SizedBox(width: 10),
                              Flexible(child: deskButton),
                            ],
                          );
                        },
                      ),

                      // Visible inline feedback right inside the sheet (never obscured behind modal scrim)
                      if (deskStatusMessage != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          key: const Key('book_sheet_desk_status'),
                          children: [
                            Icon(
                              deskStatusIsError
                                  ? Icons.error_outline_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 15,
                              color: deskStatusIsError
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                deskStatusMessage!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: deskStatusIsError
                                      ? theme.colorScheme.error
                                      : theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      if (onSwipePassages != null && !bookItem.isWeb) ...[
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          key: const Key('book_sheet_swipe_passages'),
                          onPressed: () {
                            if (hasNavigated ||
                                !(ModalRoute.of(modalCtx)?.isCurrent ??
                                    false)) {
                              return;
                            }
                            hasNavigated = true;
                            Navigator.of(modalCtx).pop();
                            onSwipePassages();
                          },
                          icon: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                          ),
                          label: const Text('Swipe Passages from this Book'),
                        ),
                      ],

                      if (bookItem.description.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          bookItem.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],

                      // Active Bookmark Ribbons (tap to jump straight to ribbon)
                      if (sortedRibbons.isNotEmpty && !bookItem.isWeb) ...[
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Text(
                          'BOOKMARK RIBBONS',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: sortedRibbons.map((ribbon) {
                            final color =
                                (ribbon.ribbonIndex >= 0 &&
                                    ribbon.ribbonIndex <
                                        ReaderRibbonsBar.ribbonColors.length)
                                ? ReaderRibbonsBar.ribbonColors[ribbon
                                      .ribbonIndex]
                                : ReaderRibbonsBar.ribbonColors.first;
                            final ribbonName =
                                (ribbon.ribbonIndex >= 0 &&
                                    ribbon.ribbonIndex <
                                        ReaderRibbonsBar.ribbonNames.length)
                                ? ReaderRibbonsBar.ribbonNames[ribbon
                                      .ribbonIndex]
                                : 'Ribbon';
                            final vol = bookItem.isSeries
                                ? bookItem.resolveVolume(
                                    volumeKey: ribbon.volumeKey,
                                  )
                                : null;
                            final locationParts = <String>[
                              if (vol != null) vol.shortName,
                              if (ribbon.sectionTitle != null &&
                                  ribbon.sectionTitle!.trim().isNotEmpty)
                                ribbon.sectionTitle!.trim()
                              else
                                'Section ${ribbon.sectionIndex + 1}',
                            ];
                            return ActionChip(
                              avatar: Icon(
                                Icons.bookmark_rounded,
                                size: 16,
                                color: color,
                              ),
                              label: Text(
                                '$ribbonName: ${locationParts.join(' · ')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onPressed: () {
                                navigateToReader(
                                  modalCtx,
                                  volumeKey: vol?.volumeKey ?? ribbon.volumeKey,
                                  assetPath: vol?.assetPath,
                                  sectionIndex: ribbon.sectionIndex,
                                  sectionId: ribbon.sectionId,
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ],

                      // Volumes / Editions Picker
                      if (bookItem.isSeries && volumes.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              bookItem.isWeb ? 'DOCUMENTS' : 'VOLUMES',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            if (volumes.length > 1)
                              TextButton(
                                key: const Key('book_sheet_browse_all_volumes'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () {
                                  if (hasNavigated ||
                                      !(ModalRoute.of(modalCtx)?.isCurrent ??
                                          false)) {
                                    return;
                                  }
                                  LibraryVolumePickerSheet.show(
                                    modalCtx,
                                    bookItem: bookItem,
                                    onSelectVolume: (vol) {
                                      if (!modalCtx.mounted) return;
                                      navigateToReader(
                                        modalCtx,
                                        volumeKey: vol.volumeKey,
                                        assetPath: vol.assetPath.isNotEmpty
                                            ? vol.assetPath
                                            : null,
                                      );
                                    },
                                  );
                                },
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Browse All'),
                                    Icon(
                                      Icons.arrow_drop_down_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: visibleVolumes.map((vol) {
                            return ActionChip(
                              avatar: vol.isWeb
                                  ? Icon(
                                      Icons.language_rounded,
                                      size: 15,
                                      color: theme.colorScheme.primary,
                                    )
                                  : null,
                              label: Text(vol.shortName),
                              onPressed: () {
                                navigateToReader(
                                  modalCtx,
                                  volumeKey: vol.volumeKey,
                                  assetPath: vol.assetPath.isNotEmpty
                                      ? vol.assetPath
                                      : null,
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ],

                      if (bookItem.editionInfo != null) ...[
                        const SizedBox(height: 16),
                        _EditionColophonCard(edition: bookItem.editionInfo!),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _EditionColophonCard extends StatelessWidget {
  final LibraryEditionInfo edition;

  const _EditionColophonCard({required this.edition});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final badgeBg = edition.isOfficialWeb
        ? scheme.tertiaryContainer
        : scheme.secondaryContainer;
    final badgeFg = edition.isOfficialWeb
        ? scheme.onTertiaryContainer
        : scheme.onSecondaryContainer;

    return Container(
      key: const Key('book_sheet_edition_info'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    edition.isOfficialWeb
                        ? Icons.public_rounded
                        : Icons.history_edu_outlined,
                    size: 15,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'EDITION & SOURCE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              _MetaPill(
                label: edition.rightsStatus,
                bgColor: badgeBg,
                fgColor: badgeFg,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            edition.translation,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          if (edition.editorialNote != null &&
              edition.editorialNote!.isNotEmpty) ...[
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

class _MetaPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _MetaPill({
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
