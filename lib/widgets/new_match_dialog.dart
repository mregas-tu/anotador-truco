import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/score_provider.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';
import 'pica_pica_range.dart';
import 'kings_table.dart';
import 'truco_buttons.dart';
import 'truco_dialog.dart';

typedef TeamNames = ({String nosotros, String ellos});

class NewMatchDialog extends StatefulWidget {
  const NewMatchDialog({super.key});

  static Future<TeamNames?> open(BuildContext context) => showDialog<TeamNames>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: const NewMatchDialog(),
          ));

  @override
  State<NewMatchDialog> createState() => _NewMatchDialogState();
}

class _NewMatchDialogState extends State<NewMatchDialog> {
  final us = TextEditingController(text: 'Nosotros');
  final them = TextEditingController(text: 'Ellos');
  bool? pendingPica;
  (int, int)? pendingRange;
  bool kings = false;
  int? players;
  bool dealing = false;

  @override
  void dispose() {
    us.dispose();
    them.dispose();
    super.dispose();
  }

  TeamNames get names {
    String read(TextEditingController c, String fallback) =>
        c.text.trim().isEmpty ? fallback : c.text.trim().toUpperCase();
    return (nosotros: read(us, 'NOSOTROS'), ellos: read(them, 'ELLOS'));
  }

  void start() {
    final score = context.read<ScoreProvider>();
    final enabled = pendingPica;
    if (enabled != null &&
        score.currentGameMode.totalPoints >= 30 &&
        enabled != score.picaPicaEnabled) {
      score.setPicaPicaEnabled(enabled);
      AnalyticsService.logPicaPicaToggled(enabled);
    }
    final range = pendingRange;
    if (range != null &&
        score.picaPicaEnabled &&
        score.currentGameMode.totalPoints >= 30) {
      score.setPicaPicaRange(range.$1, range.$2);
    }
    Navigator.pop(context, names);
  }

  @override
  Widget build(BuildContext context) {
    final score = context.watch<ScoreProvider>();
    final theme = score.appTheme;
    final pica = pendingPica ?? score.picaPicaEnabled;
    final milestone = score.currentGameMode.milestone;
    String picaScore(int points) =>
        points <= milestone ? '$points malas' : '${points - milestone} buenas';

    final from = pendingRange?.$1 ?? score.picaPicaStart;
    final to = pendingRange?.$2 ?? score.picaPicaEnd;
    final label = TextStyle(
        fontFamily: AppFonts.oswald, color: theme.cream, fontSize: 16);
    final border = theme.cream.withValues(alpha: .42);
    final separator =
        Divider(height: 12, thickness: 1, color: theme.dialogSeparator);
    Widget field(String title, TextEditingController controller) => Expanded(
        child: Semantics(
            label: title,
            child: Center(
                child: IntrinsicWidth(
                    child: TextField(
              controller: controller,
              maxLength: 20,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              textInputAction: controller == us
                  ? TextInputAction.next
                  : TextInputAction.done,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              onTap: () {
                if (controller.text == title) {
                  controller.selection = TextSelection(
                      baseOffset: 0, extentOffset: controller.text.length);
                }
              },
              cursorColor: theme.cream,
              style:
                  label.copyWith(fontSize: 19, fontWeight: FontWeight.normal),
              decoration: InputDecoration(
                counterText: '',
                hintText: title,
                hintStyle:
                    label.copyWith(color: theme.cream.withValues(alpha: .7)),
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: Icon(Icons.edit_outlined,
                        size: 13, color: theme.cream.withValues(alpha: .65))),
                suffixIconConstraints: const BoxConstraints.tightFor(width: 18),
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            )))));
    void toggleKings(bool value) {
      FocusScope.of(context).unfocus();
      setState(() => kings = value);
    }

    Widget option(
            {required String title,
            String? detail,
            required bool value,
            required ValueChanged<bool> onChanged}) =>
        MergeSemantics(
            child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onChanged(!value),
                child: Row(children: [
                  Expanded(
                      child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                        Text(title,
                            style: label.copyWith(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        if (detail != null)
                          Text(detail,
                              style: label.copyWith(
                                  fontSize: 14,
                                  color: theme.cream.withValues(alpha: .85))),
                      ])),
                  Switch(
                      value: value,
                      onChanged: onChanged,
                      activeTrackColor: theme.primaryBackgroundButton,
                      activeThumbColor: theme.primaryTextButton,
                      inactiveTrackColor: theme.cream.withValues(alpha: .14),
                      inactiveThumbColor: theme.cream,
                      trackOutlineColor: WidgetStatePropertyAll(border)),
                ])));

