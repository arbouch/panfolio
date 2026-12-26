import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/ads/ad_config.dart';
import '../../../core/ads/ad_policy.dart';
import '../../../core/ads/ad_service.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/ad_providers.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';

class AdBannerSlot extends ConsumerStatefulWidget {
  final String placement;

  const AdBannerSlot({super.key, required this.placement});

  @override
  ConsumerState<AdBannerSlot> createState() => _AdBannerSlotState();
}

class _AdBannerSlotState extends ConsumerState<AdBannerSlot> {
  BannerAd? _ad;
  bool _loading = false;
  bool _loaded = false;
  bool _failed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  void _load() {
    if (!mounted || _loading || _ad != null) return;
    if (!ref.read(adsReadyProvider)) {
      debugPrint('ADS: slot ${widget.placement} waiting for ads ready');
      return;
    }
    if (!AdPolicy.canShowAds(ref.read(settingsProvider))) {
      debugPrint('ADS: slot ${widget.placement} blocked by policy');
      return;
    }
    _loading = true;
    final ad = BannerAd(
      size: AdSize.banner,
      adUnitId: AdConfig.bannerUnitId,
      request: AdRequest(nonPersonalizedAds: AdService.nonPersonalized),
      listener: BannerAdListener(
        onAdLoaded: (loaded) {
          debugPrint('ADS: slot ${widget.placement} loaded');
          if (!mounted) {
            loaded.dispose();
            return;
          }
          setState(() {
            _ad = loaded as BannerAd;
            _loaded = true;
            _loading = false;
          });
        },
        onAdFailedToLoad: (failed, error) {
          failed.dispose();
          debugPrint('ADS: slot ${widget.placement} failed: ${error.message}');
          if (mounted) {
            setState(() {
              _loading = false;
              _failed = true;
              _error = error.message;
            });
          }
        },
      ),
    );
    ad.load();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(adsReadyProvider, (previous, next) {
      final wasReady = previous ?? false;
      if (next && !wasReady) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _load());
      } else if (!next && wasReady) {
        _ad?.dispose();
        _ad = null;
        _loaded = false;
        _loading = false;
        _failed = false;
      }
    });
    final ready = ref.watch(adsReadyProvider);
    final settings = ref.watch(settingsProvider);
    final ad = _ad;
    if (!ready || !AdPolicy.canShowAds(settings) || ad == null || !_loaded) {
      final showPreview =
          kDebugMode &&
          settings.onboardingDone &&
          (!AdPolicy.supported || !ready || _failed);
      if (showPreview) return _DebugBannerPreview(error: _error);
      return const SizedBox.shrink();
    }
    final palette = context.palette;
    return Container(
      key: ValueKey('ad_banner_${widget.placement}'),
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.tr('Ad'),
            style: context.texts.labelSmall?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 6),
          Center(
            child: SizedBox(
              width: ad.size.width.toDouble(),
              height: ad.size.height.toDouble(),
              child: AdWidget(ad: ad),
            ),
          ),
        ],
      ),
    );
  }
}

class _DebugBannerPreview extends StatelessWidget {
  final String? error;

  const _DebugBannerPreview({this.error});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      key: const ValueKey('ad_banner_preview'),
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.tr('Ad'),
            style: context.texts.labelSmall?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 6),
          Container(
            width: 320,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadii.input),
              border: Border.all(color: palette.border),
            ),
            child: Text(
              context.tr('Banner ad preview'),
              style: context.texts.bodySmall?.copyWith(color: palette.muted),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 6),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: context.texts.labelSmall?.copyWith(color: palette.accent),
            ),
          ],
        ],
      ),
    );
  }
}
