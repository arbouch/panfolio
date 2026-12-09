import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/aisle_catalog.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/unit_display.dart';
import '../../../domain/entities/grocery.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ads/ad_banner_slot.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_chips.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

enum _GroupMode { aisle, recipe }

class GroceryScreen extends ConsumerStatefulWidget {
  const GroceryScreen({super.key});

  @override
  ConsumerState<GroceryScreen> createState() => _GroceryScreenState();
}

class _GroceryScreenState extends ConsumerState<GroceryScreen> {
  String? _selectedListId;
  _GroupMode _groupMode = _GroupMode.aisle;

  GroceryList? _selected(List<GroceryList> lists) {
    if (lists.isEmpty) return null;
    for (final list in lists) {
      if (list.id == _selectedListId) return list;
    }
    return lists.first;
  }

  @override
  Widget build(BuildContext context) {
    final lists = ref.watch(groceryListsProvider);
    final recipes = ref.watch(recipeListProvider);
    final recipeTitles = {
      for (final recipe in recipes) recipe.id: recipe.title,
    };
    final list = _selected(lists);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Groceries')),
        actions: [
          if (list != null)
            IconButton(
              tooltip: context.tr('Order groceries'),
              icon: const Icon(Icons.shopping_bag_outlined),
              onPressed: () => context.push('/order?listId=${list.id}'),
            ),
          IconButton(
            tooltip: context.tr('New list'),
            icon: const Icon(Icons.playlist_add_rounded),
            onPressed: _createList,
          ),
          if (list != null)
            PopupMenuButton<String>(
              onSelected: (value) async {
                switch (value) {
                  case 'rename':
                    await _renameList(list);
                    break;
                  case 'clear':
                    await _clearChecked(list);
                    break;
                  case 'delete':
                    await _deleteList(list);
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'rename',
                  child: _MenuLabel(
                    icon: Icons.edit_outlined,
                    label: context.tr('Rename list'),
                  ),
                ),
                PopupMenuItem(
                  value: 'clear',
                  child: _MenuLabel(
                    icon: Icons.cleaning_services_outlined,
                    label: context.tr('Clear checked'),
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: _MenuLabel(
                    icon: Icons.delete_outline_rounded,
                    label: context.tr('Delete list'),
                    color: context.palette.accent,
                  ),
                ),
              ],
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: lists.isEmpty
              ? EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  title: context.tr('No grocery lists yet'),
                  message: context.tr(
                    'Create a list here, or add ingredients straight from any '
                    'recipe.',
                  ),
                  actions: [
                    AppButton(
                      label: context.tr('Create list'),
                      icon: Icons.playlist_add_rounded,
                      onPressed: _createList,
                    ),
                  ],
                )
              : list == null
              ? const SizedBox.shrink()
              : Column(
                  children: [
                    if (lists.length > 1)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          AppSpacing.xs,
                          AppSpacing.screen,
                          AppSpacing.xs,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: lists
                                .map(
                                  (item) => AppChip(
                                    label: context.tr(
                                      '{name} ({count} left)',
                                      args: {
                                        'name': item.name,
                                        'count': item.uncheckedCount,
                                      },
                                    ),
                                    selected: item.id == list.id,
                                    onTap: () => setState(
                                      () => _selectedListId = item.id,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        AppSpacing.xs,
                        AppSpacing.screen,
                        AppSpacing.sm,
                      ),
                      child: _listSummary(context, list),
                    ),
                    Expanded(
                      child: list.items.isEmpty
                          ? EmptyState(
                              icon: Icons.shopping_basket_outlined,
                              title: context.tr('This list is empty'),
                              message: context.tr(
                                'Add an item, or open a recipe and tap '
                                '"Groceries".',
                              ),
                              actions: [
                                AppButton(
                                  label: context.tr('Add item'),
                                  icon: Icons.add_rounded,
                                  onPressed: () => _addItem(list),
                                ),
                              ],
                            )
                          : _buildList(list, recipeTitles),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _listSummary(BuildContext context, GroceryList list) {
    final palette = context.palette;
    final done = list.items.where((item) => item.checked).length;
    final total = list.items.length;
    final progress = total == 0 ? 0.0 : done / total;
    return AppPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      list.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(
                        '{count} left · {done} done',
                        args: {'count': list.uncheckedCount, 'done': done},
                      ),
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton(
                label: context.tr('Add item'),
                icon: Icons.add_rounded,
                small: true,
                onPressed: () => _addItem(list),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppProgressBar(
                  value: progress,
                  color: progress >= 1 ? palette.success : palette.primary,
                  height: 6,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${(progress * 100).round()}%',
                style: context.texts.labelMedium?.copyWith(
                  color: palette.muted,
                ),
              ),
            ],
          ),
          if (list.items.length > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            AppTabs(
              labels: [context.tr('By aisle'), context.tr('By recipe')],
              selectedIndex: _groupMode.index,
              onChanged: (index) =>
                  setState(() => _groupMode = _GroupMode.values[index]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildList(GroceryList list, Map<String, String> recipeTitles) {
    final rows = _buildRows(list, recipeTitles);
    final unitSystem = ref.read(settingsProvider).units;
    final showAd = rows.isNotEmpty;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      itemCount: rows.length + (showAd ? 1 : 0),
      itemBuilder: (context, index) {
        if (showAd && index == rows.length) {
          return const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: AdBannerSlot(placement: 'grocery_footer'),
          );
        }
        final row = rows[index];
        final header = row.header;
        if (header != null) {
          final displayHeader = _groupMode == _GroupMode.aisle
              ? context.aisle(header)
              : (header == 'Added manually' || header == 'Deleted recipe'
                    ? context.tr(header)
                    : header);
          return _GroupHeader(
            label: displayHeader,
            count: row.count,
            icon: _groupMode == _GroupMode.aisle
                ? Icons.storefront_outlined
                : Icons.menu_book_outlined,
          );
        }

        final item = row.item!;
        final display = convertForDisplay(item.quantity, item.unit, unitSystem);
        return _GroceryItemTile(
          item: item,
          quantity: display.quantity == null && display.unit == null
              ? null
              : formatQuantityWithUnit(display.quantity, display.unit),
          onToggle: () => _toggleItem(list, item),
          onDelete: () => _removeItem(list, item),
        );
      },
    );
  }

  List<_GroceryRow> _buildRows(
    GroceryList list,
    Map<String, String> recipeTitles,
  ) {
    final groups = <String, List<GroceryItem>>{};
    for (final item in list.items) {
      final String key;
      if (_groupMode == _GroupMode.aisle) {
        final aisle = item.aisle;
        key = (aisle == null || aisle.isEmpty)
            ? AisleCatalog.classify(item.name)
            : aisle;
      } else {
        final recipeId = item.recipeId;
        key = recipeId == null
            ? 'Added manually'
            : recipeTitles[recipeId] ?? 'Deleted recipe';
      }
      groups.putIfAbsent(key, () => []).add(item);
    }

    final keys = groups.keys.toList();
    if (_groupMode == _GroupMode.aisle) {
      keys.sort(AisleCatalog.compareAisles);
    } else {
      keys.sort((a, b) {
        if (a == 'Added manually') return 1;
        if (b == 'Added manually') return -1;
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    }

    final rows = <_GroceryRow>[];
    for (final key in keys) {
      final items = groups[key]!
        ..sort((a, b) {
          if (a.checked != b.checked) return a.checked ? 1 : -1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
      rows.add(_GroceryRow.header(key, items.length));
      rows.addAll(items.map(_GroceryRow.item));
    }
    return rows;
  }

  Future<void> _toggleItem(GroceryList list, GroceryItem item) async {
    final items = list.items
        .map((e) => e.id == item.id ? e.copyWith(checked: !e.checked) : e)
        .toList();
    await ref
        .read(groceryListsProvider.notifier)
        .saveList(list.copyWith(items: items, updatedAt: DateTime.now()));
  }

  Future<void> _removeItem(GroceryList list, GroceryItem item) async {
    final items = list.items.where((e) => e.id != item.id).toList();
    await ref
        .read(groceryListsProvider.notifier)
        .saveList(list.copyWith(items: items, updatedAt: DateTime.now()));
  }

  Future<void> _addItem(GroceryList list) async {
    final draft = await showDialog<_GroceryItemDraft>(
      context: context,
      builder: (context) => const _AddGroceryItemDialog(),
    );
    if (draft == null || draft.name.isEmpty) return;
    final item = GroceryItem(
      id: const Uuid().v4(),
      name: draft.name,
      quantity: draft.quantity == null
          ? null
          : double.tryParse(draft.quantity!.replaceAll(',', '.')),
      unit: draft.unit,
      aisle: AisleCatalog.classify(draft.name),
    );
    await ref
        .read(groceryListsProvider.notifier)
        .saveList(
          list.copyWith(
            items: [...list.items, item],
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> _createList() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(
        title: context.tr('New grocery list'),
        initialValue: context.tr('Groceries'),
        actionLabel: context.tr('Create'),
        icon: Icons.playlist_add_rounded,
      ),
    );
    if (name == null || name.isEmpty) return;
    final now = DateTime.now();
    final list = GroceryList(
      id: const Uuid().v4(),
      name: name,
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(groceryListsProvider.notifier).saveList(list);
    if (!mounted) return;
    setState(() => _selectedListId = list.id);
  }

  Future<void> _renameList(GroceryList list) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(
        title: context.tr('Rename list'),
        initialValue: list.name,
        actionLabel: context.tr('Save'),
        icon: Icons.edit_outlined,
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref
        .read(groceryListsProvider.notifier)
        .saveList(list.copyWith(name: name, updatedAt: DateTime.now()));
  }

  Future<void> _clearChecked(GroceryList list) async {
    final items = list.items.where((e) => !e.checked).toList();
    await ref
        .read(groceryListsProvider.notifier)
        .saveList(list.copyWith(items: items, updatedAt: DateTime.now()));
  }

  Future<void> _deleteList(GroceryList list) async {
    final confirmed = await showAppConfirm(
      context,
      title: context.tr('Delete list?'),
      message: context.tr(
        '"{name}" and its items will be removed.',
        args: {'name': list.name},
      ),
      confirmLabel: context.tr('Delete'),
      cancelLabel: context.tr('Cancel'),
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed) return;
    await ref.read(groceryListsProvider.notifier).deleteList(list.id);
    if (!mounted) return;
    setState(() => _selectedListId = null);
  }
}

class _GroceryRow {
  final String? header;
  final int count;
  final GroceryItem? item;

  const _GroceryRow.header(this.header, this.count) : item = null;

  const _GroceryRow.item(this.item) : header = null, count = 0;
}

class _GroupHeader extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;

  const _GroupHeader({
    required this.label,
    required this.count,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: palette.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: context.texts.labelSmall?.copyWith(
                color: palette.primary,
                letterSpacing: 0.9,
              ),
            ),
          ),
          Text(
            '$count',
            style: context.texts.labelMedium?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _GroceryItemTile extends StatelessWidget {
  final GroceryItem item;
  final String? quantity;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _GroceryItemTile({
    required this.item,
    required this.onToggle,
    required this.onDelete,
    this.quantity,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final checked = item.checked;
    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.small),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 4, 2),
          child: Row(
            children: [
              Checkbox(value: checked, onChanged: (_) => onToggle()),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall?.copyWith(
                        color: checked ? palette.muted : palette.ink,
                        decoration: checked
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        decorationColor: palette.muted,
                      ),
                    ),
                    if (quantity != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        quantity!,
                        style: context.texts.bodySmall?.copyWith(
                          color: checked ? palette.muted : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: context.tr('Delete item'),
                onPressed: onDelete,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _MenuLabel({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final tone = color ?? context.palette.ink;
    return Row(
      children: [
        Icon(icon, size: 18, color: tone),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: context.texts.bodyMedium?.copyWith(color: tone)),
      ],
    );
  }
}

typedef _GroceryItemDraft = ({String name, String? quantity, String? unit});

class _AddGroceryItemDialog extends StatefulWidget {
  const _AddGroceryItemDialog();

  @override
  State<_AddGroceryItemDialog> createState() => _AddGroceryItemDialogState();
}

class _AddGroceryItemDialogState extends State<_AddGroceryItemDialog> {
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _unitController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _submit() {
    final quantity = _quantityController.text.trim();
    final unit = _unitController.text.trim();
    Navigator.pop(context, (
      name: _nameController.text.trim(),
      quantity: quantity.isEmpty ? null : quantity,
      unit: unit.isEmpty ? null : unit,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: context.tr('Add item'),
      icon: Icons.add_shopping_cart_rounded,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: context.tr('Item')),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('Quantity'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: TextField(
                  controller: _unitController,
                  decoration: InputDecoration(labelText: context.tr('Unit')),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        AppButton(
          label: context.tr('Cancel'),
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(label: context.tr('Add'), expand: true, onPressed: _submit),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  final String title;
  final String initialValue;
  final String actionLabel;
  final IconData icon;

  const _NameDialog({
    required this.title,
    required this.initialValue,
    required this.actionLabel,
    required this.icon,
  });

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      icon: widget.icon,
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: context.tr('Name')),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        AppButton(
          label: context.tr('Cancel'),
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(label: widget.actionLabel, expand: true, onPressed: _submit),
      ],
    );
  }
}
