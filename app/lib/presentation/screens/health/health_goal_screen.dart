import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/health.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_chips.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

class HealthGoalScreen extends ConsumerStatefulWidget {
  const HealthGoalScreen({super.key});

  @override
  ConsumerState<HealthGoalScreen> createState() => _HealthGoalScreenState();
}

class _HealthGoalScreenState extends ConsumerState<HealthGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _targetController = TextEditingController();
  final _calorieController = TextEditingController();

  FitnessGoal _goal = FitnessGoal.maintain;
  BiologicalSex _sex = BiologicalSex.unspecified;
  ActivityLevel _activity = ActivityLevel.moderate;
  double _weeklyChange = 0.5;
  late bool _imperial;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    final health = ref.read(healthProvider);
    _imperial = settings.units == UnitSystem.imperial;
    final profile = health.profile;
    _goal = profile?.goal ?? FitnessGoal.maintain;
    _sex = profile?.sex ?? BiologicalSex.unspecified;
    _activity = profile?.activityLevel ?? ActivityLevel.moderate;
    _weeklyChange = profile?.weeklyChangeKg ?? 0.5;
    final weight = health.currentWeightKg ?? profile?.weightKg ?? 70;
    final height = profile?.heightCm ?? 170;
    final target = profile?.targetWeightKg ?? weight;
    _ageController.text = (profile?.age ?? 30).toString();
    _heightController.text = _format(_imperial ? height * 0.393701 : height);
    _weightController.text = _format(_imperial ? weight * 2.20462 : weight);
    _targetController.text = _format(_imperial ? target * 2.20462 : target);
    _calorieController.text = profile?.manualCalorieTarget == null
        ? ''
        : _format(profile!.manualCalorieTarget!);
  }

  String _format(double value) {
    if ((value - value.round()).abs() < 0.05) return value.round().toString();
    return value.toStringAsFixed(1);
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _targetController.dispose();
    _calorieController.dispose();
    super.dispose();
  }

  double? _number(TextEditingController controller) {
    final text = controller.text.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  HealthProfile? _profileFromFields({DateTime? updatedAt}) {
    final age = _number(_ageController)?.round();
    final heightValue = _number(_heightController);
    final weightValue = _number(_weightController);
    final targetValue = _number(_targetController);
    if (age == null ||
        heightValue == null ||
        weightValue == null ||
        targetValue == null) {
      return null;
    }
    final heightCm = _imperial ? heightValue / 0.393701 : heightValue;
    final weightKg = _imperial ? weightValue / 2.20462 : weightValue;
    final targetKg = _imperial ? targetValue / 2.20462 : targetValue;
    final manualCalories = _number(_calorieController);
    return HealthProfile(
      goal: _goal,
      sex: _sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      targetWeightKg: targetKg,
      activityLevel: _activity,
      weeklyChangeKg: _goal == FitnessGoal.maintain ? 0 : _weeklyChange,
      manualCalorieTarget: manualCalories == null || manualCalories <= 0
          ? null
          : manualCalories,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() != true) return;
    final profile = _profileFromFields();
    if (profile == null) {
      showAppSnackBar(
        context,
        context.tr('Check the values and try again.'),
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    await ref.read(healthProvider.notifier).saveProfile(profile);
    await ref.read(healthProvider.notifier).addWeight(profile.weightKg);
    if (!mounted) return;
    context.pop();
  }

  Future<void> _removeGoal() async {
    final confirmed = await showAppConfirm(
      context,
      title: context.tr('Remove your goal?'),
      message: context.tr(
        'Your calorie target and macro goals will be cleared. Weight and '
        'water history will be kept.',
      ),
      confirmLabel: context.tr('Remove'),
      cancelLabel: context.tr('Cancel'),
      destructive: true,
      icon: Icons.flag_outlined,
    );
    if (!confirmed) return;
    await ref.read(healthProvider.notifier).clearProfile();
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final preview = _profileFromFields();
    final weightUnit = context.tr(_imperial ? 'lb' : 'kg');
    final heightUnit = context.tr(_imperial ? 'in' : 'cm');
    final hasProfile = ref.watch(healthProvider).profile != null;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Set your goal'))),
      body: Form(
        key: _formKey,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                AppInlineNotice(
                  message: context.tr(
                    'Panfolio uses the Mifflin–St Jeor formula to estimate '
                    'your daily energy needs. These numbers are a starting '
                    'point, not medical advice.',
                  ),
                  icon: Icons.calculate_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTabs(
                  labels: FitnessGoal.values
                      .map((goal) => context.tr(goal.label))
                      .toList(),
                  selectedIndex: _goal.index,
                  onChanged: (index) {
                    setState(() => _goal = FitnessGoal.values[index]);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                AppSectionHeader(title: context.tr('About you')),
                const SizedBox(height: AppSpacing.xs),
                AppPanel(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _ageController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: context.tr('Age'),
                              ),
                              onChanged: (_) => setState(() {}),
                              validator: (value) {
                                final age = int.tryParse(value?.trim() ?? '');
                                if (age == null || age < 13 || age > 100) {
                                  return context.tr(
                                    'Enter an age between 13 and 100.',
                                  );
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: DropdownButtonFormField<BiologicalSex>(
                              initialValue: _sex,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: context.tr('Sex'),
                              ),
                              items: BiologicalSex.values
                                  .map(
                                    (sex) => DropdownMenuItem(
                                      value: sex,
                                      child: Text(context.tr(sex.label)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _sex = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _heightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: context.tr(
                                  'Height ({unit})',
                                  args: {'unit': heightUnit},
                                ),
                              ),
                              onChanged: (_) => setState(() {}),
                              validator: (value) {
                                final height = double.tryParse(
                                  (value ?? '').trim().replaceAll(',', '.'),
                                );
                                if (height == null) {
                                  return context.tr('Enter your height.');
                                }
                                final min = _imperial ? 40 : 100;
                                final max = _imperial ? 110 : 250;
                                if (height < min || height > max) {
                                  return context.tr(
                                    'Enter {min}–{max} {unit}.',
                                    args: {
                                      'min': min,
                                      'max': max,
                                      'unit': heightUnit,
                                    },
                                  );
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: TextFormField(
                              controller: _weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: context.tr(
                                  'Weight ({unit})',
                                  args: {'unit': weightUnit},
                                ),
                              ),
                              onChanged: (_) => setState(() {}),
                              validator: (value) {
                                final weight = double.tryParse(
                                  (value ?? '').trim().replaceAll(',', '.'),
                                );
                                if (weight == null) {
                                  return context.tr('Enter your weight.');
                                }
                                final min = _imperial ? 60 : 30;
                                final max = _imperial ? 800 : 350;
                                if (weight < min || weight > max) {
                                  return context.tr(
                                    'Enter {min}–{max} {unit}.',
                                    args: {
                                      'min': min,
                                      'max': max,
                                      'unit': weightUnit,
                                    },
                                  );
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppSectionHeader(title: context.tr('Your goal')),
                const SizedBox(height: AppSpacing.xs),
                AppPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _targetController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: context.tr(
                            'Goal weight ({unit})',
                            args: {'unit': weightUnit},
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (value) {
                          final weight = double.tryParse(
                            (value ?? '').trim().replaceAll(',', '.'),
                          );
                          if (weight == null) {
                            return context.tr('Enter a goal weight.');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<ActivityLevel>(
                        initialValue: _activity,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.tr('Activity level'),
                        ),
                        items: ActivityLevel.values
                            .map(
                              (level) => DropdownMenuItem(
                                value: level,
                                child: Text(context.tr(level.label)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _activity = value);
                          }
                        },
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr(_activity.description),
                        style: context.texts.bodySmall,
                      ),
                      if (_goal != FitnessGoal.maintain) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.tr('Weekly change'),
                                style: context.texts.labelLarge,
                              ),
                            ),
                            Text(
                              context.tr(
                                '{value} {unit} per week',
                                args: {
                                  'value': _format(_weeklyChange),
                                  'unit': context.tr('kg'),
                                },
                              ),
                              style: context.texts.labelMedium?.copyWith(
                                color: palette.primary,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _weeklyChange,
                          min: 0.25,
                          max: 1,
                          divisions: 3,
                          label: context.tr(
                            '{value} {unit}',
                            args: {
                              'value': _format(_weeklyChange),
                              'unit': context.tr('kg'),
                            },
                          ),
                          onChanged: (value) {
                            setState(() => _weeklyChange = value);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppSectionHeader(title: context.tr('Daily target')),
                const SizedBox(height: AppSpacing.xs),
                AppPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _calorieController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: context.tr(
                            'Custom calorie target (optional)',
                          ),
                          hintText: context.tr(
                            'Leave empty to calculate automatically',
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _TargetPreview(profile: preview),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: context.tr('Save goal'),
                  icon: Icons.check_rounded,
                  expand: true,
                  onPressed: _save,
                ),
                if (hasProfile) ...[
                  const SizedBox(height: AppSpacing.xs),
                  AppButton(
                    label: context.tr('Remove goal'),
                    variant: AppButtonVariant.ghost,
                    expand: true,
                    onPressed: _removeGoal,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TargetPreview extends StatelessWidget {
  final HealthProfile? profile;

  const _TargetPreview({required this.profile});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final preview = profile;
    if (preview == null) {
      return AppInlineNotice(
        message: context.tr('Fill in your details to see your target.'),
        icon: Icons.info_outline_rounded,
      );
    }
    final foreground = palette.onPrimarySoft;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.primarySoft,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: palette.primary.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              '{calories} kcal per day',
              args: {'calories': preview.calorieTarget.round()},
            ),
            style: context.texts.headlineSmall?.copyWith(color: foreground),
          ),
          const SizedBox(height: 2),
          Text(
            context.tr(
              'Maintenance: {maintenance} kcal',
              args: {'maintenance': preview.maintenanceCalories.round()},
            ),
            style: context.texts.bodySmall?.copyWith(
              color: foreground.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _MacroPill(
                label: context.tr(
                  '{nutrient} {value} g',
                  args: {
                    'nutrient': context.tr('Protein'),
                    'value': preview.proteinTargetGrams.round(),
                  },
                ),
                color: palette.protein,
              ),
              _MacroPill(
                label: context.tr(
                  '{nutrient} {value} g',
                  args: {
                    'nutrient': context.tr('Carbs'),
                    'value': preview.carbsTargetGrams.round(),
                  },
                ),
                color: palette.carbs,
              ),
              _MacroPill(
                label: context.tr(
                  '{nutrient} {value} g',
                  args: {
                    'nutrient': context.tr('Fat'),
                    'value': preview.fatTargetGrams.round(),
                  },
                ),
                color: palette.fat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  final String label;
  final Color color;

  const _MacroPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: palette.ink,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
