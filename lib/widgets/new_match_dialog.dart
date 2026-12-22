import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/score_provider.dart';
import '../theme/app_theme.dart';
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

  void start() => Navigator.pop(context, names);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ScoreProvider>().appTheme;
    final label = TextStyle(
        fontFamily: AppFonts.oswald, color: theme.cream, fontSize: 16);
    final border = theme.cream.withValues(alpha: .42);
    Widget field(String title, TextEditingController controller) => Expanded(
        child: Semantics(
            label: title,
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
              style: label.copyWith(fontSize: 18),
              decoration: InputDecoration(
                counterText: '',
                hintText: title,
                hintStyle:
                    label.copyWith(color: theme.cream.withValues(alpha: .7)),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon:
                    Icon(Icons.edit_outlined, size: 15, color: theme.cream),
                suffixIconConstraints: const BoxConstraints(minWidth: 18),
                enabledBorder:
                    UnderlineInputBorder(borderSide: BorderSide(color: border)),
                focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: theme.cream, width: 2)),
              ),
            )));
    void toggleKings(bool value) {
      FocusScope.of(context).unfocus();
      setState(() => kings = value);
    }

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
                        const SizedBox(height: 14),
                        Row(children: [
                          field('Nosotros', us),
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text('VS',
                                  style: label.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14))),
                          field('Ellos', them),
                        ]),
                        Divider(
                            height: 44,
                            color: theme.cream.withValues(alpha: .22)),
                        MergeSemantics(
                            child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => toggleKings(!kings),
                                child: Row(children: [
                                  const _KingCards(),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text('Tirar reyes',
                                            style: label.copyWith(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold)),
                                        Text('Sorteá quién juega con quién.',
                                            style:
                                                label.copyWith(fontSize: 13)),
                                      ])),
                                  Switch(
                                      value: kings,
                                      onChanged: toggleKings,
                                      activeTrackColor:
                                          theme.primaryBackgroundButton,
                                      activeThumbColor: theme.primaryTextButton,
                                      inactiveTrackColor:
                                          theme.cream.withValues(alpha: .14),
                                      inactiveThumbColor: theme.cream,
                                      trackOutlineColor:
                                          WidgetStatePropertyAll(border)),
                                ]))),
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
                                                          style: const TextStyle(
                                                              fontFamily:
                                                                  AppFonts
                                                                      .oswald,
                                                              fontSize: 15))),
                                                ))),
                                      ]
                                    ]))),
                        const SizedBox(height: 24),
                        if (!kings || players != null)
                          PrimaryButton(
                              height: 50,
                              fontSize: 17,
                              text: kings ? 'Tirar reyes' : 'Comenzar partida',
                              onPressed: () {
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

class _KingCards extends StatelessWidget {
  const _KingCards();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          width: 52,
          height: 58,
          child: Stack(alignment: Alignment.center, children: [
            for (final (suit, offset, angle) in [
              ('espada', -8.0, -.23),
              ('oro', 8.0, .18)
            ])
              Transform.translate(
                  offset: Offset(offset, 0),
                  child: Transform.rotate(
                      angle: angle,
                      child: Image.asset('assets/images/cards/${suit}_12.png',
                          width: 30))),
          ])));
}
