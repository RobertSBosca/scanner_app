import 'package:material_ui/material_ui.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/networking/connection.dart';
import 'package:scanner_app/networking/scan_image.dart';
import 'package:scanner_app/widgets/snack_bar_message.dart';

enum BarcodeErrorType { input, pattern, send }

typedef BarcodeSubmission = ({String code, bool regexFailed});

class BarcodeSendingIndicator extends StatelessWidget {
  const BarcodeSendingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TickerMode(
          enabled: ModalRoute.isCurrentOf(context) ?? true,
          child: const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        const SizedBox(width: 8),
        Text(AppLocalizations.of(context)!.sendingBarcode),
      ],
    );
  }
}

final _lightWarning = ColorScheme.fromSeed(seedColor: const Color(0xFFA96A00));
final _darkWarning = ColorScheme.fromSeed(
  seedColor: const Color(0xFFA96A00),
  brightness: Brightness.dark,
);

Future<bool> sendBarcodeWithFeedback(BuildContext context, String code) async =>
    await sendBarcodesWithFeedback(context, [
      (code: code, regexFailed: false),
    ]) ==
    1;

Future<int> sendBarcodesWithFeedback(
  BuildContext context,
  List<BarcodeSubmission> submissions,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final host = ServerConnection.serverHost;
  final sent = <String>[];
  for (final submission in submissions) {
    final code = submission.code;
    final succeeded = await ServerConnection.sendIdToServer(
      code,
      host: host,
      regexFailed: submission.regexFailed,
    );
    if (!succeeded) {
      if (navigator.mounted) {
        await showBarcodeSendResult(navigator.context, code, succeeded: false);
      }
      break;
    }
    sent.add(code);
  }
  if (sent.isNotEmpty && navigator.mounted) {
    _showSentCodes(navigator.context, sent);
  }
  return sent.length;
}

Future<int> sendScanImageWithFeedback(
  BuildContext context, {
  required String scanId,
  required List<BarcodeSubmission> submissions,
  required Future<EncodedScanImage> Function() renderImage,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final host = ServerConnection.serverHost;
  final EncodedScanImage image;
  try {
    image = await renderImage();
  } catch (error) {
    debugPrint('Could not render scan image: $error');
    if (navigator.mounted) {
      await showBarcodeError(
        navigator.context,
        message: AppLocalizations.of(navigator.context)!.scanImageEncodingError,
      );
    }
    return 0;
  }

  final succeeded = await ServerConnection.sendScanWithImage(
    host: host,
    scanId: scanId,
    codes: submissions,
    image: image,
  );
  if (navigator.mounted) {
    if (succeeded) {
      _showSentCodes(navigator.context, [
        for (final submission in submissions) submission.code,
      ]);
    } else {
      await showBarcodeError(
        navigator.context,
        type: BarcodeErrorType.send,
        message: AppLocalizations.of(navigator.context)!.scanImageUploadError,
      );
    }
  }
  return succeeded ? submissions.length : 0;
}

Future<void> showBarcodeSendResult(
  BuildContext context,
  String code, {
  required bool succeeded,
}) async {
  final labels = AppLocalizations.of(context)!;
  if (succeeded) {
    _showSentCodes(context, [code]);
    return;
  }
  await showBarcodeError(
    context,
    type: BarcodeErrorType.send,
    message: labels.barcodeTransmissionError,
    code: code,
  );
}

void _showSentCodes(BuildContext context, List<String> codes) {
  final labels = AppLocalizations.of(context)!;
  showMessage(
    context,
    text: codes.length == 1
        ? labels.barcodeSentSuccessfully(codes.single)
        : labels.barcodesSentSuccessfully(codes.join(', ')),
    background: Colors.green,
    icon: Icons.check_circle_outline,
  );
}

Future<void> showBarcodeError(
  BuildContext context, {
  required String message,
  String? code,
  BarcodeErrorType type = BarcodeErrorType.input,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.removeCurrentSnackBar();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final labels = AppLocalizations.of(context)!;
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final warning = theme.brightness == Brightness.dark
          ? _darkWarning
          : _lightWarning;
      final (
        title,
        icon,
        background,
        foreground,
        accent,
        onAccent,
      ) = switch (type) {
        BarcodeErrorType.send => (
          labels.barcodeSendErrorTitle,
          Icons.cloud_off_outlined,
          colors.errorContainer,
          colors.onErrorContainer,
          colors.error,
          colors.onError,
        ),
        BarcodeErrorType.pattern => (
          labels.barcodePatternErrorTitle,
          Icons.warning_amber_rounded,
          warning.primaryContainer,
          warning.onPrimaryContainer,
          warning.primary,
          warning.onPrimary,
        ),
        BarcodeErrorType.input => (
          labels.barcodeErrorTitle,
          Icons.error_outline,
          colors.surfaceContainerHigh,
          colors.onSurface,
          colors.primary,
          colors.onPrimary,
        ),
      };
      return PopScope<void>(
        canPop: false,
        child: AlertDialog(
          scrollable: true,
          backgroundColor: background,
          icon: Icon(icon, color: accent),
          title: Text(title),
          titleTextStyle: theme.textTheme.headlineSmall?.copyWith(
            color: foreground,
          ),
          contentTextStyle: theme.textTheme.bodyMedium?.copyWith(
            color: foreground,
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              if (code != null) ...[
                const SizedBox(height: 12),
                Text('${labels.barcode}: $code'),
              ],
            ],
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: onAccent,
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
    },
  );
}
