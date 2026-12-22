import 'package:flutter_test/flutter_test.dart';
import 'package:truco_pro/theme/app_theme.dart';

void main() {
  for (final theme in TrucoTheme.allThemes) {
    test('Los equipos usan el texto y el acento de ${theme.name}', () {
      expect(theme.nosotrosColor, theme.cream);
      expect(theme.ellosColor, theme.accentColor);
      expect(theme.nosotrosColor, isNot(theme.ellosColor));
    });
  }
}
