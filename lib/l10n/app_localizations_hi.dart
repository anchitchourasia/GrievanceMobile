// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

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
  String get refresh => 'रीफ़्रेश करें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get close => 'बंद करें';

  @override
  String get submit => 'सबमिट करें';

  @override
  String get back => 'वापस';

  @override
  String get active => 'सक्रिय';

  @override
  String get inactive => 'निष्क्रिय';

  @override
  String get anonymous => 'गोपनीय';

  @override
  String get overdue => 'अतिदेय';

  @override
  String get all => 'सभी';

  @override
  String get listen => 'सुनें';

  @override
  String get stopListening => 'रोकें';

  @override
  String get introBadge => 'कार्यस्थल शिकायत पोर्टल';

  @override
  String get introHeadline => 'आपकी आवाज़,\nसुरक्षित रूप से सुनी जाती है।';

  @override
  String get introSubtitle =>
      'गोपनीय शिकायत दर्ज करें और पारदर्शी समाधान एक ही स्थान पर ट्रैक करें।';

  @override
  String get introFeature1Title => 'गोपनीय या नाम सहित';

  @override
  String get introFeature1Subtitle =>
      'अपनी सुविधा के अनुसार पूर्ण गोपनीयता के साथ शिकायत दर्ज करें।';

  @override
  String get introFeature2Title => 'आवाज़ और फ़ाइल प्रमाण';

  @override
  String get introFeature2Subtitle =>
      'हिन्दी या अंग्रेज़ी में बोलकर लिखें और 10 MB तक की फ़ाइलें जोड़ें।';

  @override
  String get introFeature3Title => 'लाइव SLA ट्रैकिंग';

  @override
  String get introFeature3Subtitle =>
      'स्थिति अपडेट, उत्तर और सूचनाएं रीयल-टाइम में देखें।';

  @override
  String get getStarted => 'शुरू करें';

  @override
  String get phoneTitle => 'फ़ोन नंबर';

  @override
  String get phoneSubtitle =>
      '6-अंकीय सत्यापन कोड प्राप्त करने के लिए अपना फ़ोन नंबर दर्ज करें।';

  @override
  String get phoneHint => 'आपका फ़ोन नंबर';

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get sendingOtp => 'OTP भेजा जा रहा है...';

  @override
  String get testAccountsLabel => 'परीक्षण खाते (Dev / QA)';

  @override
  String get enterOtpTitle => 'सत्यापन कोड दर्ज करें';

  @override
  String enterOtpSubtitle(String phone) {
    return 'हमने $phone पर 6-अंकीय कोड भेजा है';
  }

  @override
  String get verifyingOtp => 'कोड सत्यापित किया जा रहा है...';

  @override
  String resendCodeIn(int seconds) {
    return '$seconds सेकंड में पुनः भेजें';
  }

  @override
  String get resendCode => 'कोड पुनः भेजें';

  @override
  String get verifiedTitle => 'आप सत्यापित हैं';

  @override
  String verifiedSubtitle(String phone) {
    return '$phone की पुष्टि हो गई है।';
  }

  @override
  String get startOver => 'फिर से शुरू करें';

  @override
  String get sessionVerified => 'सत्र सत्यापित';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get notificationsTooltip => 'सूचनाएं';

  @override
  String get verifySessionTooltip => 'सत्र सत्यापित करें';

  @override
  String get switchLanguageTooltip => 'भाषा बदलें (English / हिन्दी)';

  @override
  String get myGrievances => 'मेरी शिकायतें';

  @override
  String get newGrievance => 'नई शिकायत';

  @override
  String get totalLabel => 'कुल';

  @override
  String get openLabel => 'खुली';

  @override
  String get resolvedLabel => 'हल की गई';

  @override
  String get overdueLabel => 'अतिदेय';

  @override
  String get noGrievancesTitle => 'कोई शिकायत नहीं मिली';

  @override
  String get noGrievancesSubtitle =>
      'शिकायत दर्ज करने के लिए \"नई शिकायत\" पर टैप करें।';

  @override
  String get submitGrievanceTitle => 'शिकायत दर्ज करें';

  @override
  String get backToMyGrievances => 'मेरी शिकायतों पर वापस जाएं';

  @override
  String get categoryLabel => 'श्रेणी *';

  @override
  String defaultSlaHours(int hours) {
    return 'डिफ़ॉल्ट SLA: $hours घंटे';
  }

  @override
  String get departmentLabel => 'विभाग *';

  @override
  String get priorityLabel => 'प्राथमिकता';

  @override
  String get languageLabel => 'भाषा';

  @override
  String get subjectLabel => 'विषय *';

  @override
  String get subjectHint => 'अपनी शिकायत का संक्षिप्त विषय लिखें';

  @override
  String get subjectRequired => 'विषय आवश्यक है';

  @override
  String get subjectMaxLen => 'विषय 200 अक्षरों या उससे कम होना चाहिए';

  @override
  String get descriptionLabel => 'विवरण *';

  @override
  String get descriptionHint =>
      'समस्या का विस्तार से वर्णन करें (या वॉइस इनपुट का उपयोग करें)...';

  @override
  String get descriptionRequired => 'विवरण आवश्यक है';

  @override
  String voiceInput(String lang) {
    return 'वॉइस इनपुट ($lang)';
  }

  @override
  String get stopDictation => 'रिकॉर्डिंग रोकें';

  @override
  String get attachmentLabel =>
      'दस्तावेज़ संलग्न करें (वैकल्पिक, अधिकतम 10 MB)';

  @override
  String get chooseFile => 'फ़ाइल चुनें (अधिकतम 10 MB)';

  @override
  String get removeLabel => 'हटाएं';

  @override
  String get submitAnonymously => 'गोपनीय रूप से दर्ज करें';

  @override
  String get submitAnonymouslySubtitle =>
      'आपका नाम और यूज़र आईडी HR एडमिन से छिपा रहेगा।';

  @override
  String get submitGrievanceBtn => 'शिकायत सबमिट करें';

  @override
  String get selectCatAndDeptError => 'कृपया श्रेणी और विभाग दोनों चुनें।';

  @override
  String get notificationsTitle => 'सूचनाएं';

  @override
  String get markAllRead => 'सभी को पढ़ा हुआ चिह्नित करें';

  @override
  String get noNotificationsTitle => 'कोई नई सूचना नहीं';

  @override
  String get noNotificationsSubtitle => 'अभी कोई सूचना नहीं है।';

  @override
  String get statusSubmitted => 'दर्ज की गई';

  @override
  String get statusInReview => 'समीक्षा में';

  @override
  String get statusInProgress => 'प्रगति पर';

  @override
  String get statusResolved => 'हल की गई';

  @override
  String get statusClosed => 'बंद';

  @override
  String get priorityLow => 'कम';

  @override
  String get priorityMedium => 'मध्यम';

  @override
  String get priorityHigh => 'उच्च';

  @override
  String get priorityUrgent => 'अत्यावश्यक';

  @override
  String get accessDenied => 'पहुंच अस्वीकृत';

  @override
  String get unauthorizedMessage => 'आपको यह पृष्ठ देखने की अनुमति नहीं है।';

  @override
  String get returnToLogin => 'लॉगिन पर वापस जाएं';
}
