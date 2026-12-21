import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'GMS'**
  String get appName;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get languageHindi;

  /// No description provided for @shortEn.
  ///
  /// In en, this message translates to:
  /// **'EN'**
  String get shortEn;

  /// No description provided for @shortHi.
  ///
  /// In en, this message translates to:
  /// **'हिं'**
  String get shortHi;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @anonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get anonymous;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'OVERDUE'**
  String get overdue;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @stopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopListening;

  /// No description provided for @introBadge.
  ///
  /// In en, this message translates to:
  /// **'WORKPLACE GRIEVANCE PORTAL'**
  String get introBadge;

  /// No description provided for @introHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your voice,\nheard safely.'**
  String get introHeadline;

  /// No description provided for @introSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Confidential reporting and transparent resolution tracking in one place.'**
  String get introSubtitle;

  /// No description provided for @introFeature1Title.
  ///
  /// In en, this message translates to:
  /// **'Anonymous or named'**
  String get introFeature1Title;

  /// No description provided for @introFeature1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose full privacy whenever you need to raise a concern.'**
  String get introFeature1Subtitle;

  /// No description provided for @introFeature2Title.
  ///
  /// In en, this message translates to:
  /// **'Voice & file evidence'**
  String get introFeature2Title;

  /// No description provided for @introFeature2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Dictate in English or Hindi and attach documents up to 10 MB.'**
  String get introFeature2Subtitle;

  /// No description provided for @introFeature3Title.
  ///
  /// In en, this message translates to:
  /// **'Live SLA tracking'**
  String get introFeature3Title;

  /// No description provided for @introFeature3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow status updates, replies, and notifications in real time.'**
  String get introFeature3Subtitle;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @phoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneTitle;

  /// No description provided for @phoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number to receive a 6-digit verification code.'**
  String get phoneSubtitle;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'Your phone number'**
  String get phoneHint;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @sendingOtp.
  ///
  /// In en, this message translates to:
  /// **'Sending OTP...'**
  String get sendingOtp;

  /// No description provided for @testAccountsLabel.
  ///
  /// In en, this message translates to:
  /// **'Pre-seeded Test Accounts (Dev / QA)'**
  String get testAccountsLabel;

  /// No description provided for @enterOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter verification code'**
  String get enterOtpTitle;

  /// No description provided for @enterOtpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}'**
  String enterOtpSubtitle(String phone);

  /// No description provided for @verifyingOtp.
  ///
  /// In en, this message translates to:
  /// **'Verifying code...'**
  String get verifyingOtp;

  /// No description provided for @resendCodeIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String resendCodeIn(int seconds);

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @verifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re verified'**
  String get verifiedTitle;

  /// No description provided for @verifiedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{phone} is now confirmed.'**
  String verifiedSubtitle(String phone);

  /// No description provided for @startOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get startOver;

  /// No description provided for @sessionVerified.
  ///
  /// In en, this message translates to:
  /// **'Session verified'**
  String get sessionVerified;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @notificationsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTooltip;

  /// No description provided for @verifySessionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Verify Session'**
  String get verifySessionTooltip;

  /// No description provided for @switchLanguageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch Language (English / हिन्दी)'**
  String get switchLanguageTooltip;

  /// No description provided for @myGrievances.
  ///
  /// In en, this message translates to:
  /// **'My Grievances'**
  String get myGrievances;

  /// No description provided for @newGrievance.
  ///
  /// In en, this message translates to:
  /// **'New Grievance'**
  String get newGrievance;

  /// No description provided for @totalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalLabel;

  /// No description provided for @openLabel.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openLabel;

  /// No description provided for @resolvedLabel.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get resolvedLabel;

  /// No description provided for @overdueLabel.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdueLabel;

  /// No description provided for @noGrievancesTitle.
  ///
  /// In en, this message translates to:
  /// **'No grievances found'**
  String get noGrievancesTitle;

  /// No description provided for @noGrievancesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap \"New Grievance\" to raise a workplace concern.'**
  String get noGrievancesSubtitle;

  /// No description provided for @submitGrievanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit Grievance'**
  String get submitGrievanceTitle;

  /// No description provided for @backToMyGrievances.
  ///
  /// In en, this message translates to:
  /// **'Back to My Grievances'**
  String get backToMyGrievances;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category *'**
  String get categoryLabel;

  /// No description provided for @defaultSlaHours.
  ///
  /// In en, this message translates to:
  /// **'Default SLA: {hours} hours'**
  String defaultSlaHours(int hours);

  /// No description provided for @departmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Department *'**
  String get departmentLabel;

  /// No description provided for @priorityLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priorityLabel;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @subjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject *'**
  String get subjectLabel;

  /// No description provided for @subjectHint.
  ///
  /// In en, this message translates to:
  /// **'Brief subject of your grievance'**
  String get subjectHint;

  /// No description provided for @subjectRequired.
  ///
  /// In en, this message translates to:
  /// **'Subject is required'**
  String get subjectRequired;

  /// No description provided for @subjectMaxLen.
  ///
  /// In en, this message translates to:
  /// **'Subject must be 200 characters or fewer'**
  String get subjectMaxLen;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description *'**
  String get descriptionLabel;

  /// No description provided for @descriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the issue in detail (or use voice dictation)...'**
  String get descriptionHint;

  /// No description provided for @descriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'Description is required'**
  String get descriptionRequired;

  /// No description provided for @voiceInput.
  ///
  /// In en, this message translates to:
  /// **'Voice Input ({lang})'**
  String voiceInput(String lang);

  /// No description provided for @stopDictation.
  ///
  /// In en, this message translates to:
  /// **'Stop Dictation'**
  String get stopDictation;

  /// No description provided for @attachmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Attachment (Optional, max 10 MB)'**
  String get attachmentLabel;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose File (max 10 MB)'**
  String get chooseFile;

  /// No description provided for @removeLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeLabel;

  /// No description provided for @submitAnonymously.
  ///
  /// In en, this message translates to:
  /// **'Submit Anonymously'**
  String get submitAnonymously;

  /// No description provided for @submitAnonymouslySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your name and user ID will be hidden (\"Anonymous\") from HR Admins.'**
  String get submitAnonymouslySubtitle;

  /// No description provided for @submitGrievanceBtn.
  ///
  /// In en, this message translates to:
  /// **'Submit Grievance'**
  String get submitGrievanceBtn;

  /// No description provided for @selectCatAndDeptError.
  ///
  /// In en, this message translates to:
  /// **'Please select both a category and department.'**
  String get selectCatAndDeptError;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @noNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up'**
  String get noNotificationsTitle;

  /// No description provided for @noNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get noNotificationsSubtitle;

  /// No description provided for @statusSubmitted.
  ///
  /// In en, this message translates to:
  /// **'SUBMITTED'**
  String get statusSubmitted;

  /// No description provided for @statusInReview.
  ///
  /// In en, this message translates to:
  /// **'IN REVIEW'**
  String get statusInReview;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'IN PROGRESS'**
  String get statusInProgress;

  /// No description provided for @statusResolved.
  ///
  /// In en, this message translates to:
  /// **'RESOLVED'**
  String get statusResolved;

  /// No description provided for @statusClosed.
  ///
  /// In en, this message translates to:
  /// **'CLOSED'**
  String get statusClosed;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'LOW'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'MEDIUM'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'HIGH'**
  String get priorityHigh;

  /// No description provided for @priorityUrgent.
  ///
  /// In en, this message translates to:
  /// **'URGENT'**
  String get priorityUrgent;

  /// No description provided for @accessDenied.
  ///
  /// In en, this message translates to:
  /// **'Access Denied'**
  String get accessDenied;

  /// No description provided for @unauthorizedMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to view this page.'**
  String get unauthorizedMessage;

  /// No description provided for @returnToLogin.
  ///
  /// In en, this message translates to:
  /// **'Return to Login'**
  String get returnToLogin;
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
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
