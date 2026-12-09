import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/aisle_catalog.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/unit_display.dart';
import '../../../data/services/share_service.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/grocery.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

class OrderGroceriesScreen extends ConsumerWidget {
  final String? listId;

  const OrderGroceriesScreen({super.key, this.listId});

  GroceryList? _resolve(List<GroceryList> lists) {
    if (lists.isEmpty) return null;
    for (final list in lists) {
      if (list.id == listId) return list;
    }
    return lists.first;
  }

  Future<void> _copy(BuildContext context, GroceryList list) async {
    final items = list.items.where((item) => !item.checked);
    final buffer = StringBuffer('${list.name}\n');
    for (final item in items) {
      final quantity = formatQuantityWithUnit(item.quantity, item.unit);
      buffer.writeln(
        '• ${[if (quantity.isNotEmpty) quantity, item.name].join(' ')}',
      );
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      context.tr('Shopping list copied.'),
      icon: Icons.copy_all_outlined,
    );
  }

  Future<void> _share(BuildContext context, GroceryList list) async {
    try {
      await ShareService().shareGroceryList(
        list,
        locale: Localizations.localeOf(context),
      );
    } catch (error) {
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        context.tr('Could not share: {error}', args: {'error': error}),
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<void> _openRetailer(
    BuildContext context,
    String name,
    String url,
  ) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        showAppSnackBar(
          context,
          context.tr('Could not open {name}.', args: {'name': name}),
          icon: Icons.link_off_rounded,
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        context.tr(
          '{name} could not be opened. Copy your list instead.',
          args: {'name': name},
        ),
        icon: Icons.link_off_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(groceryListsProvider);
    final unitSystem = ref.watch(settingsProvider).units;
    final list = _resolve(lists);

    if (list == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('Order groceries'))),
        body: EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: context.tr('No grocery list yet'),
          message: context.tr(
            'Add ingredients to a list first, then come back to order.',
          ),
        ),
      );
    }

    final items = list.items.where((item) => !item.checked).toList();
    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('Order groceries'))),
        body: EmptyState(
          icon: Icons.check_circle_outline,
          title: context.tr('Everything is checked off'),
          message: context.tr(
            'There are no unchecked items in {name}.',
            args: {'name': list.name},
          ),
          actions: [
            AppButton(
              label: context.tr('Back to groceries'),
              icon: Icons.arrow_back_rounded,
              onPressed: () => context.go('/groceries'),
            ),
          ],
        ),
      );
    }

    final groups = <String, List<GroceryItem>>{};
    for (final item in items) {
      final aisle = (item.aisle == null || item.aisle!.isEmpty)
          ? AisleCatalog.classify(item.name)
          : item.aisle!;
      groups.putIfAbsent(aisle, () => []).add(item);
    }
    final aisles = groups.keys.toList()..sort(AisleCatalog.compareAisles);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Order groceries'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              _OrderHero(
                list: list,
                itemCount: items.length,
                aisleCount: aisles.length,
                onCopy: () => _copy(context, list),
                onShare: () => _share(context, list),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppSectionHeader(
                title: context.tr('Your basket'),
                trailing: AppStatusPill(
                  label: context.trc('item', items.length),
                  icon: Icons.shopping_basket_outlined,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final aisle in aisles) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _AisleGroup(
                    aisle: aisle,
                    items: groups[aisle]!,
                    unitSystem: unitSystem,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppSectionHeader(title: context.tr('Delivery partners')),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.tr(
                  'Panfolio hands your list to the retailer of your choice. '
                  'Availability, prices, and checkout are handled by them.',
                ),
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              _RetailerTile(
                icon: Icons.local_grocery_store_outlined,
                title: 'Instacart',
                subtitle: context.tr('Grocery delivery in many regions'),
                onTap: () => _openRetailer(
                  context,
                  'Instacart',
                  'https://www.instacart.com',
                ),
              ),
              _RetailerTile(
                icon: Icons.storefront_outlined,
                title: 'Walmart Grocery',
                subtitle: context.tr('Pickup and delivery'),
                onTap: () => _openRetailer(
                  context,
                  'Walmart Grocery',
                  'https://www.walmart.com/grocery',
                ),
              ),
              _RetailerTile(
                icon: Icons.eco_outlined,
                title: 'Amazon Fresh',
                subtitle: context.tr('Groceries delivered with Amazon'),
                onTap: () => _openRetailer(
                  context,
                  'Amazon Fresh',
                  'https://www.amazon.com/fresh',
                ),
              ),
              _RetailerTile(
                icon: Icons.shopping_cart_outlined,
                title: 'Tesco Groceries',
                subtitle: context.tr('UK delivery and collection'),
                onTap: () => _openRetailer(
                  context,
                  'Tesco Groceries',
                  'https://www.tesco.com/groceries',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppInlineNotice(
                message: context.tr(
                  'Prices and availability are set by each retailer. '
                  'Panfolio never places an order for you.',
                ),
                icon: Icons.info_outline_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderHero extends StatelessWidget {
  final GroceryList list;
  final int itemCount;
  final int aisleCount;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  const _OrderHero({
    required this.list,
    required this.itemCount,
    required this.aisleCount,
    required this.onCopy,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = palette.onPrimarySoft;
    return AppPanel(
      color: palette.primarySoft,
      border: Border.all(color: palette.primary.withValues(alpha: 0.18)),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: palette.primary,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.shopping_bag_outlined,
                  color: palette.onPrimary,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Order for').toUpperCase(),
                      style: context.texts.labelSmall?.copyWith(
                        color: foreground.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('Shop {name}', args: {'name': list.name}),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.headlineSmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr(
              '{items} across {aisles}. Copy or share the list, then '
              'open a delivery partner to check out.',
              args: {
                'items': context.trc('item', itemCount),
                'aisles': context.trc('aisle', aisleCount),
              },
            ),
            style: context.texts.bodySmall?.copyWith(
              color: foreground.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: context.tr('Copy list'),
                  icon: Icons.copy_all_outlined,
                  onPressed: onCopy,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: AppButton(
                  label: context.tr('Share list'),
                  icon: Icons.share_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: onShare,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AisleGroup extends StatelessWidget {
  final String aisle;
  final List<GroceryItem> items;
  final UnitSystem unitSystem;

  const _AisleGroup({
    required this.aisle,
    required this.items,
    required this.unitSystem,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 16,
                  color: palette.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.aisle(aisle),
                    style: context.texts.titleSmall?.copyWith(
                      color: palette.primary,
                    ),
                  ),
                ),
                Text(
                  '${items.length}',
                  style: context.texts.labelMedium?.copyWith(
                    color: palette.muted,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.border.withValues(alpha: 0.7)),
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0)
              Divider(
                height: 1,
                indent: AppSpacing.md,
                endIndent: AppSpacing.md,
                color: palette.border.withValues(alpha: 0.5),
              ),
            _BasketItem(item: items[index], unitSystem: unitSystem),
          ],
        ],
      ),
    );
  }
}

class _BasketItem extends StatelessWidget {
  final GroceryItem item;
  final UnitSystem unitSystem;

  const _BasketItem({required this.item, required this.unitSystem});

  @override
  Widget build(BuildContext context) {
    final display = convertForDisplay(item.quantity, item.unit, unitSystem);
    final quantity = display.quantity == null && display.unit == null
        ? null
        : formatQuantityWithUnit(display.quantity, display.unit);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: context.palette.borderStrong,
                width: 1.5,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.texts.titleSmall,
            ),
          ),
          if (quantity != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(quantity, style: context.texts.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _RetailerTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RetailerTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: AppPanel(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: palette.tintFor(title),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 21, color: palette.ink),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.texts.titleSmall),
                  const SizedBox(height: 1),
                  Text(subtitle, style: context.texts.bodySmall),
                ],
              ),
            ),
            Icon(Icons.open_in_new_rounded, size: 18, color: palette.muted),
          ],
        ),
      ),
    );
  }
}
