// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get helloWorld => 'Salut, lume!';

  @override
  String get languageSelector => 'Limbă';

  @override
  String get themeSelector => 'Temă';

  @override
  String get defaultTheme => 'Clasică';

  @override
  String get neutralTheme => 'Neutră';

  @override
  String get systemMode => 'Sistem';

  @override
  String get lightMode => 'Luminos';

  @override
  String get darkMode => 'Întunecat';

  @override
  String get english => 'Engleza';

  @override
  String get romanian => 'Romana';

  @override
  String get home => 'Acasa';

  @override
  String get inputScreen => 'Inregistrare';

  @override
  String get settings => 'Setări';

  @override
  String get scanPatternLabel => 'Model pentru cod QR (regex)';

  @override
  String get scanPatternHelp =>
      'Codurile care nu se potrivesc în întregime sunt marcate. Lasă câmpul gol pentru a dezactiva verificarea.';

  @override
  String get scanPatternSave => 'Salvează modelul';

  @override
  String get scanPatternSaved => 'Modelul de scanare a fost salvat.';

  @override
  String get scanPatternInvalid => 'Introdu o expresie regulată validă.';

  @override
  String get scanPatternSaveError => 'Modelul de scanare nu a putut fi salvat.';

  @override
  String get scanPatternMismatch =>
      'Acest cod nu se potrivește cu modelul de scanare din Setări. Va fi marcat la trimitere.';

  @override
  String get barcodeScanner => 'Cititor Bara de Cod';

  @override
  String get manualInput => 'Introducere manuală';

  @override
  String get connectionTestYes => 'Testul de conexiune a avut success';

  @override
  String get connectionTestNo => 'Testul de conexiune nu a avut success';

  @override
  String get hostAddress => 'Adresa serverului (port opțional)';

  @override
  String get saveAndTestConnection => 'Salvează și testează conexiunea';

  @override
  String get testingConnection => 'Se testează conexiunea…';

  @override
  String get serverAddressSaveFailed =>
      'Adresa serverului nu a putut fi salvată.';

  @override
  String hostAddressHelp(int port) {
    return 'Portul HTTPS implicit: $port';
  }

  @override
  String get enterHostWarning =>
      'Introdu o adresă HTTPS validă, cu port dacă este necesar.';

  @override
  String get barcode => 'Cod de bare';

  @override
  String get inputPrompt => 'Cod de bare introdus:';

  @override
  String get proceed => 'Doresti sa trimiti?';

  @override
  String get yes => 'da';

  @override
  String get no => 'nu';

  @override
  String get barcodeErrorTitle => 'Eroare cod de bare';

  @override
  String get scanPreviewTitle => 'Cod gata de trimitere';

  @override
  String get scanMultipleCodes => 'Mai multe coduri';

  @override
  String scanBatchPreviewTitle(int count) {
    return '$count coduri gata de trimitere';
  }

  @override
  String get scanMarkedPattern =>
      'Codurile care nu se potrivesc cu modelul de scanare vor fi marcate la trimitere.';

  @override
  String get scanPatternFailedLabel => 'Model necorespunzător';

  @override
  String get scanSkippedUnreadable =>
      'Codurile care nu au putut fi citite au fost omise.';

  @override
  String get sendBarcode => 'Trimite';

  @override
  String get sendAllBarcodes => 'Trimite toate codurile';

  @override
  String get sendingBarcode => 'Se trimite…';

  @override
  String get scanImageEncodingError =>
      'Imaginea adnotată nu a putut fi pregătită.';

  @override
  String get scanImageUploadError =>
      'Salvarea scanării și a imaginii nu a putut fi confirmată. Verifică legătura cu serverul și încearcă din nou.';

  @override
  String get barcodePatternErrorTitle => 'Format de cod nevalid';

  @override
  String get barcodeSendErrorTitle => 'Trimitere eșuată';

  @override
  String get unreadableBarcode =>
      'Cititorul nu a putut citi textul din acest cod.';

  @override
  String get emptyBarcode => 'Introdu un cod înainte de trimitere.';

  @override
  String barcodeSentSuccessfully(String code) {
    return 'Cod trimis: $code';
  }

  @override
  String barcodesSentSuccessfully(String codes) {
    return 'Coduri trimise: $codes';
  }

  @override
  String get barcodeTransmissionError =>
      'Trimiterea codului de bare nu a putut fi confirmată. Verifică legătura cu serverul.';
}
