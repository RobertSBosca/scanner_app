import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key, required this.onChanged});
  final ValueChanged<Locale> onChanged;

  static const languages = [
    (code: 'en', flag: FlagsCode.GB, name: 'English'),
    (code: 'ro', flag: FlagsCode.RO, name: 'Română'),
  ];

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final lang in languages)
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            selected: current == lang.code,
            selectedTileColor: colors.secondaryContainer,
            selectedColor: colors.onSecondaryContainer,
            leading: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Flag.fromCode(lang.flag, height: 22, width: 33),
              ),
            ),
            title: Text(lang.name),
            trailing: Icon(
              current == lang.code ? Icons.check_circle : Icons.circle_outlined,
              color: current == lang.code ? colors.primary : colors.outline,
            ),
            onTap: () => onChanged(Locale(lang.code)),
          ),
      ],
    );
  }
}
