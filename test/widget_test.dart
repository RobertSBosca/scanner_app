import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scanner_app/main.dart';
import 'package:scanner_app/themes/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the app opens with the saved theme and locale', (tester) async {
    SharedPreferences.setMockInitialValues({
      'theme': 'standard',
      'themeMode': 'dark',
    });
    final preferences = await SharedPreferences.getInstance();
    // Keep the scanner idle because this test has no native camera.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Barcode Scanner').hitTestable()))
          .colorScheme,
      AppTheme.ember.light.colorScheme,
    );
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpWidget(
      MyApp(preferences: preferences, initialLocale: const Locale('ro')),
    );
    await tester.pumpAndSettle();

    final title = find.text('Cititor Bara de Cod').hitTestable();
    expect(title, findsOneWidget);
    expect(
      Theme.of(tester.element(title)).colorScheme,
      AppTheme.standard.dark.colorScheme,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}
