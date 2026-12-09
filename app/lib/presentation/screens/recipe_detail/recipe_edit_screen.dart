import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../data/services/recipe_mapper.dart';
import '../../../domain/entities/recipe.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_layout.dart';

class RecipeEditScreen extends ConsumerStatefulWidget {
  final String? recipeId;

  const RecipeEditScreen({super.key, this.recipeId});

  @override
  ConsumerState<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _RecipeEditScreenState extends ConsumerState<RecipeEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mapper = RecipeMapper();

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _author;
  late final TextEditingController _sourceUrl;
  late final TextEditingController _imageUrl;
  late final TextEditingController _servings;
  late final TextEditingController _prep;
  late final TextEditingController _cook;
  late final TextEditingController _total;
  late final TextEditingController _categories;
  late final TextEditingController _tags;
  late final TextEditingController _ingredients;
  late final TextEditingController _instructions;
  late final TextEditingController _notes;

  Recipe? _existing;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _existing = widget.recipeId == null
        ? null
        : ref.read(recipeByIdProvider(widget.recipeId!));
    final recipe = _existing;
    _title = TextEditingController(text: recipe?.title ?? '');
    _description = TextEditingController(text: recipe?.description ?? '');
    _author = TextEditingController(text: recipe?.author ?? '');
    _sourceUrl = TextEditingController(text: recipe?.sourceUrl ?? '');
    _imageUrl = TextEditingController(text: recipe?.imageUrl ?? '');
    _servings = TextEditingController(text: recipe?.servings?.toString() ?? '');
    _prep = TextEditingController(text: recipe?.prepMinutes?.toString() ?? '');
    _cook = TextEditingController(text: recipe?.cookMinutes?.toString() ?? '');
    _total = TextEditingController(
      text: recipe?.totalMinutes?.toString() ?? '',
    );
    _categories = TextEditingController(
      text: recipe?.categories.join(', ') ?? '',
    );
    _tags = TextEditingController(text: recipe?.tags.join(', ') ?? '');
    _ingredients = TextEditingController(
      text: recipe?.ingredients.map((e) => e.rawLine).join('\n') ?? '',
    );
    _instructions = TextEditingController(
      text: recipe?.instructions.join('\n') ?? '',
    );
    _notes = TextEditingController(text: recipe?.notes ?? '');
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _author,
      _sourceUrl,
      _imageUrl,
      _servings,
      _prep,
      _cook,
      _total,
      _categories,
      _tags,
      _ingredients,
      _instructions,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.recipeId != null && _existing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.search_off_rounded,
          title: context.tr('Recipe not found'),
          message: context.tr('It may have been deleted.'),
        ),
      );
    }

    final isEditing = _existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? context.tr('Edit recipe') : context.tr('New recipe'),
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        child: AppButton(
          label: isEditing
              ? context.tr('Save changes')
              : context.tr('Save recipe'),
          icon: Icons.save_outlined,
          expand: true,
          loading: _saving,
          onPressed: _save,
        ),
      ),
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
                _FormSection(
                  icon: Icons.edit_note_rounded,
                  title: context.tr('Basics'),
                  subtitle: context.tr(
                    'Name your recipe and set the essentials.',
                  ),
                  children: [
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: context.tr('Title *'),
                        hintText: context.tr("Grandma's tomato soup"),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return context.tr('Please enter a title');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _description,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: context.tr('Description'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _author,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: context.tr('Author'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Expanded(
                          child: _numberField(
                            _servings,
                            context.tr('Servings'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: _numberField(
                            _prep,
                            context.tr('Prep minutes'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Expanded(
                          child: _numberField(
                            _cook,
                            context.tr('Cook minutes'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: _numberField(
                            _total,
                            context.tr('Total minutes'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _FormSection(
                  icon: Icons.image_outlined,
                  title: context.tr('Source & media'),
                  subtitle: context.tr(
                    'Link to where it came from or add a cover photo.',
                  ),
                  children: [
                    TextFormField(
                      controller: _imageUrl,
                      decoration: InputDecoration(
                        labelText: context.tr('Image URL'),
                        hintText: context.tr('https://...'),
                      ),
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _sourceUrl,
                      decoration: InputDecoration(
                        labelText: context.tr('Source URL'),
                      ),
                      keyboardType: TextInputType.url,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _FormSection(
                  icon: Icons.sell_outlined,
                  title: context.tr('Organize'),
                  subtitle: context.tr('Help future-you find this recipe.'),
                  children: [
                    TextFormField(
                      controller: _categories,
                      decoration: InputDecoration(
                        labelText: context.tr('Categories'),
                        helperText: context.tr(
                          'Separate with commas, e.g. Dinner, Italian',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _tags,
                      decoration: InputDecoration(
                        labelText: context.tr('Tags'),
                        helperText: context.tr('Separate with commas'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _FormSection(
                  icon: Icons.shopping_basket_outlined,
                  title: context.tr('Ingredients'),
                  subtitle: context.tr(
                    'One ingredient per line. Quantities and units are '
                    'detected automatically.',
                  ),
                  children: [
                    TextFormField(
                      controller: _ingredients,
                      maxLines: 8,
                      minLines: 4,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        hintText: context.tr(
                          '2 cups flour\n1 tbsp olive oil\nSalt and pepper',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _FormSection(
                  icon: Icons.format_list_numbered_rounded,
                  title: context.tr('Instructions'),
                  subtitle: context.tr('One step per line.'),
                  children: [
                    TextFormField(
                      controller: _instructions,
                      maxLines: 10,
                      minLines: 5,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        hintText: context.tr(
                          'Chop the onions.\nSauté until golden.',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _FormSection(
                  icon: Icons.sticky_note_2_outlined,
                  title: context.tr('Notes'),
                  subtitle: context.tr(
                    'Anything worth remembering for next time.',
                  ),
                  children: [
                    TextFormField(
                      controller: _notes,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: context.tr('Notes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _numberField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null;
        if (int.tryParse(value.trim()) == null) {
          return context.tr('Enter a number');
        }
        return null;
      },
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final isNew = _existing == null;

    setState(() => _saving = true);

    final now = DateTime.now();
    final base = _existing;
    final ingredientLines = _ingredients.text
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    final instructionLines = _instructions.text
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);

    final recipe = Recipe(
      id: base?.id ?? const Uuid().v4(),
      title: _title.text.trim(),
      description: _emptyToNull(_description.text),
      author: _emptyToNull(_author.text),
      sourceUrl: _emptyToNull(_sourceUrl.text),
      imageUrl: _emptyToNull(_imageUrl.text),
      servings: int.tryParse(_servings.text.trim()),
      prepMinutes: int.tryParse(_prep.text.trim()),
      cookMinutes: int.tryParse(_cook.text.trim()),
      totalMinutes: int.tryParse(_total.text.trim()),
      isFavorite: base?.isFavorite ?? false,
      cookedCount: base?.cookedCount ?? 0,
      lastCookedAt: base?.lastCookedAt,
      notes: _emptyToNull(_notes.text),
      calories: base?.calories,
      proteinGrams: base?.proteinGrams,
      carbsGrams: base?.carbsGrams,
      fatGrams: base?.fatGrams,
      ingredients: ingredientLines.map(_mapper.parseIngredientLine).toList(),
      instructions: instructionLines.toList(),
      categories: _splitCommas(_categories.text),
      tags: _splitCommas(_tags.text),
      createdAt: base?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(recipeListProvider.notifier).save(recipe);
    if (!mounted) return;
    if (isNew) {
      context.pushReplacement('/recipe/${recipe.id}');
    } else {
      context.pop();
    }
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  List<String> _splitCommas(String value) {
    return value
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}

class _FormSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _FormSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: palette.onPrimarySoft),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.texts.titleSmall),
                    const SizedBox(height: 2),
                    Text(subtitle, style: context.texts.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}
