import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/rosary_helper.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/widgets/easter_eggs/easter_egg_dialog.dart';
import 'package:twelve_stars/widgets/prayer_card.dart';
import 'package:twelve_stars/widgets/rosary_bead_chain.dart';
import 'package:twelve_stars/widgets/rosary_mystery_card.dart';

class RosaryScreen extends StatefulWidget {
  final List<Prayer>? prayers;
  final PrayerLanguage primaryLanguage;
  final PrayerLanguage? compareLanguage;
  final DateTime? initialDate;
  final bool? hapticsEnabled;
  final double? fontSize;

  const RosaryScreen({
    super.key,
    this.prayers,
    required this.primaryLanguage,
    this.compareLanguage,
    this.initialDate,
    this.hapticsEnabled,
    this.fontSize,
  });

  @override
  State<RosaryScreen> createState() => _RosaryScreenState();
}

class _RosaryScreenState extends State<RosaryScreen>
    with UserSettingsStateMixin<RosaryScreen> {
  late RosaryMysteryType _mysteryType;
  int _currentStep = 0;
  late List<RosaryStep> _steps;
  final Map<String, int> _preferredVersions = {};
  bool _hapticsEnabled = true;
  late double _fontSize;
  bool _isFinishDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _hapticsEnabled = widget.hapticsEnabled ?? currentSettings.hapticsEnabled;
    _fontSize = sanitizeReaderFontSize(
      widget.fontSize ?? currentSettings.fontSize,
    );
    if (widget.hapticsEnabled == null || widget.fontSize == null) {
      _loadUserSettings();
    }
    _mysteryType = RosaryHelper.getMysteryForDay(
      widget.initialDate ?? TimeHelper.now(),
    );
    _generateSteps();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void didUpdateWidget(RosaryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hapticsEnabled != oldWidget.hapticsEnabled ||
        widget.fontSize != oldWidget.fontSize) {
      _hapticsEnabled = widget.hapticsEnabled ?? currentSettings.hapticsEnabled;
      _fontSize = sanitizeReaderFontSize(
        widget.fontSize ?? currentSettings.fontSize,
      );
    }
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final haptics = widget.hapticsEnabled ?? settings.hapticsEnabled;
    final nextFontSize = sanitizeReaderFontSize(
      widget.fontSize ?? settings.fontSize,
    );
    if (haptics != _hapticsEnabled || nextFontSize != _fontSize) {
      setState(() {
        _hapticsEnabled = haptics;
        _fontSize = nextFontSize;
      });
    }
  }

  Future<void> _loadUserSettings() async {
    final settings = await ensureUserSettingsLoaded();
    if (mounted) {
      final haptics = widget.hapticsEnabled ?? settings.hapticsEnabled;
      final nextFontSize = sanitizeReaderFontSize(
        widget.fontSize ?? settings.fontSize,
      );
      if (haptics != _hapticsEnabled || nextFontSize != _fontSize) {
        setState(() {
          _hapticsEnabled = haptics;
          _fontSize = nextFontSize;
        });
      }
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted ||
        _isFinishDialogOpen ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.audioVolumeUp) {
        _nextStep();
        return true;
      } else if (event.logicalKey == LogicalKeyboardKey.audioVolumeDown) {
        _prevStep();
        return true;
      }
    }
    return false;
  }

  void _generateSteps() {
    _steps = RosaryHelper.generateSteps(_mysteryType);
  }

  void _triggerStepHaptic(int targetStepIndex) {
    if (!_hapticsEnabled) return;
    if (targetStepIndex < 0 || targetStepIndex >= _steps.length) return;
    final step = _steps[targetStepIndex];
    if (step.prayerId == 'hail_mary' || step.beadType == RosaryBeadType.small) {
      HapticFeedback.selectionClick();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _changeMysteryType(RosaryMysteryType? type) {
    if (type == null || type == _mysteryType) return;
    if (_hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _mysteryType = type;
      _generateSteps();
      _currentStep = 0;
    });
  }

  void _nextStep() {
    if (_currentStep < _steps.length - 1) {
      _triggerStepHaptic(_currentStep + 1);
      setState(() {
        _currentStep++;
      });
    } else {
      _showFinishDialog();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _triggerStepHaptic(_currentStep - 1);
      setState(() {
        _currentStep--;
      });
    }
  }

  void _resetRosary() {
    if (_hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _currentStep = 0;
    });
  }

  Future<void> _showFinishDialog() async {
    if (_isFinishDialogOpen) return;
    _isFinishDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (context) {
          final theme = Theme.of(context);
          return AlertDialog(
            icon: Icon(
              Icons.check_circle_outline,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            title: const Text('Rosary Completed'),
            content: const Text(
              'May the peace of the Lord be with you. You have completed the Rosary.',
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _resetRosary();
                },
                child: const Text('Amen'),
              ),
            ],
          );
        },
      );
    } finally {
      _isFinishDialogOpen = false;
    }
  }

  Prayer? _findPrayer(String prayerId) {
    if (widget.prayers == null) return null;
    for (final p in widget.prayers!) {
      if (p.prayerId == prayerId) return p;
    }
    return null;
  }

  Widget _buildStepPrayerCard(Prayer prayer, String prayerId) {
    final settings = UserSettingsController.instance.value;
    final prefKey = UserSettings.prayerVersionKey(
      prayerId,
      widget.primaryLanguage,
    );
    final initialVersion =
        _preferredVersions[prefKey] ??
        settings.getPrayerVersionIndex(prayerId, widget.primaryLanguage);

    return PrayerCard(
      key: ValueKey('${prayerId}_$_currentStep'),
      prayer: prayer,
      selectedLanguage: widget.primaryLanguage,
      compareLanguage: widget.compareLanguage,
      initialVersionIndex: initialVersion,
      fontSize: _fontSize,
      onVersionChanged: (newIndex) async {
        setState(() {
          _preferredVersions[prefKey] = newIndex;
        });
        await UserSettingsController.instance.savePrayerVersionIndex(
          prayerId,
          widget.primaryLanguage,
          newIndex,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeStep = _steps[_currentStep];

    final prayer1 = _findPrayer(activeStep.prayerId);
    final prayer2 = activeStep.secondaryPrayerId != null
        ? _findPrayer(activeStep.secondaryPrayerId!)
        : null;
    final prayer3 = activeStep.tertiaryPrayerId != null
        ? _findPrayer(activeStep.tertiaryPrayerId!)
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Rosary')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double maxHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 600.0;

          return SizedBox(
            height: maxHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Bead rail on the left
                RosaryBeadChain(
                  steps: _steps,
                  currentStep: _currentStep,
                  onStepSelected: (index) {
                    if (index != _currentStep) {
                      _triggerStepHaptic(index);
                      setState(() {
                        _currentStep = index;
                      });
                    }
                  },
                  onBeadLongPress: () {
                    EasterEggDialog.trigger(
                      context,
                      EasterEggCatalog.byId(EasterEggId.crownOfRoses),
                    );
                  },
                ),
                // Main content area on the right
                Expanded(
                  child: Column(
                    children: [
                      // Mystery selector at the top
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<RosaryMysteryType>(
                                initialValue: _mysteryType,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Select Mysteries',
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: RosaryMysteryType.values.map((type) {
                                  return DropdownMenuItem(
                                    value: type,
                                    child: Text('${type.name} (${type.days})'),
                                  );
                                }).toList(),
                                onChanged: _changeMysteryType,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Scrollable content & Floating Bottom controls
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  16.0,
                                  8.0,
                                  16.0,
                                  80.0,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Active Mystery Card
                                    if (activeStep.mystery != null) ...[
                                      RosaryMysteryCard(
                                        mystery: activeStep.mystery!,
                                        mysteryType: _mysteryType,
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                    // Prayer Card 1
                                    if (prayer1 != null) ...[
                                      _buildStepPrayerCard(
                                        prayer1,
                                        activeStep.prayerId,
                                      ),
                                    ] else ...[
                                      Card(
                                        child: Padding(
                                          padding: const EdgeInsets.all(24.0),
                                          child: Center(
                                            child: Text(
                                              'Prayer "${activeStep.prayerId}" not found in database.',
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    color:
                                                        theme.colorScheme.error,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    // Prayer Card 2 (if Fatima / Final Prayer is also present in step)
                                    if (prayer2 != null) ...[
                                      const SizedBox(height: 8),
                                      _buildStepPrayerCard(
                                        prayer2,
                                        activeStep.secondaryPrayerId!,
                                      ),
                                    ],
                                    // Prayer Card 3 (if Sign of the Cross closing prayer is also present in step)
                                    if (prayer3 != null) ...[
                                      const SizedBox(height: 8),
                                      _buildStepPrayerCard(
                                        prayer3,
                                        activeStep.tertiaryPrayerId!,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            // Floating Bottom controls
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: SafeArea(
                                top: false,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                    vertical: 12.0,
                                  ),
                                  child: Row(
                                    children: [
                                      Tooltip(
                                        message: 'Reset Rosary',
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            shape: const CircleBorder(),
                                            padding: const EdgeInsets.all(12),
                                          ),
                                          onPressed: _resetRosary,
                                          child: const Icon(Icons.replay),
                                        ),
                                      ),
                                      const Spacer(),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          disabledBackgroundColor:
                                              Color.alphaBlend(
                                                theme.colorScheme.onSurface
                                                    .withValues(alpha: 0.12),
                                                theme.colorScheme.surface,
                                              ),
                                          disabledForegroundColor:
                                              Color.alphaBlend(
                                                theme.colorScheme.onSurface
                                                    .withValues(alpha: 0.38),
                                                theme.colorScheme.surface,
                                              ),
                                        ),
                                        icon: const Icon(Icons.arrow_back),
                                        label: const Text('Back'),
                                        onPressed: _currentStep > 0
                                            ? _prevStep
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      FilledButton.icon(
                                        icon: Icon(
                                          _currentStep == _steps.length - 1
                                              ? Icons.check
                                              : Icons.arrow_forward,
                                        ),
                                        label: Text(
                                          _currentStep == _steps.length - 1
                                              ? 'Finish'
                                              : 'Next',
                                        ),
                                        onPressed: _nextStep,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
