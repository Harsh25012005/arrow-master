import 'package:flutter/services.dart';

/// Tracks optional bundled assets (Lottie JSONs and audio files) discovered
/// from [AssetManifest] at startup so missing files never throw or crash.
class AssetAvailabilityService {
  AssetAvailabilityService._();

  static final AssetAvailabilityService instance = AssetAvailabilityService._();

  final Set<String> _assets = <String>{};
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _assets
        ..clear()
        ..addAll(manifest.listAssets());
    } catch (_) {
      // Safe fallback when running in constrained test bundles.
    }
    _initialized = true;
  }

  bool hasAsset(String assetPath) => _assets.contains(assetPath);
}
