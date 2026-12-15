import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// Test-only access to the SDK's registry to simulate native responses.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart'
    show instanceManager;
import 'package:in_app_purchase/in_app_purchase.dart';
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart'
    show InAppPurchasePlatform;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:truco_pro/providers/premium_provider.dart';
import 'package:truco_pro/providers/score_provider.dart';
import 'package:truco_pro/services/ad_service.dart';
import 'package:truco_pro/services/billing_service.dart';
import 'package:truco_pro/services/persistence_service.dart';
import 'package:truco_pro/widgets/game_dialogs.dart';
import 'package:truco_pro/widgets/truco_dialog.dart';
import 'package:truco_pro/widgets/truco_banner_ad.dart';

class _Store extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
  void send(PurchaseStatus status, String id) {
    updates.add([
      PurchaseDetails(
          productID: id,
          verificationData: PurchaseVerificationData(
              localVerificationData: '',
              serverVerificationData: '',
              source: 'test'),
          transactionDate: null,
          status: status)
    ]);
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    send(PurchaseStatus.restored, BillingService.premiumIdAlt);
  }
}

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  late _Store store;
  setUp(() async {
    await (await SharedPreferences.getInstance()).clear();
    // Avoid initializing the real Android billing channel in the test host.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      InAppPurchase.instance;
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
    store = _Store();
    InAppPurchasePlatform.instance = store;
  });
  tearDown(() => store.updates.close());
  testWidgets(
      'La tienda solo habilita Premium con una compra válida o restaurada',
      (tester) async {
    var p = PremiumProvider();
    await tester.pump();
    for (final status in [
      PurchaseStatus.pending,
      PurchaseStatus.canceled,
      PurchaseStatus.error
    ]) {
      store.send(status, BillingService.premiumId);
      await tester.pump();
      expect(p.isPremium, false);
    }
    store.send(PurchaseStatus.purchased, 'otro_producto');
    await tester.pump();
    expect(p.isPremium, false);
    store.send(PurchaseStatus.purchased, BillingService.premiumId);
    await tester.pump();
    expect(p.isPremium, true);
    p.dispose();
    p = PremiumProvider();
    await tester.pump();
    expect(p.isPremium, true);
    await p.setPremium(false);
    expect(p.isPremium, false);
    await p.restorePurchases();
    await tester.pump();
    expect(p.isPremium, true);
    p.dispose();
  });

  testWidgets('Con 200 vasos se muestra el anuncio final salvo compra o espera',
      (tester) async {
    await PersistenceService.setVasoBrindados(200);
    final p = PremiumProvider();
    await tester.pump();
    late InterstitialAd ad;
    var shown = 0;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(instanceManager.channel, (call) async {
      if (call.method == 'loadInterstitialAd') {
        ad = instanceManager.adFor(call.arguments['adId']) as InterstitialAd;
      }
      if (call.method == 'showAdWithoutView') shown++;
      return null;
    });
    void finish() => AdService.showInterstitial(
        source: 'game_finished', isPremium: p.isPremium);
    finish();
    await tester.pump();
    expect(shown, 0);
    ad.adLoadCallback.onAdLoaded(ad);
    await p.setPremium(true);
    finish();
    expect(shown, 0);
    await p.setPremium(false);
    finish();
    await tester.pump();
    expect(shown, 1);
    ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
    await tester.pump();
    ad.adLoadCallback.onAdLoaded(ad);
    finish();
    expect(shown, 1);
    p.dispose();
  });

  for (final goal in [5, 10, 50, 55, 195, 200]) {
    testWidgets(
        'Brindis solo entrega el beneficio de $goal vasos al completar el video',
        (tester) async {
      final before = goal - 1;
      await PersistenceService.setVasoBrindados(before);
      await PersistenceService.setVasoAdsWatched(4);
      final p = PremiumProvider();
      final score = ScoreProvider();
      late RewardedAd ad;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(instanceManager.channel, (call) async {
        if (call.method == 'loadRewardedAd') {
          ad = instanceManager.adFor(call.arguments['adId']) as RewardedAd;
          ad.rewardedAdLoadCallback.onAdLoaded(ad);
        }
        return null;
      });
      await tester.pump();
      await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: p),
            ChangeNotifierProvider.value(value: score)
          ],
          child: MaterialApp(
              home: Builder(
                  builder: (context) => TrucoDialog(
                      marginVertical: 0,
                      content: GameDialogs.buildVasoBody(context))))));
      await tester.pump();
      expect(find.byType(TrucoBannerAd), findsOneWidget);
      expect(
          find.text(before < 50
              ? 'Vasos brindados: $before / 50'
              : 'Vasos brindados: $before'),
          findsOneWidget);
      final button = find.text('VER UN VIDEO');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      expect(p.isPremium, false);
      ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
      await tester.pump();
      expect(await PersistenceService.getVasoBrindados(), before);
      expect(await PersistenceService.getVasoAdsWatched(), 4);
      await tester.tap(button);
      await tester.pump();
      ad.onUserEarnedRewardCallback!(ad, RewardItem(1, 'vaso'));
      await tester.pump();
      await tester.pump();
      expect(await PersistenceService.getVasoBrindados(), goal);
      expect(await PersistenceService.getVasoAdsWatched(), 0);
      expect(p.isPremium, false);
      expect(p.hasPermanentDesigns, goal >= 50);
      expect(p.hasGlobalTempUnlock, goal < 50);
      expect(find.byType(TrucoBannerAd), findsOneWidget);
      expect(
          find.text(goal < 50
              ? 'Vasos brindados: $goal / 50'
              : 'Vasos brindados: $goal'),
          findsOneWidget);
      expect(find.text('0 / 5'), goal < 50 ? findsOneWidget : findsNothing);
      expect(button, findsNothing);
      final premiumMessage = find.text(
          'Ya sos Premium. Cada video completado suma un vaso más a tu contador ❤️');
      expect(premiumMessage, findsNothing);
      if (goal >= 50) {
        store.send(PurchaseStatus.purchased, BillingService.premiumId);
        await tester.pump();
        await tester.pump();
        expect(premiumMessage, findsOneWidget);
        expect(find.byType(TrucoBannerAd), findsNothing);
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
      score.dispose();
      p.dispose();
    });
  }
}
