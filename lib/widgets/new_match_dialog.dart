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
    Widget field(String title, TextEditingController controller) => TextField(
        controller: controller,
        maxLength: 20,
        textCapitalization: TextCapitalization.characters,
        textInputAction:
            controller == us ? TextInputAction.next : TextInputAction.done,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        style: label.copyWith(fontSize: 19),
        decoration: InputDecoration(
            labelText: title,
            labelStyle:
                label.copyWith(color: theme.cream.withValues(alpha: .75)),
            counterText: '',
            enabledBorder: OutlineInputBorder(
                borderSide:
                    BorderSide(color: theme.cream.withValues(alpha: .28)),
                borderRadius: BorderRadius.circular(10)),
            focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: theme.cream),
                borderRadius: BorderRadius.circular(10))));
    return PopScope<TeamNames>(
        canPop: !dealing,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && dealing) setState(() => dealing = false);
        },
        child: TrucoDialog(
            marginVertical: 12,
            marginHorizontal: 16,
            showBanner: false,
            title: dealing ? 'TIRAR REYES' : 'NUEVA PARTIDA',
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
                        field('Equipo 1', us),
                        const SizedBox(height: 16),
                        field('Equipo 2', them),
                        SwitchListTile.adaptive(
                            activeTrackColor: theme.primaryBackgroundButton,
                            contentPadding: EdgeInsets.zero,
                            title: Text('Tirar reyes', style: label),
                            value: kings,
                            onChanged: (v) {
                              FocusScope.of(context).unfocus();
                              setState(() => kings = v);
                            }),
                        if (kings) ...[
                          Row(children: [
                            for (final n in [4, 6])
                              Expanded(
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 3),
                                      child: ChoiceChip(
                                          selected: players == n,
                                          showCheckmark: false,
                                          selectedColor:
                                              theme.primaryBackgroundButton,
                                          backgroundColor: theme.navyLight,
                                          label: Text('$n jugadores',
                                              style: label.copyWith(
                                                  fontSize: 14,
                                                  color: players == n
                                                      ? theme.primaryTextButton
                                                      : theme.cream)),
                                          onSelected: (_) =>
                                              setState(() => players = n)))),
                          ]),
                        ],
                        const SizedBox(height: 14),
                        if (!kings || players != null)
                          PrimaryButton(
                              text: kings ? 'Ir al reparto' : 'Comenzar',
                              onPressed: () {
                                FocusScope.of(context).unfocus();
                                if (kings) {
                                  setState(() => dealing = true);
                                } else {
                                  start();
                                }
                              }),
                        TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text('Cancelar', style: label)),
                      ])));
  }
}
