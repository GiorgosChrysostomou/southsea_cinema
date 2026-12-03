class CustomerSettings {
  final String fullName;
  final String address;
  final String email;
  final String patronNumber;
  final bool emailNews;
  final bool darkMode;

  const CustomerSettings({
    this.fullName = '',
    this.address = '',
    this.email = '',
    this.patronNumber = '',
    this.emailNews = false,
    this.darkMode = true,
  });

  factory CustomerSettings.fromMap(Map<String, dynamic> data) {
    return CustomerSettings(
      fullName: data['fullName'] as String? ?? '',
      address: data['address'] as String? ?? '',
      email: data['email'] as String? ?? '',
      patronNumber: data['patronNumber'] as String? ?? '',
      emailNews: data['emailNews'] as bool? ?? false,
      darkMode: data['darkMode'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'address': address,
      'email': email,
      'patronNumber': patronNumber,
      'emailNews': emailNews,
      'darkMode': darkMode,
    };
  }
}
