import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ro.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ro'),
  ];

  /// The conventional newborn programmer greeting
  ///
  /// In en, this message translates to:
  /// **'Hello World!'**
  String get helloWorld;

  /// No description provided for @languageSelector.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSelector;

  /// No description provided for @themeSelector.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeSelector;

  /// No description provided for @defaultTheme.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get defaultTheme;

  /// No description provided for @neutralTheme.
  ///
  /// In en, this message translates to:
  /// **'Neutral'**
  String get neutralTheme;

  /// No description provided for @systemMode.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemMode;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkMode;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @romanian.
  ///
  /// In en, this message translates to:
  /// **'Romanian'**
  String get romanian;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @inputScreen.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get inputScreen;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @scanPatternLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code pattern (regex)'**
  String get scanPatternLabel;

  /// No description provided for @scanPatternHelp.
  ///
  /// In en, this message translates to:
  /// **'Codes that fail the whole-code match are flagged. Leave blank to turn off the check.'**
  String get scanPatternHelp;

  /// No description provided for @scanPatternSave.
  ///
  /// In en, this message translates to:
  /// **'Save pattern'**
  String get scanPatternSave;

  /// No description provided for @scanPatternSaved.
  ///
  /// In en, this message translates to:
  /// **'Scan pattern saved.'**
  String get scanPatternSaved;

  /// No description provided for @scanPatternInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid regular expression.'**
  String get scanPatternInvalid;

  /// No description provided for @scanPatternSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the scan pattern.'**
  String get scanPatternSaveError;

  /// No description provided for @scanPatternMismatch.
  ///
  /// In en, this message translates to:
  /// **'This code does not match the scan pattern in Settings. It will be flagged when sent.'**
  String get scanPatternMismatch;

  /// No description provided for @barcodeScanner.
  ///
  /// In en, this message translates to:
  /// **'Barcode Scanner'**
  String get barcodeScanner;

  /// No description provided for @manualInput.
  ///
  /// In en, this message translates to:
  /// **'Manual input'**
  String get manualInput;

  /// No description provided for @connectionTestYes.
  ///
  /// In en, this message translates to:
  /// **'Connection test successfull'**
  String get connectionTestYes;

  /// No description provided for @connectionTestNo.
  ///
  /// In en, this message translates to:
  /// **'Connection test unsuccessfull'**
  String get connectionTestNo;

  /// No description provided for @hostAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address (optional port)'**
  String get hostAddress;

  /// No description provided for @saveAndTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Save and test connection'**
  String get saveAndTestConnection;

  /// No description provided for @testingConnection.
  ///
  /// In en, this message translates to:
  /// **'Testing connection…'**
  String get testingConnection;

  /// No description provided for @serverAddressSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the server address.'**
  String get serverAddressSaveFailed;

  /// No description provided for @hostAddressHelp.
  ///
  /// In en, this message translates to:
  /// **'Default HTTPS port: {port}'**
  String hostAddressHelp(int port);

  /// No description provided for @enterHostWarning.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTPS server address, with a port if needed.'**
  String get enterHostWarning;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode;

  /// No description provided for @inputPrompt.
  ///
  /// In en, this message translates to:
  /// **'Barcode introduced:'**
  String get inputPrompt;

  /// No description provided for @proceed.
  ///
  /// In en, this message translates to:
  /// **'Do you want to proceed?'**
  String get proceed;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get no;

  /// No description provided for @barcodeErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode error'**
  String get barcodeErrorTitle;

  /// No description provided for @scanPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Code ready to send'**
  String get scanPreviewTitle;

  /// No description provided for @scanMultipleCodes.
  ///
  /// In en, this message translates to:
  /// **'Multiple codes'**
  String get scanMultipleCodes;

  /// No description provided for @scanBatchPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} codes ready to send'**
  String scanBatchPreviewTitle(int count);

  /// No description provided for @scanMarkedPattern.
  ///
  /// In en, this message translates to:
  /// **'Codes that did not match the scan pattern will be flagged when sent.'**
  String get scanMarkedPattern;

  /// No description provided for @scanPatternFailedLabel.
  ///
  /// In en, this message translates to:
  /// **'Pattern mismatch'**
  String get scanPatternFailedLabel;

  /// No description provided for @scanSkippedUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Unreadable codes were skipped.'**
  String get scanSkippedUnreadable;

  /// No description provided for @sendBarcode.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendBarcode;

  /// No description provided for @sendAllBarcodes.
  ///
  /// In en, this message translates to:
  /// **'Send all'**
  String get sendAllBarcodes;

  /// No description provided for @sendingBarcode.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sendingBarcode;

  /// No description provided for @scanImageEncodingError.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the annotated scan image.'**
  String get scanImageEncodingError;

  /// No description provided for @scanImageUploadError.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm the scan and image were saved. Check the server connection and try again.'**
  String get scanImageUploadError;

  /// No description provided for @barcodePatternErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Code format mismatch'**
  String get barcodePatternErrorTitle;

  /// No description provided for @barcodeSendErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Send failed'**
  String get barcodeSendErrorTitle;

  /// No description provided for @unreadableBarcode.
  ///
  /// In en, this message translates to:
  /// **'The scanner could not read text from this code.'**
  String get unreadableBarcode;

  /// No description provided for @emptyBarcode.
  ///
  /// In en, this message translates to:
  /// **'Enter a code before submitting.'**
  String get emptyBarcode;

  /// No description provided for @barcodeSentSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Barcode sent: {code}'**
  String barcodeSentSuccessfully(String code);

  /// No description provided for @barcodesSentSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Barcodes sent: {codes}'**
  String barcodesSentSuccessfully(String codes);

  /// No description provided for @barcodeTransmissionError.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm the barcode was sent. Check the server connection.'**
  String get barcodeTransmissionError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ro'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ro':
      return AppLocalizationsRo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
