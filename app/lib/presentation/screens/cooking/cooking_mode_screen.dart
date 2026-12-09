import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/ads/ad_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/unit_display.dart';
import '../../../data/services/voice_service.dart';
import '../../../domain/entities/recipe.dart';
import '../../../domain/services/timer_detector.dart';
import '../../../domain/services/voice_command_parser.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_chips.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

class CookingModeScreen extends ConsumerStatefulWidget {
  final String recipeId;

  const CookingModeScreen({super.key, required this.recipeId});

  @override
  ConsumerState<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends ConsumerState<CookingModeScreen> {
  final PageController _pageController = PageController();
  final Set<int> _checkedIngredients = {};
  final VoiceInput _voiceInput = VoiceInput();
  final VoiceOutput _voiceOutput = VoiceOutput();
  final TimerDetector _timerDetector = TimerDetector();
  final VoiceCommandParser _commandParser = VoiceCommandParser();
  int _index = 0;
  bool _autoRead = false;
  bool _handsFree = false;
  bool _voiceBusy = false;
  bool _finished = false;
  Recipe? _voiceRecipe;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _voiceInput.cancel();
    _voiceOutput.stop();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipe = ref.watch(recipeByIdProvider(widget.recipeId));
    return Theme(
      data: AppTheme.dark(),
      child: Builder(builder: (context) => _buildContent(context, recipe)),
    );
  }

