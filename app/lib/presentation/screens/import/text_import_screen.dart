import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/parsers/parser_registry.dart';
import '../../../data/services/recipe_mapper.dart';
import '../../../domain/services/recipe_parser.dart';
import '../../../domain/services/recipe_text_parser.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/parsed_recipe_preview.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_layout.dart';
import 'import_consent.dart';
import 'import_widgets.dart';

class TextImportScreen extends ConsumerStatefulWidget {
  const TextImportScreen({super.key});

  @override
  ConsumerState<TextImportScreen> createState() => _TextImportScreenState();
}

class _TextImportScreenState extends ConsumerState<TextImportScreen> {
  final _textController = TextEditingController();
  final _sourceController = TextEditingController();
  final _textParser = RecipeTextParser();
  final _registry = ParserRegistry();
  final _mapper = RecipeMapper();

  bool _busy = false;
  bool _saving = false;
  String? _message;
  ParsedRecipe? _parsed;

  @override
  void dispose() {
    _textController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      setState(
        () => _message = context.tr('The clipboard does not contain any text.'),
      );
      return;
    }
    _textController.text = text;
    setState(() {
      _message = context.tr('Text pasted. Tap “Detect recipe” to review it.');
      _parsed = null;
    });
  }

  Future<void> _uploadFile() async {
    setState(() {
      _busy = true;
      _message = null;
      _parsed = null;
    });
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'md', 'markdown', 'html', 'htm'],
        withData: true,
      );
      if (result == null) return;
      if (!mounted) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        throw FormatException(
          context.tr('The selected file could not be read.'),
        );
      }
      final text = utf8.decode(bytes, allowMalformed: true);
      if (text.trim().isEmpty) {
        throw FormatException(context.tr('That file is empty.'));
      }
      _textController.text = text;
      final extension = file.extension?.toLowerCase();
      final looksLikeHtml =
          extension == 'html' || extension == 'htm' || _looksLikeHtml(text);
      final parsed = looksLikeHtml
          ? await _registry.parse(_sourceController.text.trim(), text)
          : _textParser.parse(text, sourceUrl: _sourceController.text.trim());
      if (!mounted) return;
      _showParsed(parsed, sourceName: file.name);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = context.tr(
          'Could not read that file: {error}',
          args: {
            'error': error is FormatException
                ? error.message
                : context.serviceMessage(error.toString()),
          },
        );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _detect() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(
        () => _message = context.tr('Paste or upload some recipe text first.'),
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
      _parsed = null;
    });
    try {
      final sourceUrl = _sourceController.text.trim();
      final parsed = _looksLikeHtml(text)
          ? await _registry.parse(sourceUrl, text)
          : _textParser.parse(text, sourceUrl: sourceUrl);
      if (!mounted) return;
      _showParsed(parsed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showParsed(ParsedRecipe parsed, {String? sourceName}) {
    if ((parsed.title == null || parsed.title!.trim().isEmpty) &&
        parsed.ingredients.isEmpty) {
      setState(() {
        _parsed = null;
        _message = context.tr(
          'Could not separate the recipe. Use clear headings such as '
          '"Ingredients" and "Instructions", or add the recipe manually.',
        );
      });
      return;
    }
    setState(() {
      _parsed = parsed;
      _message = sourceName == null
          ? null
          : context.tr(
              'Loaded {name}. Review the recipe before saving.',
              args: {'name': sourceName},
            );
    });
  }

  bool _looksLikeHtml(String text) {
    final start = text.trimLeft().toLowerCase();
    return start.startsWith('<!doctype html') ||
        start.startsWith('<html') ||
        start.contains('<body');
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
    return ImportScaffold(
      title: context.tr('Paste or upload text'),
      children: [
        ImportHero(
          icon: Icons.description_outlined,
          title: context.tr('Bring in text from anywhere'),
          message: context.tr(
            'Copy recipe notes from Google Docs, Notion, Evernote, Apple '
            'Notes, email, or any other app. You can also upload a .txt, '
            '.md, or .html file.',
          ),
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton(
                label: context.tr('Paste from clipboard'),
                icon: Icons.content_paste_rounded,
                variant: AppButtonVariant.secondary,
                small: true,
                onPressed: _busy ? null : _pasteFromClipboard,
              ),
              AppButton(
                label: context.tr('Upload file'),
                icon: Icons.upload_file_outlined,
                variant: AppButtonVariant.secondary,
                small: true,
                onPressed: _busy ? null : _uploadFile,
              ),
            ],
          ),
        ),
        if (_message != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(message: _message!, icon: Icons.info_outline_rounded),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppSectionHeader(title: context.tr('Recipe text')),
        const SizedBox(height: AppSpacing.xs),
        AppPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _textController,
                maxLines: 12,
                minLines: 8,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: context.tr(
                    'Grandma’s pancakes\n\nIngredients\n2 cups flour\n...\n\n'
                    'Instructions\n1. Mix...',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _sourceController,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: context.tr('Source link (optional)'),
                  hintText: 'https://...',
                  prefixIcon: const Icon(Icons.link_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: context.tr(_busy ? 'Reading...' : 'Detect recipe'),
                icon: Icons.auto_fix_high_rounded,
                loading: _busy,
                expand: true,
                onPressed: _detect,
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
