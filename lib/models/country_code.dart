class CountryCode {
  const CountryCode({
    required this.name,
    required this.isoCode,
    required this.dialCode,
    required this.flag,
  });

  final String name;
  final String isoCode;
  final String dialCode;
  final String flag;

  static const CountryCode india = CountryCode(
    name: 'India',
    isoCode: 'IN',
    dialCode: '+91',
    flag: '🇮🇳',
  );

  static const List<CountryCode> supported = [
    india,
    CountryCode(
      name: 'United States',
      isoCode: 'US',
      dialCode: '+1',
      flag: '🇺🇸',
    ),
    CountryCode(
      name: 'Singapore',
      isoCode: 'SG',
      dialCode: '+65',
      flag: '🇸🇬',
    ),
    CountryCode(
      name: 'United Arab Emirates',
      isoCode: 'AE',
      dialCode: '+971',
      flag: '🇦🇪',
    ),
    CountryCode(
      name: 'United Kingdom',
      isoCode: 'GB',
      dialCode: '+44',
      flag: '🇬🇧',
    ),
  ];
}
