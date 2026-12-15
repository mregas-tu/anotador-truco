import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../models/match_statistics.dart';
import '../theme/app_theme.dart';

enum MatchPanel {
  result('Resultado'),
  chart('Gráfico'),
  stats('Estadísticas');

  final String title;
  const MatchPanel(this.title);
}

class MatchSummary extends StatelessWidget {
  final TrucoTheme theme;
  final bool forSharing;
  final MatchPanel panel;
  final MatchRecord record;
  final Color text, muted, accent;

  const MatchSummary(
      {super.key,
      this.forSharing = false,
      this.theme = TrucoTheme.navyTheme,
      required this.record,
      required this.panel,
      required this.text,
      required this.muted,
      required this.accent});

  String _duration(Duration? elapsed) {
    if (elapsed == null) return "—";
    if (elapsed.isNegative) return '—';
    if (elapsed == Duration.zero) return '0 min';
    if (elapsed.inMinutes == 0) return '< 1 min';
    if (elapsed.inHours == 0) return '${elapsed.inMinutes} min';
    return '${elapsed.inHours} h ${elapsed.inMinutes % 60} min';
  }

  @override
  Widget build(BuildContext context) {
    final usColor = theme.malas;
    final themColor = theme.buenas;
    final usWon = record.winner == 'nosotros';
    final label =
        TextStyle(fontFamily: AppFonts.oswald, color: muted, fontSize: 13);
    Widget team(String name, int score, Color color, bool won) => Expanded(
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.circle, color: color, size: 10),
              const SizedBox(width: 5),
              Flexible(
                  child: Text(forSharing ? name.toUpperCase() : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: label.copyWith(color: text, fontSize: 16))),
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (won) Icon(Icons.emoji_events, color: accent, size: 18),
              Text('$score',
                  style: label.copyWith(
                      color: won ? accent : text,
                      fontFamily:
                          forSharing ? AppFonts.caminito : AppFonts.oswald,
                      fontSize: forSharing ? 36 : 28,
                      fontWeight: FontWeight.bold)),
            ]),
          ]),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (panel != MatchPanel.stats || record.events.isEmpty) ...[
        Semantics(
            label: 'Ganó ${record.winnerName}',
            child: Row(children: [
              team(record.nosotrosName, record.nosotrosScore, usColor, usWon),
              Text('VS', style: label),
              team(record.ellosName, record.ellosScore, themColor, !usWon),
            ])),
        Divider(height: 28, color: muted.withValues(alpha: .25))
      ],
      if (panel == MatchPanel.stats)
        ..._stats(label, usColor, themColor)
      else if (record.events.isNotEmpty) ...[
        if (!forSharing) ...[
          Text('Evolución de la partida',
              style: label.copyWith(color: text, fontSize: 16)),
          const SizedBox(height: 14)
        ],
        CustomPaint(
            size: const Size(double.infinity, 150),
            painter: _ScoreChart(record, usColor, themColor, muted)),
        Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Inicio', style: label),
                  Text('Fin', style: label)
                ])),
        const SizedBox(height: 14),
      ],
    ]);
  }

  List<Widget> _stats(TextStyle label, Color usColor, Color themColor) {
    final stats = MatchStatistics(record);
    final names = [record.nosotrosName, record.ellosName];
    final scores = [record.nosotrosScore, record.ellosScore];
    final value = label.copyWith(color: text, fontSize: forSharing ? 14 : 15);
    final pct = stats.percentages;
    final colors = [usColor, muted, themColor];
    String rate(int i) => stats.duration.inMilliseconds <= 0
        ? '—'
        : (scores[i] * 60000 / stats.duration.inMilliseconds)
            .toStringAsFixed(2)
            .replaceAll('.', ',');
    Widget help(String title, String explanation) {
      if (forSharing) return Text(title, style: label);
      return Tooltip(
          message: explanation,
          triggerMode: TooltipTriggerMode.tap,
          showDuration: const Duration(seconds: 5),
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(child: Text(title, style: label)),
                const SizedBox(width: 4),
                Icon(Icons.info_outline, size: 14, color: muted),
              ])));
    }

    Widget row(String title, String hint, String Function(int) format) =>
        Padding(
            padding: EdgeInsets.symmetric(vertical: forSharing ? 1 : 2),
            child: Row(children: [
              Expanded(flex: 5, child: help(title, hint)),
              for (var i = 0; i < 2; i++)
                Expanded(
                    flex: 3,
                    child: Center(
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child:
                                Text(format(i), style: value, maxLines: 1)))),
            ]));
    Widget detail(String title, String hint, String result) => Row(children: [
          Expanded(flex: 3, child: help(title, hint)),
          Expanded(
              flex: 2,
              child: Text(result,
                  style: value,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis))
        ]);
    final divider = Divider(
        height: forSharing ? 10 : 20, color: muted.withValues(alpha: .3));
    final rows = <Widget>[
      row(
          'Máxima diferencia a favor',
          'La mayor cantidad de puntos de ventaja que tuvo cada equipo.',
          (i) => '${stats.lead[i]}'),
      row(
          'Puntos consecutivos',
          'La mayor cantidad de puntos que sumó cada equipo sin que el rival anotara.',
          (i) => '${stats.streak[i]}'),
      if (record.hasBuenas) ...[
        row(
            'Tiempo en malas',
            'Desde el inicio hasta llegar a buenas o hasta el final si no llegó.',
            (i) => _duration(stats.malas[i] ?? stats.duration)),
        row(
            'Tiempo en buenas',
            'Desde que llegó a buenas hasta el final. El guion indica que no llegó.',
            (i) => _duration(stats.buenas(i))),
      ],
      row('Tiempo ganando', 'Tiempo total con más puntos que el rival.',
          (i) => _duration(stats.winning[i])),
      row('Puntos por minuto',
          'Puntaje final dividido por los minutos que duró la partida.', rate),
      row(
          'Mayor sequía',
          'Mayor tiempo sin sumar puntos, incluidos el inicio y el final.',
          (i) => _duration(stats.drought[i])),
      divider,
      detail(
          'Cambios de líder',
          'Veces que un equipo pasó a ganar después de que el rival estuviera arriba.',
          '${stats.changes}'),
      detail(
          'Empates',
          'Veces que se igualó el marcador, sin contar el 0 a 0 inicial.',
          '${stats.ties}'),
      if (stats.firstPoint != null)
        detail('Primer punto', 'Equipo que abrió el marcador.',
            names[stats.firstPoint!]),
      if (stats.firstBuenas != null)
        detail(
            'Primero en buenas',
            'Equipo que llegó antes a la mitad del puntaje objetivo.',
            names[stats.firstBuenas!]),
      if (pct.isNotEmpty) ...[
        divider,
        help('Dominio de la partida',
            'Porcentaje del tiempo con cada equipo en ventaja o con el marcador empatado, incluido el 0 a 0.'),
        const SizedBox(height: 5),
        ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Row(children: [
              for (var i = 0; i < 3; i++)
                if (pct[i] > 0)
                  Expanded(
                      flex: pct[i],
                      child: Container(height: 8, color: colors[i]))
            ])),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 0; i < 3; i++)
            Flexible(
                flex: i == 1 ? 3 : 1,
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${i == 1 ? "Empate " : ""}${pct[i]}%',
                        style: value.copyWith(color: colors[i]))))
        ]),
      ],
    ];
    return [
      Text('Duración · ${_duration(stats.duration)}', style: value),
      if (record.events.isNotEmpty) ...[
        const SizedBox(height: 6),
        Row(children: [
          const Spacer(flex: 5),
          for (var i = 0; i < 2; i++)
            Expanded(
                flex: 3,
                child: Column(children: [
                  Text(names[i],
                      style:
                          value.copyWith(color: i == 0 ? usColor : themColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text('${scores[i]}',
                      style: value.copyWith(
                          fontFamily: AppFonts.caminito, fontSize: 22))
                ]))
        ]),
        Divider(
            height: forSharing ? 8 : 12,
            thickness: 1,
            color: muted.withValues(alpha: .42)),
        if (forSharing)
          ...rows
        else
          Flexible(
              child: SingleChildScrollView(
                  primary: false,
                  child:
                      Column(mainAxisSize: MainAxisSize.min, children: rows))),
      ]
    ];
  }
}

