import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/shared_link_provider.dart';
import '../../routes/app_router.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/brand_mark.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  List<_OnboardingPage> _pages(BuildContext context) => [
    _OnboardingPage(
      icon: Icons.menu_book_outlined,
      badgeIcon: Icons.favorite_rounded,
      tintIndex: 0,
      eyebrow: context.tr('Your library'),
      title: context.tr('All your recipes, one place'),
      message: context.tr(
        'Keep family favourites, handwritten cards and saved links together '
        'in a fast, searchable library.',
      ),
    ),
    _OnboardingPage(
      icon: Icons.travel_explore_rounded,
      badgeIcon: Icons.auto_awesome_rounded,
      tintIndex: 2,
      eyebrow: context.tr('Import anywhere'),
      title: context.tr('Bring recipes in from anywhere'),
      message: context.tr(
        'Import from a website URL, scan a cookbook page, or type your own. '
        'Panfolio pulls out ingredients and steps automatically.',
      ),
    ),
    _OnboardingPage(
      icon: Icons.offline_bolt_outlined,
      badgeIcon: Icons.bolt_rounded,
      tintIndex: 3,
      eyebrow: context.tr('Cook offline'),
      title: context.tr('Cook without distractions'),
      message: context.tr(
        'Everything works offline. Scale portions, build grocery lists, plan '
        'your week and cook hands-free.',
      ),
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (!mounted) return;
    final sharedUrl = ref.read(pendingSharedLinkProvider.notifier).take();
    context.go(sharedUrl == null ? '/' : socialImportLocation(sharedUrl));
  }

  void _next(int pageCount) {
    if (_index >= pageCount - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final pages = _pages(context);
    final isLast = _index >= pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Row(
                    children: [
                      const BrandWordmark(compact: true),
                      const Spacer(),
                      AppButton(
                        label: context.tr('Skip'),
                        variant: AppButtonVariant.ghost,
                        small: true,
                        onPressed: _finish,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screen,
                          vertical: AppSpacing.sm,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - AppSpacing.md,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _OnboardingVisual(
                                    icon: page.icon,
                                    badgeIcon: page.badgeIcon,
                                    tint: palette.foodTints[page.tintIndex],
                                  ),
                                  const SizedBox(height: AppSpacing.xl),
                                  Text(
                                    page.eyebrow.toUpperCase(),
                                    style: context.texts.labelSmall?.copyWith(
                                      color: palette.primary,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    page.title,
                                    textAlign: TextAlign.center,
                                    style: context.texts.headlineLarge,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    page.message,
                                    textAlign: TextAlign.center,
                                    style: context.texts.bodyLarge?.copyWith(
                                      color: palette.muted,
                                      height: 1.55,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.screen,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var index = 0; index < pages.length; index++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 6,
                              width: index == _index ? 28 : 8,
                              decoration: BoxDecoration(
                                color: index == _index
                                    ? palette.primary
                                    : palette.borderStrong,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: isLast
                            ? context.tr('Get started')
                            : context.tr('Next'),
                        icon: isLast
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        expand: true,
                        onPressed: () => _next(pages.length),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingVisual extends StatelessWidget {
  final IconData icon;
  final IconData badgeIcon;
  final Color tint;

  const _OnboardingVisual({
    required this.icon,
    required this.badgeIcon,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ExcludeSemantics(
      child: SizedBox(
        width: 236,
        height: 224,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 208,
              height: 208,
              decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
            ),
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                color: palette.surface,
                shape: BoxShape.circle,
                border: Border.all(color: palette.border),
              ),
              child: Icon(icon, size: 50, color: palette.primary),
            ),
            Positioned(
              right: 2,
              bottom: 14,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: palette.accentSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.surface, width: 3),
                ),
                child: Icon(badgeIcon, size: 24, color: palette.onAccentSoft),
              ),
            ),
            Positioned(
              left: 14,
              top: 8,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: palette.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage {
  final IconData icon;
  final IconData badgeIcon;
  final int tintIndex;
  final String eyebrow;
  final String title;
  final String message;

  const _OnboardingPage({
    required this.icon,
    required this.badgeIcon,
    required this.tintIndex,
    required this.eyebrow,
    required this.title,
    required this.message,
  });
}
