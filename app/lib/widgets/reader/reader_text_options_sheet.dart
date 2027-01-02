import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/user_settings_model.dart';

class ReaderTextOptionsSheet extends StatefulWidget {
  final double fontSize;
  final ValueChanged<double> onFontSizeChanged;
  final double minFontSize;
  final double maxFontSize;
  final int? divisions;

  const ReaderTextOptionsSheet({
    super.key,
    required this.fontSize,
    required this.onFontSizeChanged,
    this.minFontSize = kMinReaderFontSize,
    this.maxFontSize = kMaxReaderFontSize,
    this.divisions = kReaderFontSizeDivisions,
  });

  static Future<void> show(
    BuildContext context, {
    required double fontSize,
    required ValueChanged<double> onFontSizeChanged,
    double minFontSize = kMinReaderFontSize,
    double maxFontSize = kMaxReaderFontSize,
    int? divisions = kReaderFontSizeDivisions,
  }) {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return ReaderTextOptionsSheet(
          fontSize: fontSize,
          onFontSizeChanged: onFontSizeChanged,
          minFontSize: minFontSize,
          maxFontSize: maxFontSize,
          divisions: divisions,
        );
      },
    );
  }

  @override
  State<ReaderTextOptionsSheet> createState() => _ReaderTextOptionsSheetState();
}

class _ReaderTextOptionsSheetState extends State<ReaderTextOptionsSheet> {
  late double _currentFontSize;

  @override
  void initState() {
    super.initState();
    _currentFontSize = sanitizeReaderFontSize(
      widget.fontSize,
      min: widget.minFontSize,
      max: widget.maxFontSize,
    );
  }

  @override
  void didUpdateWidget(covariant ReaderTextOptionsSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fontSize != widget.fontSize ||
        oldWidget.minFontSize != widget.minFontSize ||
        oldWidget.maxFontSize != widget.maxFontSize) {
      _currentFontSize = sanitizeReaderFontSize(
        widget.fontSize,
        min: widget.minFontSize,
        max: widget.maxFontSize,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24.0, 4.0, 24.0, 24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Reading Options',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.format_size, size: 16),
              const SizedBox(width: 8),
              Text(
                'Font Size: ${_currentFontSize.round()} pt',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          Slider(
            value: _currentFontSize,
            min: widget.minFontSize,
            max: widget.maxFontSize,
            divisions: widget.divisions,
            label: '${_currentFontSize.round()}',
            onChanged: (val) {
              setState(() {
                _currentFontSize = val;
              });
              widget.onFontSizeChanged(val);
            },
          ),
        ],
      ),
    );
  }
}
