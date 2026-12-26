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
import 'l10n/app_localizations.dart';
import 'l10n/app_strings.dart';
import 'presentation/providers/ad_providers.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/providers/shared_link_provider.dart';
import 'presentation/routes/app_router.dart';
import 'presentation/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final recipes = await createRecipeRepository(prefs);
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        recipeRepositoryProvider.overrideWithValue(recipes),
      ],
      child: const PanfolioApp(),
    ),
  );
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
