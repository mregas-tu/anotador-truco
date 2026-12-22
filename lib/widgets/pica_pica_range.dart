import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PicaPicaRange extends StatelessWidget {
  const PicaPicaRange(
      {super.key,
      this.showLabels = true,
      required this.theme,
      required this.maxPoints,
      required this.start,
      required this.end,
      required this.onChanged});
  final bool showLabels;
  final TrucoTheme theme;
  final int maxPoints, start, end;
  final void Function(int, int)? onChanged;

  @override
  Widget build(BuildContext context) => Column(children: [
        if (showLabels)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final title in ['DESDE: $start', 'HASTA: $end'])
                  Flexible(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(title,
                              style: TextStyle(
                                  fontFamily: AppFonts.caminito,
                                  fontSize: 14,
                                  color: theme.cream)))),
              ],
            ),
          ),
        SizedBox(
            height: showLabels ? null : 48,
            child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: theme.cream,
                  inactiveTrackColor: theme.slate.withValues(alpha: 0.1),
                  thumbColor: theme.cream,
                  overlayColor: theme.cream.withValues(alpha: 0.1),
                  rangeThumbShape:
                      const RoundRangeSliderThumbShape(enabledThumbRadius: 8),
                  activeTickMarkColor: theme.cream,
                  inactiveTickMarkColor: Colors.transparent,
                ),
                child: RangeSlider(
                  padding: showLabels
                      ? null
                      : const EdgeInsets.symmetric(horizontal: 12),
                  values: RangeValues(
                    start.toDouble(),
                    end.toDouble(),
                  ),
                  min: 0,
                  max: maxPoints.toDouble(),
                  divisions: maxPoints ~/ 5,
                  onChanged: onChanged == null
                      ? null
                      : (values) {
                          final from = values.start.round();
                          final to = values.end.round();
                          if (to - from >= 5) onChanged!(from, to);
                        },
                ))),
      ]);
}
