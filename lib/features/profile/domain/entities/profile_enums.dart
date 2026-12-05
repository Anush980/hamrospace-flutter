enum UserRole { admin, user }

enum AddressType { home, office, work }

enum AppLanguage { english, nepali }

enum SubscriptionType { free, paid }

enum UiTheme { dark, light, system }

extension AppLanguageLabel on AppLanguage {
  String get label => switch (this) {
        AppLanguage.english => 'English',
        AppLanguage.nepali => '\u0928\u0947\u092a\u093e\u0932\u0940 (Nepali)',
      };
}

extension AddressTypeLabel on AddressType {
  String get label => switch (this) {
        AddressType.home => 'Home',
        AddressType.office => 'Office',
        AddressType.work => 'Work',
      };
}
