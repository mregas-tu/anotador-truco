import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truco_pro/models/match_record.dart';
import 'package:truco_pro/models/match_statistics.dart';
import 'package:truco_pro/services/result_share_service.dart';
import 'package:truco_pro/theme/app_theme.dart';
import 'package:truco_pro/widgets/match_summary.dart';

void main() {
  final start = DateTime(2026);
  for (final winner in ['nosotros', 'ellos', 'legacy']) {
    testWidgets('Resumen de partida: $winner', (tester) async {
      final us = winner == 'nosotros';
      final record = MatchRecord(
          id: '1',
          startedAt: start,
          finishedAt: start.add(const Duration(minutes: 24)),
          nosotrosName: 'Nosotros',
          ellosName: 'Ellos',
          nosotrosScore: us ? 30 : 27,
          ellosScore: us ? 27 : 30,
          targetScore: 30,
          hasBuenas: true,
          winner: us ? 'nosotros' : 'ellos',
          events: winner == 'legacy'
              ? []
              : [
                  for (final (a, b, delta, first) in [
                    (0, 8, 8, false),
                    (22, 8, 22, true),
                    (22, 27, 19, false),
                    (30, 27, 8, true)
                  ])
                    MatchPointEvent(
                        team: first == us ? 'nosotros' : 'ellos',
                        delta: delta,
                        timestamp:
                            start.add(Duration(minutes: (a + b) * 24 ~/ 57)),
                        nosotrosTotal: us ? a : b,
                        ellosTotal: us ? b : a)
                ]);
      if (us) {
        final longNames = MatchRecord.fromJson({
          ...record.toJson(),
          'nosotrosName': 'Los reyes del barrio',
          'ellosName': 'Los del otro equipo'
        });
        for (final theme in TrucoTheme.allThemes) {
          await tester.pumpWidget(MaterialApp(
              home: Scaffold(
                  body: SizedBox(
                      width: 220,
                      height: 240,
                      child: MatchSummary(
                          panel: MatchPanel.chart,
                          theme: theme,
                          record: longNames,
                          text: theme.cream,
                          muted: Colors.grey,
                          accent: theme.accentColor)))));
          final chart = find.descendant(
              of: find.byType(MatchSummary),
              matching: find.byType(GestureDetector));
          final center = tester.getCenter(chart);
          await tester.tapAt(center);
          await tester.pump();
          expect(find.text('12:00 · 22 – 8'), findsOneWidget);
          await tester.dragFrom(center, const Offset(-108, 0));
          await tester.pump();
          expect(find.text('Inicio · 0 – 0'), findsOneWidget);
          await tester.dragFrom(center, const Offset(108, 0));
          await tester.pump();
          expect(find.text('24:00 · 30 – 27'), findsOneWidget);
          await tester.tapAt(center + const Offset(108, 0));
          await tester.pump();
          expect(find.text('Evolución de la partida'), findsOneWidget);
        }
        final stats = MatchStatistics(record);
        expect(stats.percentages, [33, 13, 54]);
        expect(stats.changes, 3);
        expect(stats.ties, 3);
        expect(stats.firstPoint, 1);
        expect(stats.firstBuenas, 0);
        expect(stats.buenas(1), const Duration(minutes: 4));
        expect(stats.drought[1], const Duration(minutes: 17));
        final corrected = MatchRecord.fromJson({
          ...record.toJson(),
          'events': [
            for (final e in record.events) e.toJson(),
            MatchPointEvent(
                    team: 'ellos',
                    delta: -1,
                    timestamp: start,
                    nosotrosTotal: 30,
                    ellosTotal: 26)
                .toJson(),
          ]
        });
        expect(MatchStatistics(corrected).streak, [22, 18]);
        expect(MatchStatistics(corrected).malas,
            [const Duration(minutes: 12), const Duration(minutes: 20)]);
        for (final panel in MatchPanel.values) {
          final png = await tester
              .runAsync(() => ResultShareService.renderPanel(record, panel));
          expect(png?.skip(16).take(8), [0, 0, 4, 176, 0, 0, 6, 114]);
          expect(png?.take(4), [137, 80, 78, 71]);
        }
      }
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Center(
                      child: SizedBox(
                          width: 220,
                          child: MatchSummary(
                              panel: MatchPanel.stats,
                              record: record,
                              text: Colors.black,
                              muted: Colors.grey,
                              accent: Colors.green)))))));
      expect(tester.takeException(), isNull);
      if (us) {
        await tester.tap(find.text('Puntos consecutivos'));
        await tester.pumpAndSettle();
        expect(find.textContaining('sin que el rival anotara'), findsOneWidget);
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
      }
      expect(find.text('30'), findsOneWidget);
      expect(find.text('Duración · 24 min'), findsOneWidget);
      expect(find.textContaining('Remontada'), findsNothing);
      expect(find.text('Evolución de la partida'), findsNothing);
      expect(MatchStatistics(record).streak[us ? 0 : 1],
          winner == 'legacy' ? 0 : 22);
    });
  }
}
