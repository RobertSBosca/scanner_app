import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/themes/app_theme.dart';
import 'package:scanner_app/widgets/language_selector.dart';
import 'package:scanner_app/widgets/navbar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.theme,
    required this.mode,
    required this.onThemeChanged,
    required this.onModeChanged,
    required this.onLocaleChanged,
  });

  final AppTheme theme;
  final ThemeMode mode;
  final ValueChanged<AppTheme> onThemeChanged;
  final ValueChanged<ThemeMode> onModeChanged;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _pageKey = GlobalKey();
  ui.Image? _outgoingPage;
  late final _fade =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 220),
      )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed) {
          setState(() {
            _outgoingPage?.dispose();
            _outgoingPage = null;
          });
        }
      });

  ThemeData _themeFor(AppTheme palette, ThemeMode mode) {
    final isDark = switch (mode) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    return isDark ? palette.dark : palette.light;
  }

  bool get _canAnimate =>
      TickerMode.valuesOf(context).enabled &&
      !MediaQuery.disableAnimationsOf(context);

  void _changeAppearance(
    AppTheme palette,
    ThemeMode mode,
    VoidCallback update,
  ) {
    if (palette == widget.theme && mode == widget.mode) return;

    final themeChanges =
        _themeFor(palette, mode) != _themeFor(widget.theme, widget.mode);
    final boundary = _pageKey.currentContext?.findRenderObject();
    if (themeChanges &&
        _outgoingPage == null &&
        _canAnimate &&
        boundary is RenderRepaintBoundary &&
        boundary.attached &&
        boundary.hasSize &&
        !boundary.debugNeedsPaint &&
        !boundary.size.isEmpty) {
      // Paint the new theme once and fade the previous frame above it.
      final image = boundary.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
      setState(() => _outgoingPage = image);
      _fade.reverse(from: 1);
    }
    update();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final canAnimate = _canAnimate;
    if (_outgoingPage != null && !canAnimate) {
      _fade.value = 0;
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    _outgoingPage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outgoingPage = _outgoingPage;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _pageKey, child: _buildPage(context)),
        if (outgoingPage != null)
          IgnorePointer(
            child: FadeTransition(
              opacity: _fade,
              child: RawImage(image: outgoingPage, fit: BoxFit.fill),
            ),
          ),
      ],
    );
  }

  Widget _buildPage(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(labels.home)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _section(
                context,
                Icons.language,
                labels.languageSelector,
                LanguageSelector(onChanged: widget.onLocaleChanged),
              ),
              const SizedBox(height: 12),
              _section(
                context,
                Icons.palette_outlined,
                labels.themeSelector,
                Column(
                  children: [
                    for (final palette in AppTheme.values)
                      ListTile(
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: (dark ? palette.dark : palette.light)
                              .colorScheme
                              .primary,
                          foregroundColor: (dark ? palette.dark : palette.light)
                              .colorScheme
                              .onPrimary,
                          child: Icon(switch (palette) {
                            AppTheme.standard => Icons.auto_awesome,
                            AppTheme.ember => Icons.local_fire_department,
                            AppTheme.neutral => Icons.tonality,
                          }, size: 19),
                        ),
                        title: Text(switch (palette) {
                          AppTheme.standard => labels.defaultTheme,
                          AppTheme.ember => 'Ember',
                          AppTheme.neutral => labels.neutralTheme,
                        }),
                        selected: palette == widget.theme,
                        trailing: Icon(
                          palette == widget.theme
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                        ),
                        onTap: () => _changeAppearance(
                          palette,
                          widget.mode,
                          () => widget.onThemeChanged(palette),
                        ),
                      ),
                    const Divider(height: 28),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final option in [
                          (
                            ThemeMode.system,
                            Icons.brightness_auto,
                            labels.systemMode,
                          ),
                          (ThemeMode.light, Icons.light_mode, labels.lightMode),
                          (ThemeMode.dark, Icons.dark_mode, labels.darkMode),
                        ])
                          ChoiceChip(
                            avatar: Icon(option.$2, size: 18),
                            label: Text(option.$3),
                            selected: widget.mode == option.$1,
                            onSelected: (_) => _changeAppearance(
                              widget.theme,
                              option.$1,
                              () => widget.onModeChanged(option.$1),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Navbar(),
    );
  }

  Widget _section(
    BuildContext context,
    IconData icon,
    String title,
    Widget child,
  ) {
    final style = Theme.of(context);
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
              child: Row(
                children: [
                  Icon(icon, color: style.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title, style: style.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
