// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get helloWorld => 'Hello World!';

  @override
  String get languageSelector => 'Language';

  @override
  String get themeSelector => 'Theme';

  @override
  String get defaultTheme => 'Classic';

  @override
  String get neutralTheme => 'Neutral';

  @override
  String get systemMode => 'System';

  @override
  String get lightMode => 'Light';

  @override
  String get darkMode => 'Dark';

  @override
  String get english => 'English';

  @override
  String get romanian => 'Romanian';

  @override
  String get home => 'Home';

  @override
  String get inputScreen => 'Input';

  @override
  String get settings => 'Settings';

  @override
  String get scanPatternLabel => 'QR code pattern (regex)';

  @override
  String get scanPatternHelp =>
      'Codes that fail the whole-code match are flagged. Leave blank to turn off the check.';

  @override
  String get scanPatternSave => 'Save pattern';

  @override
  String get scanPatternSaved => 'Scan pattern saved.';

  @override
  String get scanPatternInvalid => 'Enter a valid regular expression.';

  @override
  String get scanPatternSaveError => 'Could not save the scan pattern.';

  @override
  String get scanPatternMismatch =>
      'This code does not match the scan pattern in Settings. It will be flagged when sent.';

  @override
  String get barcodeScanner => 'Barcode Scanner';

  @override
  String get manualInput => 'Manual input';

  @override
  String get connectionTestYes => 'Connection test successfull';

  @override
  String get connectionTestNo => 'Connection test unsuccessfull';

  @override
  String get hostAddress => 'Server address (optional port)';

  @override
  String get saveAndTestConnection => 'Save and test connection';

  @override
  String get testingConnection => 'Testing connection…';

  @override
  String get serverAddressSaveFailed => 'Could not save the server address.';

  @override
  String hostAddressHelp(int port) {
    return 'Default HTTPS port: $port';
  }

  @override
  String get enterHostWarning =>
      'Enter a valid HTTPS server address, with a port if needed.';

  @override
  String get barcode => 'Barcode';

  @override
  String get inputPrompt => 'Barcode introduced:';

  @override
  String get proceed => 'Do you want to proceed?';

  @override
  String get yes => 'yes';

  @override
  String get no => 'no';

  @override
  String get barcodeErrorTitle => 'Barcode error';

  @override
  String get scanPreviewTitle => 'Code ready to send';

  @override
  String get scanMultipleCodes => 'Multiple codes';

  @override
  String scanBatchPreviewTitle(int count) {
    return '$count codes ready to send';
  }

  @override
  String get scanMarkedPattern =>
      'Codes that did not match the scan pattern will be flagged when sent.';

  @override
  String get scanPatternFailedLabel => 'Pattern mismatch';

  @override
  String get scanSkippedUnreadable => 'Unreadable codes were skipped.';

  @override
  String get sendBarcode => 'Send';

  @override
  String get sendAllBarcodes => 'Send all';

  @override
  String get sendingBarcode => 'Sending…';

  @override
  String get scanImageEncodingError =>
      'Could not prepare the annotated scan image.';

  @override
  String get scanImageUploadError =>
      'Could not confirm the scan and image were saved. Check the server connection and try again.';

  @override
  String get barcodePatternErrorTitle => 'Code format mismatch';

  @override
  String get barcodeSendErrorTitle => 'Send failed';

  @override
  String get unreadableBarcode =>
      'The scanner could not read text from this code.';

  @override
  String get emptyBarcode => 'Enter a code before submitting.';

  @override
  String barcodeSentSuccessfully(String code) {
    return 'Barcode sent: $code';
  }

  @override
  String barcodesSentSuccessfully(String codes) {
    return 'Barcodes sent: $codes';
  }

  @override
  String get barcodeTransmissionError =>
      'Could not confirm the barcode was sent. Check the server connection.';
}
