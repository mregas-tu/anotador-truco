import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:truco_pro/providers/premium_provider.dart';
import 'package:truco_pro/services/persistence_service.dart';

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  setUp(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });
  for (final count in [55, 199, 200, 500]) {
    testWidgets('$count vasos conservan diseños sin activar Premium',
        (tester) async {
      await PersistenceService.setVasoBrindados(count - 1);
      var premium = PremiumProvider();
      await tester.pump();
      expect(await premium.recordFilledGlass(), count);
      expect(premium.isPremium, isFalse);
      premium.dispose();
      premium = PremiumProvider();
      await tester.pump();
      expect(premium.isPremium, isFalse);
      expect(premium.hasPermanentDesigns, isTrue);
      await premium.setPremium(true);
      expect(premium.isPremium, isTrue);
      await premium.setPremium(false);
      expect(premium.isPremium, isFalse);
      expect(premium.isPaletteUnlocked(6), isTrue);
      premium.dispose();
    });
  }

  testWidgets('Cada tanda suma 24 horas al plazo activo incluso al reiniciar',
      (tester) async {
    var premium = PremiumProvider();
    await tester.pump();
    const day = Duration(hours: 24);
    await premium.extendGlobalTempUnlock(day);
    expect(premium.hasGlobalTempUnlock, isTrue);
    premium.dispose();
    premium = PremiumProvider();
    await tester.pump();
    await premium.extendGlobalTempUnlock(day);
    final hours =
        int.parse(premium.getGlobalTempUnlockRemaining()!.split(':').first);
    expect(hours, inInclusiveRange(47, 48));
    premium.dispose();
  });

  testWidgets('50 vasos desbloquean solo diseños y se conservan al reiniciar',
      (tester) async {
    await PersistenceService.setVasoBrindados(49);
    var premium = PremiumProvider();
    await tester.pump();
    expect(premium.hasPermanentDesigns, isFalse);
    expect(premium.isThemeUnlocked('OTRO'), isFalse);
    expect(premium.isPaletteUnlocked(6), isFalse);
    expect(premium.isBeanPaletteUnlocked(6), isFalse);
    await premium.unlockTemporarily('palette_6');
    expect(premium.getRemainingTime('palette_6'), isNotNull);
    await premium.extendGlobalTempUnlock(const Duration(hours: 24));
    expect(premium.hasGlobalTempUnlock, isTrue);
    expect(await premium.recordFilledGlass(), 50);
    void check() {
      expect(premium.hasPermanentDesigns, isTrue);
      expect(premium.isThemeUnlocked('OTRO'), isTrue);
      expect(premium.isPaletteUnlocked(6), isTrue);
      expect(premium.isBeanPaletteUnlocked(6), isTrue);
      expect(premium.getRemainingTime('palette_6'), isNull);
      expect(premium.hasGlobalTempUnlock, isFalse);
      expect(premium.isPremium, isFalse);
      expect(premium.isUnlocked('other'), isFalse);
    }

    check();
    premium.dispose();
    premium = PremiumProvider();
    await tester.pump();
    check();
    expect(await premium.recordFilledGlass(), 51);
    check();
    premium.dispose();
  });
}
