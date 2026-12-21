import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/screens/home_screen.dart';
import 'package:scanner_app/state_management/tabs_controller.dart';
import 'package:scanner_app/themes/app_theme.dart';

void main() {
  testWidgets('Home reports language, palette and brightness choices', (
    tester,
  ) async {
    Locale? locale;
    AppTheme? theme;
    ThemeMode? mode;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TabsController(
          selectedIndex: 1,
          goTo: (_) {},
          child: HomeScreen(
            theme: AppTheme.standard,
            mode: ThemeMode.system,
            onThemeChanged: (value) => theme = value,
            onModeChanged: (value) => mode = value,
            onLocaleChanged: (value) => locale = value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Română'));
    await tester.tap(find.text('Ember'));
    await tester.scrollUntilVisible(find.text('Dark').hitTestable(), 100);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').hitTestable());
    expect(locale, const Locale('ro'));
    expect(theme, AppTheme.ember);
    expect(mode, ThemeMode.dark);
    expect(AppTheme.ember.light.brightness, Brightness.light);
    expect(AppTheme.ember.dark.brightness, Brightness.dark);
  });
}
