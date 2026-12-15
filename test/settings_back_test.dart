import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:truco_pro/models/match_record.dart';
import 'package:truco_pro/services/persistence_service.dart';
import 'package:truco_pro/providers/premium_provider.dart';
import 'package:truco_pro/providers/score_provider.dart';
import 'package:truco_pro/widgets/settings_dialog.dart';

void main() {
  testWidgets('device back follows submenu hierarchy before closing settings',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'Truco',
        packageName: 'truco',
        version: '1.0',
        buildNumber: '1',
        buildSignature: '');
    final score = ScoreProvider();
    final premium = PremiumProvider();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: score),
        ChangeNotifierProvider.value(value: premium),
      ],
      child: MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                    body: TextButton(
                      child: const Text('Abrir'),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => Dialog(
                            child: SingleChildScrollView(
                          child: SettingsDialogContent(
                            onThemeLockedTap: (_) {},
                            onPaletteLockedTap: (_) {},
                            onBeanPaletteLockedTap: (_) {},
                            onPremiumTap: () {},
                            onRepeatTutorial: () {},
                            onMoreScorekeepersVisibilityChanged: (_) {},
                          ),
                        )),
                      ),
                    ),
                  ))),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    await PersistenceService.saveCompletedMatch(MatchRecord(
        id: 'test',
        startedAt: now.subtract(const Duration(minutes: 2)),
        finishedAt: now,
        nosotrosName: 'Nosotros',
        ellosName: 'Ellos',
        nosotrosScore: 30,
        ellosScore: 27,
        targetScore: 30,
        hasBuenas: true,
        winner: 'nosotros',
        events: [
          MatchPointEvent(
              team: 'nosotros',
              delta: 1,
              timestamp: now,
              nosotrosTotal: 30,
              ellosTotal: 27)
        ]));
    await tester.tap(find.text('HISTORIAL DE PARTIDAS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 BUENAS'));
    await tester.pumpAndSettle();
    expect(find.text('GANÓ NOSOTROS'), findsOneWidget);
    expect(find.text('12 BUENAS'), findsOneWidget);
    await tester.tap(find.text('Gráfico'));
    await tester.pumpAndSettle();
    expect(find.text('Evolución de la partida'), findsOneWidget);
    expect(find.text('COMPARTIR GRÁFICO'), findsOneWidget);
    expect(find.text('ELIMINAR PARTIDA'), findsNothing);
    await tester.drag(
        find.text('Evolución de la partida'), const Offset(-140, 0));
    await tester.pumpAndSettle();
    expect(find.text('COMPARTIR ESTADÍSTICAS'), findsOneWidget);
    expect(find.text('Puntos consecutivos'), findsOneWidget);
    final share = find.text('COMPARTIR ESTADÍSTICAS');
    final before = tester.getCenter(share);
    final header = tester.getCenter(find.text('Duración · 2 min'));
    await tester.drag(find.text('Puntos consecutivos'), const Offset(0, -650));
    await tester.pumpAndSettle();
    expect(tester.getCenter(share), before);
    expect(tester.getCenter(find.text('Duración · 2 min')), header);
    expect(find.text('Máxima diferencia a favor').hitTestable(), findsNothing);
    expect(find.text('Dominio de la partida').hitTestable(), findsOneWidget);
    expect(find.text('Evolución de la partida'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('COMPARTIR RESULTADO'), findsOneWidget);
    expect(find.text('ELIMINAR PARTIDA'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Gráfico'), findsNothing);
    expect(find.text('15 BUENAS'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('DISEÑO'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('AJUSTES'), findsOneWidget);
    expect(find.byType(SettingsDialogContent), findsOneWidget);

    await tester.tap(find.text('AYUDA Y SOPORTE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('VALORES Y SEÑAS'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('AYUDA Y SOPORTE'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('AJUSTES'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsDialogContent), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    score.dispose();
    premium.dispose();
  });
}
