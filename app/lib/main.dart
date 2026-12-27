import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/ads/ad_service.dart';
import 'data/local/recipe_store.dart';
import 'data/services/shared_link_intent.dart';
import 'domain/entities/app_settings.dart';
import 'domain/repositories/recipe_repository.dart';
import 'l10n/app_localizations.dart';
import 'l10n/app_strings.dart';
import 'presentation/providers/ad_providers.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/providers/shared_link_provider.dart';
import 'presentation/routes/app_router.dart';
import 'presentation/theme/app_theme.dart';

typedef RecipeRepositoryOpener =
    Future<RecipeRepository> Function(SharedPreferences prefs);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(RecipeStoreBootstrap(prefs: prefs));
}

class RecipeStoreBootstrap extends StatefulWidget {
  const RecipeStoreBootstrap({
    super.key,
    required this.prefs,
    this.openRepository,
  });

  final SharedPreferences prefs;
  final RecipeRepositoryOpener? openRepository;

  @override
  State<RecipeStoreBootstrap> createState() => _RecipeStoreBootstrapState();
}

class _RecipeStoreBootstrapState extends State<RecipeStoreBootstrap> {
  RecipeRepository? _repository;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_openRepository());
  }

  Future<void> _openRepository() async {
    if (!_loading) {
      setState(() => _loading = true);
    }
    try {
      final opener = widget.openRepository ?? createRecipeRepository;
      final repository = await opener(widget.prefs);
      if (!mounted) return;
      setState(() {
        _repository = repository;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Recipe store failed to open: $error');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = _repository;
    if (repository != null) {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(widget.prefs),
          recipeRepositoryProvider.overrideWithValue(repository),
        ],
        child: const PanfolioApp(),
      );
    }
    return MaterialApp(
      title: 'Panfolio',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _loading
                  ? const CircularProgressIndicator()
                  : _RecipeStoreError(onRetry: _openRepository),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecipeStoreError extends StatelessWidget {
  const _RecipeStoreError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.storage_rounded, size: 52, color: theme.colorScheme.error),
          const SizedBox(height: 20),
          Text(
            context.tr('Recipes unavailable'),
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            context.tr(
              'Panfolio could not open the local recipe database. Nothing was '
              'deleted or overwritten. Try again.',
            ),
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.tr('Retry')),
          ),
        ],
      ),
    );
  }
}

class PanfolioApp extends ConsumerStatefulWidget {
  const PanfolioApp({super.key});

  @override
  ConsumerState<PanfolioApp> createState() => _PanfolioAppState();
}

class _PanfolioAppState extends ConsumerState<PanfolioApp> {
  StreamSubscription<List<SharedMediaFile>>? _shareSubscription;
  bool _adsSetupStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeSetupAds());
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    try {
      _shareSubscription = ReceiveSharingIntent.instance
          .getMediaStream()
          .listen(
            (media) => unawaited(_handleSharedMedia(media)),
            onError: (_) {},
          );
    } catch (_) {}
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final media = await ReceiveSharingIntent.instance.getInitialMedia();
        await _handleSharedMedia(media);
      } catch (_) {}
    });
  }

  Future<void> _maybeSetupAds() async {
    if (_adsSetupStarted) return;
    final settings = ref.read(settingsProvider);
    debugPrint(
      'ADS setup: onboarding=${settings.onboardingDone} '
      'supported=${AdService.supported} '
      'prePromptShown=${settings.adsPrePromptShown}',
    );
    if (!settings.onboardingDone || !AdService.supported) return;
    _adsSetupStarted = true;
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        !settings.adsPrePromptShown) {
      bool allowTracking = false;
      try {
        allowTracking = await _showAdPrePrompt();
      } catch (error) {
        debugPrint('ADS: pre-prompt failed: $error');
      }
      await ref.read(settingsProvider.notifier).setAdsPrePromptShown(true);
      if (allowTracking) {
        await AdService.requestTrackingAuthorization();
      }
    }
    await AdService.initializeConsentAndAds();
    if (!mounted) return;
    ref.read(adsReadyProvider.notifier).state = AdService.adsReady;
    debugPrint('ADS setup done: ready=${AdService.adsReady}');
  }

  Future<bool> _showAdPrePrompt() async {
    if (!mounted) return false;
    final dialogContext = rootNavigatorKey.currentContext;
    if (dialogContext == null) return false;
    final result = await showDialog<bool>(
      context: dialogContext,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('A word about ads')),
        content: Text(
          dialogContext.tr(
            'Panfolio shows a small number of ads to stay free. On iOS, you '
            'can allow tracking so ads are more relevant. You can change this '
            'at any time in Settings.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.tr('Not now')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.tr('Continue')),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _handleSharedMedia(List<SharedMediaFile> media) async {
    if (media.isEmpty) return;
    final url = extractSharedUrlFromMedia(media);
    try {
      await ReceiveSharingIntent.instance.reset();
    } catch (_) {}
    if (url == null || !mounted) return;
    if (!ref.read(settingsProvider).onboardingDone) {
      ref.read(pendingSharedLinkProvider.notifier).store(url);
      return;
    }
    ref.read(routerProvider).go(socialImportLocation(url));
  }

  @override
  void dispose() {
    _shareSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    ref.listen<AppSettings>(settingsProvider, (previous, next) {
      if (!(previous?.onboardingDone ?? false) && next.onboardingDone) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_maybeSetupAds());
        });
      }
    });
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Panfolio',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: settings.localeCode == 'system'
          ? null
          : Locale(settings.localeCode),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode.material,
    );
  }
}
