import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/services/ocr/ocr_service.dart';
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

class PhotoImportScreen extends ConsumerStatefulWidget {
  const PhotoImportScreen({super.key});

  @override
  ConsumerState<PhotoImportScreen> createState() => _PhotoImportScreenState();
}

class _PhotoImportScreenState extends ConsumerState<PhotoImportScreen> {
  final _textController = TextEditingController();
  final _ocr = OcrService();
  final _textParser = RecipeTextParser();
  final _mapper = RecipeMapper();

  Uint8List? _imageBytes;
  bool _busy = false;
  bool _saving = false;
  String? _message;
  ParsedRecipe? _parsed;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(sheetContext.tr('Take photo')),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(sheetContext.tr('Choose photo')),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = context.tr('Could not open the camera or photo library.');
      });
      return;
    }
    if (picked == null) return;
    setState(() {
      _busy = true;
      _message = null;
      _parsed = null;
      _imageBytes = null;
    });
    final bytes = await picked.readAsBytes();
    String? text;
    try {
      text = await _ocr.extractText(picked.path);
    } catch (_) {
      text = null;
    }
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _busy = false;
      if (text != null && text.trim().isNotEmpty) {
        _textController.text = text;
        _parsed = _textParser.parse(text);
        _message = context.tr('Text detected. Review it below before saving.');
      } else {
        _message = _ocr.isAvailable
            ? context.tr(
                'No text could be read from that image. Try a clearer photo or paste the text below.',
              )
            : context.tr(
                'Automatic text recognition is available on Android and iOS. '
                'On this platform, paste or type the recipe text below.',
              );
      }
    });
  }

  void _parseText() {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(
        () => _message = context.tr('Paste or type some recipe text first.'),
      );
      return;
    }
    final parsed = _textParser.parse(text);
    setState(() {
      _parsed = parsed;
      _message = (parsed.title == null && parsed.ingredients.isEmpty)
          ? context.tr(
              'Could not separate the recipe text. Try using clear section headings '
              'like "Ingredients" and "Instructions".',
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
    return ImportScaffold(
      title: context.tr('Import from photo'),
      children: [
        ImportHero(
          icon: Icons.photo_camera_outlined,
          title: context.tr('Scan a recipe'),
          message: context.tr(
            'Take a clear, well-lit photo of a cookbook page or recipe card. '
            'Panfolio reads the text and lets you review it before saving.',
          ),
          child: AppButton(
            label: context.tr(_busy ? 'Reading image...' : 'Choose photo'),
            icon: Icons.add_photo_alternate_outlined,
            loading: _busy,
            onPressed: _pickImage,
          ),
        ),
        if (_imageBytes != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppPanel(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.card),
              child: SizedBox(
                height: 220,
                width: double.infinity,
                child: Image.memory(_imageBytes!, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
        if (_message != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(message: _message!, icon: Icons.auto_awesome),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppSectionHeader(title: context.tr('Recipe text')),
        const SizedBox(height: AppSpacing.xs),
        AppPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Edit the detected text, or paste it manually.'),
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _textController,
                maxLines: 12,
                minLines: 7,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: context.tr('Paste the recipe text here...'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: context.tr('Detect recipe'),
                icon: Icons.auto_fix_high_rounded,
                expand: true,
                onPressed: _busy ? null : _parseText,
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