  Widget _buildContent(BuildContext context, Recipe? recipe) {
    final palette = context.palette;
    if (recipe == null) {
      return Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          leading: _closeButton(context),
          title: Text(context.tr('Cooking mode')),
        ),
        body: EmptyState(
          icon: Icons.search_off,
          title: context.tr('Recipe not found'),
          message: context.tr('It may have been deleted.'),
        ),
      );
    }

    final steps = recipe.instructions;
    final total = steps.isEmpty ? 0 : steps.length;
    final index = total == 0 ? 0 : _index.clamp(0, total - 1);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: _closeButton(context),
        title: Text(
          recipe.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.titleSmall,
        ),
        actions: [
          _CookingAction(
            icon: _autoRead
                ? Icons.volume_up_rounded
                : Icons.volume_up_outlined,
            tooltip: _autoRead
                ? context.tr('Stop reading aloud')
                : context.tr('Read steps aloud'),
            active: _autoRead,
            onPressed: () => _toggleAutoRead(recipe),
          ),
          _CookingAction(
            icon: _handsFree ? Icons.mic_rounded : Icons.mic_none_rounded,
            tooltip: _handsFree
                ? context.tr('Stop hands-free mode')
                : context.tr('Hands-free voice'),
            active: _handsFree,
            onPressed: () => _toggleHandsFree(recipe),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: _CookingAction(
              icon: Icons.list_alt_rounded,
              tooltip: context.tr('Ingredients'),
              onPressed: () => _openIngredients(recipe),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: steps.isEmpty
            ? EmptyState(
                icon: Icons.format_list_numbered,
                title: context.tr('No steps'),
                message: context.tr(
                  'This recipe has no instructions yet. Add steps by '
                  'editing the recipe.',
                ),
              )
            : Column(
                children: [
                  _StepHeader(
                    index: index,
                    total: total,
                    autoRead: _autoRead,
                    handsFree: _handsFree,
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: steps.length,
                      onPageChanged: (value) {
                        setState(() => _index = value);
                        if (_autoRead) {
                          _speakStep(recipe, stepIndex: value);
                        }
                      },
                      itemBuilder: (context, i) {
                        return _StepPage(
                          step: steps[i],
                          index: i,
                          timerDetector: _timerDetector,
                          onTimerTap: (duration) => _openTimer(
                            context,
                            initialDuration: duration,
                            autoStart: true,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: steps.isEmpty
          ? null
          : AppBottomBar(
              child: Row(
                children: [
                  AppIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: context.tr('Previous step'),
                    tonal: true,
                    onPressed: index == 0 ? null : () => _goTo(index - 1),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: AppButton(
                      label: index >= total - 1
                          ? context.tr('Finish')
                          : context.tr('Next'),
                      icon: index >= total - 1
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      onPressed: index >= total - 1
                          ? () => _finish(recipe)
                          : () => _goTo(index + 1),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AppIconButton(
                    icon: Icons.timer_outlined,
                    tooltip: context.tr('Timer'),
                    tonal: true,
                    onPressed: () => _openTimer(context),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _closeButton(BuildContext context) {
    return IconButton(
      tooltip: context.tr('Close cooking mode'),
      onPressed: () {
        final finished = _finished;
        final settings = ref.read(settingsProvider);
        Navigator.of(context).maybePop();
        if (finished) {
          unawaited(AdService.showInterstitialIfEligible(settings));
        }
      },
      icon: const Icon(Icons.close_rounded),
    );
  }

  void _goTo(int index) {
    _pageController.animateToPage(
      index,
      duration: AppDurations.slow,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish(Recipe recipe) async {
    _finished = true;
    await _stopHandsFree();
    await ref.read(recipeListProvider.notifier).markCooked(recipe.id);
    if (!mounted) return;
    showAppSnackBar(
      context,
      context.tr('Nice! Marked as cooked.'),
      icon: Icons.check_circle_outline,
    );
  }

  Future<void> _toggleAutoRead(Recipe recipe) async {
    if (_autoRead) {
      setState(() => _autoRead = false);
      await _voiceOutput.stop();
      return;
    }
    final language = ttsLanguageFor(Localizations.localeOf(context));
    final ready = _voiceOutput.isReady
        ? await _voiceOutput.ensureLanguage(language)
        : await _voiceOutput.initialize(language: language);
    if (!mounted) return;
    if (!ready) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr('Text-to-speech is not available on this device.'),
          ),
        ),
      );
      return;
    }
    setState(() => _autoRead = true);
    await _speakStep(recipe);
  }

  Future<void> _toggleHandsFree(Recipe recipe) async {
    if (_handsFree) {
      await _stopHandsFree();
      return;
    }
    if (_voiceBusy) return;
    setState(() => _voiceBusy = true);
    final available = await _voiceInput.initialize(
      onStatus: _onVoiceStatus,
      onError: _onVoiceError,
    );
    if (!mounted) return;
    setState(() => _voiceBusy = false);
    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Speech recognition is not available. Use Chrome on the web, '
              'allow microphone access, or check your device settings.',
            ),
          ),
        ),
      );
      return;
    }
    final language = ttsLanguageFor(Localizations.localeOf(context));
    final ttsReady = _voiceOutput.isReady
        ? await _voiceOutput.ensureLanguage(language)
        : await _voiceOutput.initialize(language: language);
    if (!mounted) return;
    _voiceRecipe = recipe;
    setState(() {
      _handsFree = true;
      _autoRead = ttsReady;
    });
    await _speakStep(recipe);
    await _listenForCommands();
  }

  Future<void> _stopHandsFree() async {
    if (!_handsFree && !_voiceBusy) return;
    setState(() => _handsFree = false);
    await _voiceInput.cancel();
    await _voiceOutput.stop();
  }

  Future<void> _listenForCommands() async {
    final localeId = speechLocaleIdFor(Localizations.localeOf(context));
    await _voiceInput.listen(
      localeId: localeId,
      onResult: (text, isFinal) {
        if (!isFinal || !_handsFree) return;
        _handleVoiceCommand(text);
      },
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 4),
    );
  }

  void _onVoiceStatus(String status) {
    if (!_handsFree) return;
    if (status == 'done' || status == 'notListening') {
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        if (mounted && _handsFree) _listenForCommands();
      });
    }
  }

  void _onVoiceError(String message) {
    if (!mounted) return;
    final wasHandsFree = _handsFree;
    if (wasHandsFree) {
      setState(() => _handsFree = false);
      _voiceInput.cancel();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasHandsFree
              ? context.tr(
                  'Voice input stopped: {message}',
                  args: {'message': message},
                )
              : context.tr(
                  'Voice input: {message}',
                  args: {'message': message},
                ),
        ),
      ),
    );
  }

  Future<void> _handleVoiceCommand(String transcript) async {
    if (!mounted) return;
    final recipe = _voiceRecipe;
    if (recipe == null) return;
    final command = _commandParser.parse(transcript);
    final steps = recipe.instructions;
    switch (command) {
      case VoiceCommand.next:
        if (_index < steps.length - 1) {
          _goTo(_index + 1);
        } else {
          await _finish(recipe);
        }
        break;
      case VoiceCommand.previous:
        if (_index > 0) _goTo(_index - 1);
        break;
      case VoiceCommand.repeat:
        await _speakStep(recipe);
        break;
      case VoiceCommand.startTimer:
        final suggestion = _timerDetector.first(transcript);
        _openTimer(
          context,
          initialDuration: suggestion?.duration,
          autoStart: true,
        );
        break;
      case VoiceCommand.ingredients:
        _openIngredients(recipe);
        break;
      case VoiceCommand.finish:
        await _finish(recipe);
        break;
      case VoiceCommand.stopListening:
        await _stopHandsFree();
        break;
      case VoiceCommand.pause:
      case VoiceCommand.unknown:
        break;
    }
  }

  Future<void> _speakStep(Recipe recipe, {int? stepIndex}) async {
    if (!_autoRead) return;
    final steps = recipe.instructions;
    if (steps.isEmpty) return;
    final locale = Localizations.localeOf(context);
    await _voiceOutput.ensureLanguage(ttsLanguageFor(locale));
    final index = (stepIndex ?? _index).clamp(0, steps.length - 1);
    final timers = _timerDetector
        .detect(steps[index])
        .map((suggestion) => AppStrings.duration(locale, suggestion.duration))
        .join(', ');
    final timerText = timers.isEmpty
        ? ''
        : AppStrings.tr(
            locale,
            ' Suggested timer: {timers}.',
            args: {'timers': timers},
          );
    await _voiceOutput.speak(
      AppStrings.tr(
        locale,
        'Step {index}. {step}.{timers}',
        args: {'index': index + 1, 'step': steps[index], 'timers': timerText},
      ),
    );
  }

  void _openIngredients(Recipe recipe) {
    final unitSystem = ref.read(settingsProvider).units;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.dark.surface,
      builder: (sheetContext) => Theme(
        data: AppTheme.dark(),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.35,
          maxChildSize: 0.92,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            children: [
              AppSheetHeader(
                title: context.tr('Ingredients'),
                subtitle: context.trc('ingredient', recipe.ingredients.length),
                icon: Icons.list_alt_rounded,
              ),
              if (recipe.ingredients.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screen,
                  ),
                  child: AppInlineNotice(
                    message: context.tr('No ingredients listed.'),
                    icon: Icons.list_alt_rounded,
                  ),
                )
              else
                ...recipe.ingredients.asMap().entries.map((entry) {
                  final i = entry.key;
                  final ingredient = entry.value;
                  final display = convertForDisplay(
                    ingredient.quantity,
                    ingredient.unit,
                    unitSystem,
                  );
                  final checked = _checkedIngredients.contains(i);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _checkedIngredients.add(i);
                        } else {
                          _checkedIngredients.remove(i);
                        }
                      });
                    },
                    title: Text(
                      ingredient.name,
                      style: context.texts.titleSmall?.copyWith(
                        color: checked
                            ? context.palette.muted
                            : context.palette.ink,
                        decoration: checked
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    subtitle: ingredient.note == null
                        ? null
                        : Text(ingredient.note!),
                    secondary: display.quantity == null
                        ? null
                        : Text(
                            formatQuantityWithUnit(
                              display.quantity,
                              display.unit,
                            ),
                            style: context.texts.bodyMedium?.copyWith(
                              color: context.palette.muted,
                            ),
                          ),
                    controlAffinity: ListTileControlAffinity.leading,
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  void _openTimer(
    BuildContext context, {
    Duration? initialDuration,
    bool autoStart = false,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.dark.surface,
      builder: (_) => Theme(
        data: AppTheme.dark(),
        child: _TimerSheet(
          initialDuration: initialDuration,
          autoStart: autoStart,
          onFinished: () async {
            await _voiceOutput.speak(context.tr('Timer finished.'));
          },
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final int index;
  final int total;
  final bool autoRead;
  final bool handsFree;

  const _StepHeader({
    required this.index,
    required this.total,
    required this.autoRead,
    required this.handsFree,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'Step {index} of {total}',
                    args: {'index': index + 1, 'total': total},
                  ),
                  style: context.texts.labelLarge?.copyWith(color: palette.ink),
                ),
              ),
              Text(
                '${((index + 1) / total * 100).round()}%',
                style: context.texts.labelMedium?.copyWith(
                  color: palette.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Row(
              children: List.generate(total, (step) {
                final color = step < index
                    ? palette.primary
                    : step == index
                    ? palette.accent
                    : palette.border;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: step == total - 1 ? 0 : AppSpacing.xxs,
                    ),
                    child: AnimatedContainer(
                      duration: AppDurations.fast,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          if (autoRead || handsFree) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (autoRead)
                  AppStatusPill(
                    label: context.tr('Reading aloud'),
                    icon: Icons.volume_up_rounded,
                    color: palette.primary,
                  ),
                if (handsFree)
                  AppStatusPill(
                    label: context.tr('Hands-free'),
                    icon: Icons.mic_rounded,
                    color: palette.accent,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  final String step;
  final int index;
  final TimerDetector timerDetector;
  final ValueChanged<Duration> onTimerTap;

  const _StepPage({
    required this.step,
    required this.index,
    required this.timerDetector,
    required this.onTimerTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final suggestions = timerDetector.detect(step);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth > 720
            ? (constraints.maxWidth - 640) / 2
            : AppSpacing.screen;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            side,
            AppSpacing.xl,
            side,
            AppSpacing.xl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - AppSpacing.xxxl,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(color: palette.border),
                    ),
                    child: Text(
                      '${index + 1}'.padLeft(2, '0'),
                      style: context.texts.headlineMedium?.copyWith(
                        color: palette.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    step,
                    style: context.texts.headlineLarge?.copyWith(
                      fontSize: 30,
                      height: 1.35,
                      letterSpacing: -0.4,
                      color: palette.ink,
                    ),
                  ),
                  if (suggestions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                      context.tr('Suggested timers').toUpperCase(),
                      style: context.texts.labelSmall?.copyWith(
                        color: palette.muted,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: suggestions
                          .map(
                            (suggestion) => AppChip(
                              icon: Icons.timer_outlined,
                              label: context.timerLabel(suggestion.duration),
                              onTap: () => onTimerTap(suggestion.duration),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CookingAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onPressed;

  const _CookingAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        foregroundColor: active ? palette.onPrimarySoft : palette.ink,
        backgroundColor: active ? palette.primarySoft : AppColors.transparent,
        minimumSize: const Size(44, 44),
      ),
    );
  }
}

class _TimerSheet extends StatefulWidget {
  final Duration? initialDuration;
  final bool autoStart;
  final Future<void> Function()? onFinished;

  const _TimerSheet({
    this.initialDuration,
    this.autoStart = false,
    this.onFinished,
  });

  @override
  State<_TimerSheet> createState() => _TimerSheetState();
}

class _TimerSheetState extends State<_TimerSheet> {
  static const _presets = [1, 5, 10, 15, 20, 30];

  late int _durationSeconds = widget.initialDuration?.inSeconds ?? 10 * 60;
  late int _secondsLeft = _durationSeconds;
  Timer? _timer;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart && _secondsLeft > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _secondsLeft = 0;
          _running = false;
          timer.cancel();
        }
      });
      if (_secondsLeft <= 0) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('Timer finished!'))));
        widget.onFinished?.call();
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
  }

  void _reset([int? minutes]) {
    _timer?.cancel();
    setState(() {
      _running = false;
      if (minutes != null) _durationSeconds = minutes * 60;
      _secondsLeft = _durationSeconds;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final minutes = _secondsLeft ~/ 60;
    final seconds = _secondsLeft % 60;
    final label =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    final progress = _durationSeconds == 0
        ? 0.0
        : 1 - (_secondsLeft / _durationSeconds);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSheetHeader(
            title: context.tr('Timer'),
            icon: Icons.timer_outlined,
            trailing: IconButton(
              tooltip: context.tr('Close'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppRing(
            value: progress,
            size: 196,
            strokeWidth: 10,
            color: palette.primary,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: context.texts.displayLarge?.copyWith(
                    fontSize: 42,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: palette.ink,
                  ),
                ),
                Text(
                  context.tr('Timer'),
                  style: context.texts.labelSmall?.copyWith(
                    color: palette.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.center,
            children: _presets
                .map(
                  (minutes) => AppChip(
                    label: context.minutes(minutes),
                    selected: _durationSeconds == minutes * 60,
                    onTap: () => _reset(minutes),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: context.tr('Reset'),
                  icon: Icons.refresh_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _reset(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: _running ? context.tr('Pause') : context.tr('Start'),
                  icon: _running
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  onPressed: _secondsLeft == 0
                      ? null
                      : (_running ? _pause : _start),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
