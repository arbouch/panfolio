import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/services/recipe_mapper.dart';
import '../../../data/services/social_importer.dart';
import '../../../domain/services/recipe_parser.dart';
import '../../../domain/services/recipe_text_parser.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/parsed_recipe_preview.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_chips.dart';
import '../../widgets/ui/app_layout.dart';
import 'import_consent.dart';
import 'import_widgets.dart';

class SocialImportScreen extends ConsumerStatefulWidget {
  final String? initialUrl;
  final SocialImporter? importer;

  const SocialImportScreen({super.key, this.initialUrl, this.importer});

  @override
  ConsumerState<SocialImportScreen> createState() => _SocialImportScreenState();
}

class _SocialImportScreenState extends ConsumerState<SocialImportScreen> {
  final _urlController = TextEditingController();
  final _captionController = TextEditingController();
  final _textParser = RecipeTextParser();
  final _mapper = RecipeMapper();
  late final SocialImporter _importer;
  String? _autoImportedUrl;

  bool _busy = false;
  bool _saving = false;
  String? _error;
  String? _note;
  ParsedRecipe? _parsed;

  @override
  void initState() {
    super.initState();
    _importer = widget.importer ?? SocialImporter();
    _queueInitialImport();
  }

  @override
  void didUpdateWidget(covariant SocialImportScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _queueInitialImport();
  }

  void _queueInitialImport() {
    final url = widget.initialUrl?.trim();
    if (url == null || url.isEmpty || url == _autoImportedUrl) return;
    _autoImportedUrl = url;
    _urlController.text = url;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _importFromLink();
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _importFromLink() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(
        () => _error = context.tr('Paste a link to a post or video first.'),
      );
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) {
      setState(
        () => _error = context.tr(
          'Enter a valid link starting with http:// or https://.',
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
      _parsed = null;
    });
    try {
      final result = await _importer.import(url);
      if (!mounted) return;
      setState(() {
        _parsed = result.recipe;
        _note = result.note;
        if (result.usedCaptionFallback) {
          _captionController.text = result.recipe.description ?? '';
        }
      });
    } on SocialImportException catch (error) {
      if (!mounted) return;
      setState(() => _error = context.serviceMessage(error.message));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = context.tr(
          'Could not import that link. Open the post, copy its caption, '
          'and paste it below.',
        );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _parseCaption() {
    final text = _captionController.text.trim();
    if (text.isEmpty) {
      setState(
        () =>
            _error = context.tr('Paste the post caption or description first.'),
      );
      return;
    }
    final sourceUrl = _urlController.text.trim();
    final parsed = _textParser.parse(text, sourceUrl: sourceUrl);
    if ((parsed.title == null || parsed.title!.trim().isEmpty) &&
        parsed.ingredients.isEmpty) {
      setState(() {
        _error = context.tr(
          'Could not find a recipe in that text. Copy the full caption, '
          'including the ingredient list.',
        );
      });
      return;
    }
    setState(() {
      _parsed = parsed;
      _error = null;
      _note = context.tr(
        'Recipe built from the pasted caption. Review it before saving.',
      );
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
      title: context.tr('Import from social media'),
      children: [
        ImportHero(
          icon: Icons.public_rounded,
          title: context.tr('Save from social'),
          message: context.tr(
            'Share a post from TikTok, Instagram, YouTube, Facebook, or your '
            'browser, or paste a link below. Panfolio reads the caption and '
            'recipe data.',
          ),
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: const [
              AppChip(label: 'Instagram', icon: Icons.camera_alt_outlined),
              AppChip(label: 'Facebook', icon: Icons.groups_outlined),
              AppChip(label: 'TikTok', icon: Icons.music_note_rounded),
              AppChip(label: 'YouTube', icon: Icons.play_circle_outline),
              AppChip(label: 'Pinterest', icon: Icons.push_pin_outlined),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Post or video link'),
                style: context.texts.titleLarge,
              ),
              const SizedBox(height: 2),
              Text(
                context.tr(
                  'Open the post, copy its share link, and paste it below.',
                ),
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                decoration: const InputDecoration(
                  hintText: 'https://www.tiktok.com/@cook/video/...',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
                onSubmitted: (_) => _importFromLink(),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: context.tr(
                  _busy ? 'Reading post...' : 'Import from link',
                ),
                icon: Icons.download_outlined,
                loading: _busy,
                expand: true,
                onPressed: _importFromLink,
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(
            message: _error!,
            icon: Icons.error_outline_rounded,
            color: palette.accent,
          ),
        ],
        if (_note != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(
            message: context.serviceMessage(_note!),
            icon: Icons.auto_awesome,
          ),
        ],
        if (_parsed != null) ...[
          const SizedBox(height: AppSpacing.md),
          ParsedRecipePreview(
            parsed: _parsed!,
            saving: _saving,
            onSave: () => _save(editAfter: false),
            onSaveAndEdit: () => _save(editAfter: true),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppSectionHeader(title: context.tr('Paste the caption instead')),
        const SizedBox(height: AppSpacing.xs),
        AppPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(
                  'Social sites often block direct downloads. If the link '
                  'cannot be read, open the post, copy its full caption, and '
                  'paste it here.',
                ),
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _captionController,
                maxLines: 10,
                minLines: 6,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: context.tr(
                    'Creamy garlic pasta 🍝\n\nIngredients:\n250g pasta\n...\n\n'
                    'Method:\n1. Boil the pasta...',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: AppButton(
                  label: context.tr('Use pasted caption'),
                  icon: Icons.auto_fix_high_rounded,
                  variant: AppButtonVariant.secondary,
                  small: true,
                  onPressed: _busy ? null : _parseCaption,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: context.tr('Add manually instead'),
          icon: Icons.edit_note_rounded,
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => context.push('/recipe/new'),
        ),
      ],
    );
  }
}
