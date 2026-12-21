// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'GMS';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get shortEn => 'EN';

  @override
  String get shortHi => 'हिं';

  @override
  String get refresh => 'Refresh';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get submit => 'Submit';

  @override
  String get back => 'Back';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get anonymous => 'Anonymous';

  @override
  String get overdue => 'OVERDUE';

  @override
  String get all => 'All';

  @override
  String get listen => 'Listen';

  @override
  String get stopListening => 'Stop';

  @override
  String get introBadge => 'WORKPLACE GRIEVANCE PORTAL';

  @override
  String get introHeadline => 'Your voice,\nheard safely.';

  @override
  String get introSubtitle =>
      'Confidential reporting and transparent resolution tracking in one place.';

  @override
  String get introFeature1Title => 'Anonymous or named';

  @override
  String get introFeature1Subtitle =>
      'Choose full privacy whenever you need to raise a concern.';

  @override
  String get introFeature2Title => 'Voice & file evidence';

  @override
  String get introFeature2Subtitle =>
      'Dictate in English or Hindi and attach documents up to 10 MB.';

  @override
  String get introFeature3Title => 'Live SLA tracking';

  @override
  String get introFeature3Subtitle =>
      'Follow status updates, replies, and notifications in real time.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get phoneTitle => 'Phone number';

  @override
  String get phoneSubtitle =>
      'Enter your phone number to receive a 6-digit verification code.';

  @override
  String get phoneHint => 'Your phone number';

  @override
  String get continueLabel => 'Continue';

  @override
  String get sendingOtp => 'Sending OTP...';

  @override
  String get testAccountsLabel => 'Pre-seeded Test Accounts (Dev / QA)';

  @override
  String get enterOtpTitle => 'Enter verification code';

  @override
  String enterOtpSubtitle(String phone) {
    return 'We sent a 6-digit code to $phone';
  }

  @override
  String get verifyingOtp => 'Verifying code...';

  @override
  String resendCodeIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get resendCode => 'Resend code';

  @override
  String get verifiedTitle => 'You\'re verified';

  @override
  String verifiedSubtitle(String phone) {
    return '$phone is now confirmed.';
  }

  @override
  String get startOver => 'Start over';

  @override
  String get sessionVerified => 'Session verified';

  @override
  String get signOut => 'Sign Out';

  @override
  String get notificationsTooltip => 'Notifications';

  @override
  String get verifySessionTooltip => 'Verify Session';

  @override
  String get switchLanguageTooltip => 'Switch Language (English / हिन्दी)';

  @override
  String get myGrievances => 'My Grievances';

  @override
  String get newGrievance => 'New Grievance';

  @override
  String get totalLabel => 'Total';

  @override
  String get openLabel => 'Open';

  @override
  String get resolvedLabel => 'Resolved';

  @override
  String get overdueLabel => 'Overdue';

  @override
  String get noGrievancesTitle => 'No grievances found';

  @override
  String get noGrievancesSubtitle =>
      'Tap \"New Grievance\" to raise a workplace concern.';

  @override
  String get submitGrievanceTitle => 'Submit Grievance';

  @override
  String get backToMyGrievances => 'Back to My Grievances';

  @override
  String get categoryLabel => 'Category *';

  @override
  String defaultSlaHours(int hours) {
    return 'Default SLA: $hours hours';
  }

  @override
  String get departmentLabel => 'Department *';

  @override
  String get priorityLabel => 'Priority';

  @override
  String get languageLabel => 'Language';

  @override
  String get subjectLabel => 'Subject *';

  @override
  String get subjectHint => 'Brief subject of your grievance';

  @override
  String get subjectRequired => 'Subject is required';

  @override
  String get subjectMaxLen => 'Subject must be 200 characters or fewer';

  @override
  String get descriptionLabel => 'Description *';

  @override
  String get descriptionHint =>
      'Describe the issue in detail (or use voice dictation)...';

  @override
  String get descriptionRequired => 'Description is required';

  @override
  String voiceInput(String lang) {
    return 'Voice Input ($lang)';
  }

  @override
  String get stopDictation => 'Stop Dictation';

  @override
  String get attachmentLabel => 'Attachment (Optional, max 10 MB)';

  @override
  String get chooseFile => 'Choose File (max 10 MB)';

  @override
  String get removeLabel => 'Remove';

  @override
  String get submitAnonymously => 'Submit Anonymously';

  @override
  String get submitAnonymouslySubtitle =>
      'Your name and user ID will be hidden (\"Anonymous\") from HR Admins.';

  @override
  String get submitGrievanceBtn => 'Submit Grievance';

  @override
  String get selectCatAndDeptError =>
      'Please select both a category and department.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get noNotificationsTitle => 'You\'re all caught up';

  @override
  String get noNotificationsSubtitle => 'No notifications yet.';

  @override
  String get statusSubmitted => 'SUBMITTED';

  @override
  String get statusInReview => 'IN REVIEW';

  @override
  String get statusInProgress => 'IN PROGRESS';

  @override
  String get statusResolved => 'RESOLVED';

  @override
  String get statusClosed => 'CLOSED';

  @override
  String get priorityLow => 'LOW';

  @override
  String get priorityMedium => 'MEDIUM';

  @override
  String get priorityHigh => 'HIGH';

  @override
  String get priorityUrgent => 'URGENT';

  @override
  String get accessDenied => 'Access Denied';

  @override
  String get unauthorizedMessage =>
      'You do not have permission to view this page.';

  @override
  String get returnToLogin => 'Return to Login';
}
