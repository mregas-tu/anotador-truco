import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/kings_deal.dart';
import '../providers/score_provider.dart';
import '../theme/app_theme.dart';
import 'truco_buttons.dart';

class KingsTable extends StatefulWidget {
  const KingsTable(
      {super.key,
      required this.players,
      required this.firstName,
      required this.secondName,
      required this.onStart,
      required this.onBack});
  final int players;
  final String firstName, secondName;
  final VoidCallback onStart, onBack;

  @override
  State<KingsTable> createState() => _KingsTableState();
}

class _KingsTableState extends State<KingsTable>
    with SingleTickerProviderStateMixin {
  late final game = KingsDeal(widget.players);
  late final AnimationController flight;

  @override
  void initState() {
    super.initState();
    flight = AnimationController(vsync: this);
  }

  bool fast = false;
  bool busy = false;
  static const back = 'assets/images/cards/dorso.webp';

  @override
  void dispose() {
    flight.dispose();
    super.dispose();
  }

  Future<void> deal({bool quick = false}) async {
    if (game.finished) return;
    if (busy) {
      if (quick && !fast) setState(() => fast = true);
      return;
    }
    setState(() {
      fast = quick;
      busy = true;
    });
    try {
      do {
        final face = AssetImage('assets/images/cards/${game.topCard}.webp');
        await precacheImage(face, context);
        if (!mounted) return;
        final score = context.read<ScoreProvider>();
        if (!score.isMuted) score.audioService.playCard();
        flight.duration = Duration(milliseconds: fast ? 115 : 320);
        await flight.forward(from: 0).orCancel;
        if (!mounted) return;
        setState(() {
          game.deal();
          flight.reset();
        });
      } while (fast && !game.finished);
      setState(() {
        busy = false;
        fast = false;
      });
    } on TickerCanceled {
      // The player went back during a deal.
    }
  }

  Widget card(String path, double w) => SizedBox(
      width: w,
      height: w * 1.52,
      child: DecoratedBox(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              boxShadow: const [
                BoxShadow(
                    blurRadius: 5, color: Colors.black38, offset: Offset(0, 2))
              ]),
          child: Image.asset(path, fit: BoxFit.fill, gaplessPlayback: true)));

  Widget table(double width, TrucoTheme theme) {
    final w = math.min(58.0, width * .185);
    final h = w * 1.52;
    final height = h * 3 + 54;
    final center = Offset(width / 2, height / 2);
    // Some themes use the same color for both secondary backgrounds.
    final (light, dark) = switch (theme) {
      TrucoTheme.argentinaTheme => (theme.navyLight, theme.navyAccent),
      TrucoTheme.soccerTheme => (theme.navyLight, theme.navy),
      _ => (theme.primaryBackgroundButton, theme.navy),
    };
    final positions = [
      Offset(width * .32, h / 2 + 5),
      if (game.players == 6) Offset(w / 2 + 6, height / 2),
      Offset(width * .32, height - h / 2 - 5),
      Offset(width * .68, height - h / 2 - 5),
      if (game.players == 6) Offset(width - w / 2 - 6, height / 2),
      Offset(width * .68, h / 2 + 5),
    ];
    Widget at(Offset point, Widget child) =>
        Positioned(left: point.dx - w / 2, top: point.dy - h / 2, child: child);
    return SizedBox(
        width: width,
        height: height,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(width * .35),
                      gradient:
                          RadialGradient(radius: .85, colors: [light, dark]),
                      border: Border.all(
                          color: theme.dialogBorderColor ??
                              theme.cream.withValues(alpha: .24),
                          width: 2)))),
          for (var i = 0; i < positions.length; i++)
            at(positions[i], seat(i, w, theme)),
          if (!game.finished) ...[
            at(
                center,
                Semantics(
                    button: true,
                    label: 'Repartir una carta',
                    child: GestureDetector(
                        onTap: busy ? null : () => deal(),
                        child: Stack(clipBehavior: Clip.none, children: [
                          for (final dy in [5.0, 2.5, 0.0])
                            Transform.translate(
                                offset: Offset(0, dy), child: card(back, w)),
                        ])))),
            if (busy)
              AnimatedBuilder(
                  animation: flight,
                  builder: (_, __) {
                    final t = Curves.easeInOut.transform(flight.value);
                    final point = Offset.lerp(center, positions[game.next], t)!;
                    return at(
                        point,
                        IgnorePointer(
                            child: Transform.rotate(
                                angle: math.sin(t * math.pi) * .16,
                                child: Transform.scale(
                                    scaleX: math.cos(t * math.pi).abs(),
                                    child: card(
                                        t < .5
                                            ? back
                                            : 'assets/images/cards/${game.topCard}.webp',
                                        w)))));
                  }),
          ] else
            Center(
                child:
                    Icon(Icons.groups_rounded, size: 44, color: theme.cream)),
        ]));
  }

  Widget seat(int i, double w, TrucoTheme theme) {
    final king = game.hasKing(i);
    final color = king
        ? theme.accentColor
        : !game.finished && game.next == i
            ? theme.cream
            : theme.cream.withValues(alpha: .38);
    final badge = king ? theme.accentColor : theme.navy;
    final ink = badge.computeLuminance() > .18 ? Colors.black : theme.white;
    return SizedBox(
        width: w,
        height: w * 1.52,
        child: Stack(clipBehavior: Clip.none, children: [
          if (game.cards[i] != null)
            card('assets/images/cards/${game.cards[i]}.webp', w),
          Positioned.fill(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: game.cards[i] == null ? Colors.black12 : null,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                          color: color,
                          width: king || game.finished ? 3 : 1.2)))),
          Positioned(
              top: -4,
              left: -6,
              child: CircleAvatar(
                  radius: 11,
                  backgroundColor: badge,
                  child: Text('${i + 1}',
                      style: TextStyle(
                          fontFamily: AppFonts.oswald,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: ink)))),
          if (king)
            Positioned(
                bottom: 0,
                right: 0,
                child: CircleAvatar(
                    radius: 10,
                    backgroundColor: theme.accentColor,
                    child: Icon(Icons.check, size: 15, color: ink))),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ScoreProvider>().appTheme;
    final style = TextStyle(
        fontFamily: AppFonts.oswald, color: theme.cream, fontSize: 15);
    Widget result(String name, bool kings) => Row(children: [
          Icon(Icons.circle,
              size: 10, color: kings ? theme.accentColor : theme.cream),
          const SizedBox(width: 6),
          Expanded(
              child: Text(name,
                  style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(game.seats(kings).join(' · '),
              style: style.copyWith(fontWeight: FontWeight.bold)),
        ]);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(
          game.finished
              ? 'Equipos definidos'
              : 'Los primeros ${game.players ~/ 2} con rey juegan juntos',
          style: style,
          textAlign: TextAlign.center),
      const SizedBox(height: 14),
      LayoutBuilder(
          builder: (_, box) => table(math.min(350, box.maxWidth), theme)),
      const SizedBox(height: 14),
      if (game.finished) ...[
        result(widget.firstName, true),
        result(widget.secondName, false),
        const SizedBox(height: 12),
        PrimaryButton(
            text: 'Comenzar partida',
            width: double.infinity,
            onPressed: widget.onStart),
      ] else ...[
        Text(fast ? 'Repartiendo…' : 'Tocá el mazo para dar una carta',
            style: style),
        const SizedBox(height: 10),
        if (fast)
          SizedBox(
              height: 40,
              child: Center(
                  child: LinearProgressIndicator(
                      color: theme.accentColor, backgroundColor: theme.cream)))
        else
          PrimaryButton(
              text: 'Repartir rápido',
              width: double.infinity,
              onPressed: () => deal(quick: true)),
      ],
      TextButton(onPressed: widget.onBack, child: Text('Volver', style: style)),
    ]);
  }
}