    return PopScope<TeamNames>(
        canPop: !dealing,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && dealing) setState(() => dealing = false);
        },
        child: TrucoDialog(
            marginVertical: 12,
            marginHorizontal: 16,
            showBanner: false,
            title: dealing ? 'TIRAR REYES' : null,
            content: dealing
                ? KingsTable(
                    players: players!,
                    firstName: names.nosotros,
                    secondName: names.ellos,
                    onStart: start,
                    onBack: () => setState(() => dealing = false))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        Stack(alignment: Alignment.center, children: [
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 40),
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('NUEVA PARTIDA',
                                      style: label.copyWith(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold)))),
                          Align(
                              alignment: Alignment.centerRight,
                              child: IconButton(
                                  tooltip: 'Cerrar',
                                  onPressed: () => Navigator.pop(context),
                                  icon: Icon(Icons.close, color: theme.cream))),
                        ]),
                        const SizedBox(height: 6),
                        Row(children: [
                          field('Nosotros', us),
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text('VS',
                                  style: label.copyWith(
                                      color: theme.cream.withValues(alpha: .7),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14))),
                          field('Ellos', them),
                        ]),
                        separator,
                        if (score.currentGameMode.totalPoints >= 30) ...[
                          option(
                              title: 'Pica Pica',
                              value: pica,
                              detail: pica
                                  ? '·  ${picaScore(from)} a ${picaScore(to)}'
                                  : null,
                              onChanged: (value) {
                                FocusScope.of(context).unfocus();
                                setState(() => pendingPica = value);
                              }),
                          if (pica)
                            PicaPicaRange(
                              showLabels: false,
                              theme: theme,
                              maxPoints: score.currentGameMode.totalPoints,
                              start: from,
                              end: to,
                              onChanged: (from, to) =>
                                  setState(() => pendingRange = (from, to)),
                            ),
                          separator,
                        ],
                        option(
                            title: 'Tirar reyes',
                            value: kings,
                            onChanged: toggleKings),
                        AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: !kings
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: Row(children: [
                                      for (final n in [4, 6]) ...[
                                        if (n == 6) const SizedBox(width: 10),
                                        Expanded(
                                            child: Semantics(
                                                selected: players == n,
                                                child: OutlinedButton(
                                                  style: OutlinedButton.styleFrom(
                                                      backgroundColor: players == n
                                                          ? theme
                                                              .primaryBackgroundButton
                                                          : Colors.transparent,
                                                      foregroundColor: players == n
                                                          ? theme
                                                              .primaryTextButton
                                                          : theme.cream,
                                                      side: BorderSide(
                                                          color: players == n
                                                              ? theme.cream
                                                              : border),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 6),
                                                      shape:
                                                          RoundedRectangleBorder(
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          10))),
                                                  onPressed: () => setState(
                                                      () => players = n),
                                                  child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Text(
                                                          '$n jugadores',
                                                          style: TextStyle(
                                                              fontWeight:
                                                                  players == n
                                                                      ? FontWeight
                                                                          .w500
                                                                      : FontWeight
                                                                          .w400,
                                                              fontFamily:
                                                                  AppFonts
                                                                      .oswald,
                                                              fontSize: 15))),
                                                ))),
                                      ]
                                    ]))),
                        const SizedBox(height: 24),
                        PrimaryButton(
                            height: 50,
                            fontSize: 17,
                            text: kings ? 'Tirar reyes' : 'Comenzar partida',
                            onPressed: kings && players == null
                                ? null
                                : () {
                                    FocusScope.of(context).unfocus();
                                    if (kings) {
                                      setState(() => dealing = true);
                                    } else {
                                      start();
                                    }
                                  }),
                      ])));
  }
}
