import 'package:material_ui/material_ui.dart';
import 'package:scanner_app/l10n/app_localizations.dart';

void showBarcodeSendResult(BuildContext context, bool succeeded) {
  final labels = AppLocalizations.of(context)!;
  showMessage(
    context,
    text: succeeded
        ? labels.barcodeSentSuccessfully
        : labels.barcodeTransmissionError,
    background: succeeded ? Colors.green : Colors.red,
    icon: succeeded ? Icons.check_circle_outline : Icons.error_outline,
  );
}

void showMessage(
  BuildContext context, {
  required String text,
  Color background = Colors.red,
  Color foreground = Colors.white,
  IconData icon = Icons.error_outline,
}) {
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
        backgroundColor: background,
        behavior: SnackBarBehavior.fixed,
      ),
    );
}