class _ScoreChart extends CustomPainter {
  final MatchRecord record;
  final Color usColor, themColor, muted;
  _ScoreChart(this.record, this.usColor, this.themColor, this.muted);

  @override
  void paint(Canvas canvas, Size size) {
    final events = record.events;
    final step = math.max(1, (record.targetScore / 5).ceil());
    final plot = Rect.fromLTRB(26, 8, size.width - 5, size.height - 8);
    double y(int score) => plot.bottom - plot.height * score / (5 * step);
    final grid = Paint()..color = muted.withValues(alpha: .24);
    for (int i = 0; i <= 5; i++) {
      final score = i * step;
      final tick = TextPainter(
          text: TextSpan(
              text: '$score',
              style: TextStyle(
                  fontFamily: AppFonts.oswald, color: muted, fontSize: 11)),
          textDirection: TextDirection.ltr)
        ..layout();
      tick.paint(canvas,
          Offset(plot.left - 7 - tick.width, y(score) - tick.height / 2));
      tick.dispose();
      canvas.drawLine(
          Offset(plot.left, y(score)), Offset(plot.right, y(score)), grid);
    }
    void line(Color color, int Function(MatchPointEvent) score) {
      final path = Path()..moveTo(plot.left, plot.bottom);
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round;
      var end = plot.bottomLeft;
      for (int i = 0; i < events.length; i++) {
        end = Offset(plot.left + plot.width * (i + 1) / events.length,
            y(score(events[i])));
        path.lineTo(end.dx, end.dy);
        if (plot.width / events.length >= 10) {
          canvas.drawCircle(end, 2.4, paint);
        }
      }
      canvas.drawCircle(end, 4, paint);
      canvas.drawPath(path, paint..style = PaintingStyle.stroke);
    }

    line(usColor, (e) => e.nosotrosTotal);
    line(themColor, (e) => e.ellosTotal);
  }

  @override
  bool shouldRepaint(_ScoreChart old) =>
      old.record != record ||
      old.usColor != usColor ||
      old.themColor != themColor ||
      old.muted != muted;
}
