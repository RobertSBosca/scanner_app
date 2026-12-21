import 'package:material_ui/material_ui.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/networking/connection.dart';
import 'package:scanner_app/screens/connections_screen.dart';
import 'package:scanner_app/screens/home_screen.dart';
import 'package:scanner_app/screens/input_screen.dart';
import 'package:scanner_app/state_management/scan_validation.dart';
import 'package:scanner_app/state_management/tabs_controller.dart';
import 'package:scanner_app/persistance/locale_persistance.dart';
import 'package:scanner_app/themes/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ServerConnection.initializeTls();
  final prefs = await SharedPreferences.getInstance();
  runApp(MyApp(preferences: prefs, initialLocale: await LocaleService.load()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.preferences, this.initialLocale});
  final SharedPreferences? preferences;
  final Locale? initialLocale;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const _serverAddressKey = 'serverAddress';

  late Locale? _locale = widget.initialLocale;
  late final _scanValidation = ScanValidation(widget.preferences);
  late AppTheme _theme = AppTheme.values.firstWhere(
    (t) => t.name == widget.preferences?.getString('theme'),
    orElse: () => AppTheme.ember,
  );
  late ThemeMode _mode = ThemeMode.values.firstWhere(
    (m) => m.name == widget.preferences?.getString('themeMode'),
    orElse: () => ThemeMode.light,
  );

  @override
  void initState() {
    super.initState();
    final address = widget.preferences?.getString(_serverAddressKey);
    if (address != null &&
        ServerConnection.parseServerAddress(address) != null) {
      ServerConnection.changeHost(address);
    }
  }

  Future<bool> _saveServerAddress(String address) async {
    final preferences = widget.preferences;
    if (preferences != null &&
        !await preferences.setString(_serverAddressKey, address)) {
      return false;
    }
    ServerConnection.changeHost(address);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: _theme.light,
      darkTheme: _theme.dark,
      themeMode: _mode,
      themeAnimationDuration: Duration.zero,
      home: Main(
        scanValidation: _scanValidation,
        onSaveServerAddress: _saveServerAddress,
        settings: HomeScreen(
          theme: _theme,
          mode: _mode,
          onThemeChanged: (theme) {
            setState(() => _theme = theme);
            widget.preferences?.setString('theme', theme.name);
          },
          onModeChanged: (mode) {
            setState(() => _mode = mode);
            widget.preferences?.setString('themeMode', mode.name);
          },
          onLocaleChanged: (locale) {
            setState(() => _locale = locale);
            LocaleService.save(locale);
          },
        ),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: _locale,
    );
  }
}

class Main extends StatefulWidget {
  const Main({
    super.key,
    required this.settings,
    required this.scanValidation,
    required this.onSaveServerAddress,
  });
  final HomeScreen settings;
  final ScanValidation scanValidation;
  final Future<bool> Function(String) onSaveServerAddress;

  @override
  State<Main> createState() => _MainState();
}

class _MainState extends State<Main> {
  int _pageIndex = 0;

  @override
  Widget build(BuildContext context) {
    return TabsController(
      selectedIndex: _pageIndex,
      goTo: (i) => setState(() => _pageIndex = i),
      child: IndexedStack(
        index: _pageIndex,
        children: [
          TickerMode(
            enabled: _pageIndex == 0,
            child: InputScreen(scanValidation: widget.scanValidation),
          ),
          TickerMode(enabled: _pageIndex == 1, child: widget.settings),
          TickerMode(
            enabled: _pageIndex == 2,
            child: ConnectionsScreen(
              scanValidation: widget.scanValidation,
              onSaveServerAddress: widget.onSaveServerAddress,
            ),
          ),
        ],
      ),
    );
  }
}
