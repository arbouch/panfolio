import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/services/recipe_mapper.dart';
import '../../../data/services/voice_service.dart';
import '../../../domain/services/recipe_parser.dart';
import '../../../domain/services/recipe_text_parser.dart';
import '../../../domain/services/voice_recipe_formatter.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/parsed_recipe_preview.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_layout.dart';
import 'import_consent.dart';
import 'import_widgets.dart';

class VoiceImportScreen extends ConsumerStatefulWidget {
  const VoiceImportScreen({super.key});

  @override
  ConsumerState<VoiceImportScreen> createState() => _VoiceImportScreenState();
}

class _VoiceImportScreenState extends ConsumerState<VoiceImportScreen> {
  final _textController = TextEditingController();
  final _input = VoiceInput();
  final _textParser = RecipeTextParser();
  final _formatter = VoiceRecipeFormatter();
  final _mapper = RecipeMapper();

  bool _listening = false;
  bool _busy = false;
  bool _saving = false;
  String _baseText = '';
  String? _message;
  ParsedRecipe? _parsed;

  @override
  void dispose() {
    _listening = false;
    _input.cancel();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _stopListening();
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    final available = await _input.initialize(
      onStatus: _onStatus,
      onError: _onError,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!available) {
      setState(() {
        _message = context.tr(
          'Speech recognition is not available. Use Chrome on the '
          'web, allow microphone access, or type your recipe below.',
        );
      });
      return;
    }
    _baseText = _textController.text.trim();
    setState(() => _listening = true);
    await _listen();
  }

  Future<void> _listen() async {
    final localeId = speechLocaleIdFor(Localizations.localeOf(context));
    await _input.listen(
      dictation: true,
      localeId: localeId,
      listenFor: const Duration(minutes: 5),
      pauseFor: const Duration(seconds: 5),
      onResult: (text, isFinal) {
        if (!mounted) return;
        final words = text.trim();
        if (words.isEmpty) return;
        final combined = _baseText.isEmpty ? words : '$_baseText $words';
        _textController.value = TextEditingValue(
          text: combined,
          selection: TextSelection.collapsed(offset: combined.length),
        );
        if (isFinal) _baseText = combined;
      },
    );
  }

  Future<void> _stopListening() async {
    setState(() => _listening = false);
    await _input.cancel();
    _baseText = _textController.text.trim();
  }

  void _onStatus(String status) {
    if (!_listening) return;
    if (status == 'done' || status == 'notListening') {
      _baseText = _textController.text.trim();
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        if (mounted && _listening) _listen();
      });
    }
  }

  void _onError(String message) {
    if (!mounted) return;
    _listening = false;
    _input.cancel();
    setState(() {
      _listening = false;
      _message = context.tr(
        'Voice input: {message}',
        args: {'message': context.serviceMessage(message)},
      );
    });
  }

  Future<void> _detect() async {
    final text = _formatter.format(_textController.text);
    if (text.trim().isEmpty) {
      setState(() => _message = context.tr('Say or type your recipe first.'));
      return;
    }
    if (_listening) await _stopListening();
    setState(() {
      _busy = true;
      _message = null;
      _parsed = null;
    });
    try {
      final parsed = _textParser.parse(text);
      if (!mounted) return;
      _showParsed(parsed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showParsed(ParsedRecipe parsed) {
    if ((parsed.title == null || parsed.title!.trim().isEmpty) &&
        parsed.ingredients.isEmpty) {
      setState(() {
        _parsed = null;
        _message = context.tr(
          'Could not build a recipe from that. Try saying '
          '"Ingredients", then the amounts, then "Instructions", then the '
          'steps.',
        );
      });
      return;
    }
    setState(() {
      _parsed = parsed;
      _message = parsed.ingredients.isEmpty
          ? context.tr(
              'Saved as a draft: add ingredients and steps in the editor.',
            )
          : null;
    });
  }

  Future<void> _save({required bool editAfter}) async {
    final parsed = _parsed;
    if (parsed == null) return;
    if (!await ensureImportConsent(context, ref)) return;
    setState(() => _saving = true);
    final recipe = _mapper.fromParsed(parsed);
    await ref.read(recipeListProvider.notifier).save(recipe);
    if (!mounted) return;
    context.pushReplacement('/recipe/${recipe.id}');
    if (editAfter) {
      context.push('/recipe/${recipe.id}/edit');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ImportScaffold(
      title: context.tr('Voice to recipe'),
      children: [
        ImportHero(
          icon: Icons.mic_none_rounded,
          title: context.tr('Describe what you want to cook'),
          message: context.tr(
            'Say the dish name, then "Ingredients" and the amounts, then '
            '"Instructions" and the steps. Panfolio turns your words into an '
            'editable recipe.',
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadii.input),
              border: Border.all(color: palette.border),
            ),
            child: Text(
              context.tr(
                'Example: “Creamy tomato pasta. Ingredients: two hundred '
                'grams pasta, one cup tomato sauce, two tablespoons cream. '
                'Instructions: boil the pasta. Warm the sauce. Mix and '
                'serve.”',
              ),
              style: context.texts.bodySmall,
            ),
          ),
        ),
        if (_listening) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(
            message: context.tr('Listening… speak naturally'),
            icon: Icons.graphic_eq_rounded,
            color: palette.accent,
          ),
        ],
        if (_message != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(message: _message!, icon: Icons.info_outline_rounded),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppSectionHeader(title: context.tr('Your recipe')),
        const SizedBox(height: AppSpacing.xs),
        AppPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _textController,
                readOnly: _listening,
                maxLines: 12,
                minLines: 8,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: context.tr(
                    'Your words appear here...\n\nIngredients\n...\n\n'
                    'Instructions\n...',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppButton(
                    label: context.tr(
                      _listening ? 'Stop listening' : 'Start speaking',
                    ),
                    icon: _listening
                        ? Icons.stop_rounded
                        : Icons.mic_none_rounded,
                    loading: _busy,
                    onPressed: _busy ? null : _toggleListening,
                  ),
                  AppButton(
                    label: context.tr('Build recipe'),
                    icon: Icons.auto_fix_high_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: _busy ? null : _detect,
                  ),
                  AppButton(
                    label: context.tr('Clear'),
                    icon: Icons.close_rounded,
                    variant: AppButtonVariant.ghost,
                    onPressed: _busy
                        ? null
                        : () {
                            setState(() {
                              _textController.clear();
                              _parsed = null;
                              _message = null;
                            });
                          },
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_parsed != null) ...[
          const SizedBox(height: AppSpacing.md),
          ParsedRecipePreview(
            parsed: _parsed!,
            saving: _saving,
            onSave: () => _save(editAfter: false),
            onSaveAndEdit: () => _save(editAfter: true),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppInlineNotice(
          message: context.tr(
            'Audio is handled by your device or browser speech service. '
            'Panfolio stores only the text you keep.',
          ),
          icon: Icons.lock_outline_rounded,
          color: palette.muted,
        ),
      ],
    );
  }
}
