import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/cookbook.dart';
import '../../domain/entities/recipe.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_tokens.dart';
import 'ui/app_motion.dart';

class RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final bool grid;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;

  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    this.grid = true,
    this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return grid ? _buildGrid(context) : _buildList(context);
  }

  String get _time {
    final minutes =
        recipe.totalMinutes ?? recipe.cookMinutes ?? recipe.prepMinutes;
    return minutes == null || minutes <= 0 ? '' : '$minutes min';
  }

  Widget _buildGrid(BuildContext context) {
    final palette = context.palette;
    return AppPressable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                RecipeImage(recipe: recipe),
                if (_time.isNotEmpty)
                  PositionedDirectional(
                    start: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                    child: _ImagePill(icon: Icons.schedule, label: _time),
                  ),
                if (onFavorite != null)
                  PositionedDirectional(
                    top: 6,
                    end: 6,
                    child: _FavoriteButton(
                      favorite: recipe.isFavorite,
                      onPressed: onFavorite!,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    if (recipe.servings != null)
                      _Meta(
                        icon: Icons.people_outline,
                        label: '${recipe.servings}',
                      ),
                    if (recipe.servings != null && recipe.calories != null)
                      const SizedBox(width: 10),
                    if (recipe.calories != null)
                      _Meta(
                        icon: Icons.local_fire_department_outlined,
                        label: '${recipe.calories!.round()} kcal',
                        color: palette.calories,
                      ),
                    if (recipe.servings == null &&
                        recipe.calories == null &&
                        recipe.categories.isNotEmpty)
                      Expanded(
                        child: Text(
                          recipe.categories.first.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.labelSmall,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    final palette = context.palette;
    return AppPressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 92,
                height: 92,
                child: RecipeImage(recipe: recipe),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleMedium,
                  ),
                  if (recipe.description != null &&
                      recipe.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      recipe.description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      if (_time.isNotEmpty)
                        _Meta(icon: Icons.schedule, label: _time),
                      if (recipe.servings != null)
                        _Meta(
                          icon: Icons.people_outline,
                          label: '${recipe.servings}',
                        ),
                      if (recipe.calories != null)
                        _Meta(
                          icon: Icons.local_fire_department_outlined,
                          label: '${recipe.calories!.round()} kcal',
                          color: palette.calories,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (onFavorite != null)
              IconButton(
                tooltip: onFavorite == null
                    ? ''
                    : recipe.isFavorite
                    ? context.tr('Remove from favorites')
                    : context.tr('Add to favorites'),
                onPressed: onFavorite!,
                icon: Icon(
                  recipe.isFavorite ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: recipe.isFavorite ? palette.accent : palette.muted,
                ),
              )
            else
              Icon(Icons.chevron_right, color: palette.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

class RecipeImage extends StatelessWidget {
  final Recipe recipe;

  const RecipeImage({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final fallback = PlatePlaceholder(seed: recipe.id);
    final url = recipe.imageUrl;
    if (url == null || url.trim().isEmpty) return fallback;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return fallback;
      },
    );
  }
}

class PlatePlaceholder extends StatelessWidget {
  final String seed;
  final bool compact;

  const PlatePlaceholder({super.key, required this.seed, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final tint = palette.tintFor(seed);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _PlatePainter(
          tint: tint,
          plate: palette.plate,
          rim: palette.plateRim,
          accent: palette.accent,
          herb: palette.primary,
          compact: compact,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  final Color tint;
  final Color plate;
  final Color rim;
  final Color accent;
  final Color herb;
  final bool compact;

  _PlatePainter({
    required this.tint,
    required this.plate,
    required this.rim,
    required this.accent,
    required this.herb,
    required this.compact,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = tint);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * (compact ? 0.32 : 0.31);
    final platePaint = Paint()..color = plate;
    final rimPaint = Paint()
      ..color = rim
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, radius * 0.018);
    canvas.drawCircle(center, radius, platePaint);
    canvas.drawCircle(center, radius, rimPaint);
    canvas.drawCircle(center, radius * 0.78, rimPaint);
    final foodPaint = Paint()..color = herb.withValues(alpha: 0.78);
    final tomatoPaint = Paint()..color = accent;
    final grainPaint = Paint()..color = rim;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.5);
    final leafWidth = radius * 0.22;
    final leafHeight = radius * 0.12;
    for (var index = 0; index < 3; index++) {
      final x = radius * (-0.22 + index * 0.2);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, radius * 0.04),
          width: leafWidth,
          height: leafHeight,
        ),
        foodPaint,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(radius * 0.02, radius * 0.1),
          width: radius * 0.62,
          height: radius * 0.035,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = herb.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      Offset(-radius * 0.3, -radius * 0.1),
      radius * 0.09,
      tomatoPaint,
    );
    canvas.drawCircle(
      Offset(-radius * 0.3, -radius * 0.1),
      radius * 0.04,
      Paint()..color = herb.withValues(alpha: 0.9),
    );
    for (var index = 0; index < 3; index++) {
      canvas.drawCircle(
        Offset(radius * 0.26, radius * (-0.16 + index * 0.1)),
        radius * 0.018,
        grainPaint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PlatePainter oldDelegate) {
    return oldDelegate.tint != tint ||
        oldDelegate.plate != plate ||
        oldDelegate.rim != rim ||
        oldDelegate.accent != accent ||
        oldDelegate.herb != herb ||
        oldDelegate.compact != compact;
  }
}

class CookbookCard extends StatelessWidget {
  final Cookbook cookbook;
  final VoidCallback onTap;

  const CookbookCard({super.key, required this.cookbook, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppPressable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 96,
            child: Row(
              children: List.generate(4, (index) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: index == 3 ? 0 : 2,
                    ),
                    child: PlatePlaceholder(
                      seed: '${cookbook.id}-$index',
                      compact: true,
                    ),
                  ),
                );
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cookbook.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(
                  context.trc('recipe', cookbook.recipeCount),
                  style: context.texts.bodySmall?.copyWith(
                    color: palette.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  final bool favorite;
  final VoidCallback onPressed;

  const _FavoriteButton({required this.favorite, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            favorite ? Icons.favorite : Icons.favorite_border,
            size: 18,
            color: favorite ? palette.accent : palette.ink,
          ),
        ),
      ),
    );
  }
}

class _ImagePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ImagePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: palette.ink),
          const SizedBox(width: 3),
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

class _Meta extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _Meta({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color ?? palette.muted),
        const SizedBox(width: 3),
        Text(
          label,
          style: context.texts.bodySmall?.copyWith(
            color: color ?? palette.muted,
          ),
        ),
      ],
    );
  }
}
