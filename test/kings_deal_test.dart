import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:truco_pro/models/kings_deal.dart';
import 'package:truco_pro/providers/premium_provider.dart';
import 'package:truco_pro/providers/score_provider.dart';
import 'package:truco_pro/widgets/new_match_dialog.dart';
import 'package:truco_pro/widgets/kings_table.dart';

class _Premium extends ChangeNotifier implements PremiumProvider {
  @override
  bool get isPremium => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  for (final players in [4, 6]) {
    test('Reparte sin repetir cartas ni volver a dar a los reyes ($players)',
        () {
      for (var seed = 0; seed < 200; seed++) {
        final deal = KingsDeal(players, random: Random(seed));
        final seen = <String>{};
        while (!deal.finished) {
          expect(deal.hasKing(deal.next), isFalse);
          expect(seen.add(deal.topCard), isTrue);
          final i = deal.next;
          deal.deal();
          if (!deal.finished) {
            var j = (i + 1) % players;
            while (deal.hasKing(j)) {
              j = (j + 1) % players;
            }
            expect(deal.next, j);
          }
        }
        expect(deal.seats(true).length, players ~/ 2);
        expect(deal.seats(false).length, players ~/ 2);
        deal.deal();
        expect(deal.dealt, seen.length);
      }
    });
  }

  testWidgets('Elegir equipos, repartir y confirmar una partida nueva',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sounds = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = 'xyz.luan/audioplayers';
    for (final suffix in ['.global', '.global/events']) {
      messenger.setMockMethodCallHandler(
          MethodChannel('$channel$suffix'), (_) async => null);
    }
    messenger.setMockMethodCallHandler(const MethodChannel(channel),
        (call) async {
      if (call.method == 'resume') sounds.add(call.arguments['playerId']);
      if (call.method == 'create') {
        messenger.setMockMethodCallHandler(
            MethodChannel('$channel/events/${call.arguments["playerId"]}'),
            (_) async => null);
      }
      return null;
    });
    final score = ScoreProvider();
    final premium = _Premium();

    score.setTeamName('ellos', 'Anterior');
    TeamNames? result;
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: score),
          ChangeNotifierProvider<PremiumProvider>.value(value: premium)
        ],
        child: MaterialApp(
            home: Builder(
                builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () async {
                          result = await NewMatchDialog.open(context);
                        },
                        child: const Text('Abrir')))))));
    Future<void> tap(String title) async {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    await tap('Abrir');
    expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .map((field) => field.controller!.text),
        ['Nosotros', 'Ellos']);
    expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));
    final slider = find.byType(RangeSlider);
    expect(slider, findsNothing);
    await tap('Pica Pica');
    final range = tester.widget<Text>(find.text('·  5 malas a 5 buenas'));
    expect(range.style?.color, score.appTheme.cream.withValues(alpha: .85));
    tester.widget<RangeSlider>(slider).onChanged!(const RangeValues(5, 15));
    await tester.pump();
    expect(find.text('·  5 malas a 15 malas'), findsOneWidget);
    tester.widget<RangeSlider>(slider).onChanged!(const RangeValues(10, 25));
    await tester.pump();
    expect(find.text('·  10 malas a 10 buenas'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(score.picaPicaEnabled, isFalse);
    expect(score.ellosName, 'ANTERIOR');
    await tap('Abrir');
    await tap('Pica Pica');
    expect(tester.widget<RangeSlider>(slider).values, const RangeValues(5, 20));
    tester.widget<RangeSlider>(slider).onChanged!(const RangeValues(10, 25));
    await tester.pump();
    await tap('COMENZAR PARTIDA');
    expect((score.picaPicaStart, score.picaPicaEnd), (10, 25));
    expect(score.picaPicaEnabled, isTrue);
    expect(result, (nosotros: 'NOSOTROS', ellos: 'ELLOS'));
    await tap('Abrir');
    final firstField = find.byType(TextField).first;
    await tester.tap(firstField);
    await tester.pump();
    expect(tester.widget<TextField>(firstField).controller!.selection,
        const TextSelection(baseOffset: 0, extentOffset: 8));
    await tester.enterText(firstField, ' los pibes ');
    await tap('Pica Pica');
    expect(slider, findsNothing);
    await tap('Tirar reyes');
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'TIRAR REYES'))
            .onPressed,
        isNull);
    await tap('4 jugadores');
    await tap('TIRAR REYES');
    expect(find.text('4'), findsOneWidget);
    expect(find.text('5'), findsNothing);
    await tap('Volver');
    await tap('6 jugadores');
    await tap('TIRAR REYES');
    expect(find.text('6'), findsOneWidget);
    final context = tester.element(find.byType(KingsTable));
    await tester.runAsync(() async {
      await Future.wait([
        for (final suit in ['espada', 'oro', 'basto', 'copa'])
          for (final rank in [1, 2, 3, 4, 5, 6, 7, 10, 11, 12])
            precacheImage(
                AssetImage('assets/images/cards/${suit}_$rank.webp'), context)
      ]);
    });
    score.setMuted(true);
    await tester.tap(find.bySemanticsLabel('Repartir una carta'));
    await tester.pumpAndSettle();
    expect(sounds, isEmpty);
    score.setMuted(false);
    await tester.tap(find.bySemanticsLabel('Repartir una carta'));
    await tester.pumpAndSettle();
    expect(
        find.byWidgetPredicate((w) =>
            w is Image &&
            w.image is AssetImage &&
            !(w.image as AssetImage).assetName.endsWith('dorso.webp')),
        findsNWidgets(2));
    expect(sounds, hasLength(1));
    await tester.tap(find.bySemanticsLabel('Repartir una carta'));
    await tester.pump(const Duration(milliseconds: 50));
    await tap('REPARTIR RÁPIDO');
    expect(find.text('Equipos definidos'), findsOneWidget);
    expect(sounds.length, greaterThanOrEqualTo(2));
    expect(find.text('LOS PIBES'), findsOneWidget);
    await tap('COMENZAR PARTIDA');
    expect(score.picaPicaEnabled, isFalse);
    expect(result, (nosotros: 'LOS PIBES', ellos: 'ELLOS'));
    score.setMuted(true);
    final reset = score.triggerReset(names: result);
    await tester.pump(const Duration(milliseconds: 650));
    await reset;
    expect(score.nosotrosName, 'LOS PIBES');
    expect(score.ellosName, 'ELLOS');
    final quick = score.triggerReset();
    await tester.pump(const Duration(milliseconds: 650));
    await quick;
    expect(score.nosotrosName, 'LOS PIBES');
    // Two full passes through the card players must trigger six sounds.
    sounds.clear();
    for (var i = 0; i < 6; i++) {
      await score.audioService.playCard();
    }
    expect(sounds, hasLength(6));
    expect(sounds.take(3).toSet(), hasLength(3));
    expect(sounds.skip(3), orderedEquals(sounds.take(3)));
    await tester.pumpWidget(const SizedBox.shrink());
    score.dispose();
    premium.dispose();
  });
}
