class AppConfig {
  AppConfig._();

  static const String appName = 'GestoPago';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://hassani-1-0-1.onrender.com',
  );

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 45);
  static const Duration paymentReceiveTimeout = Duration(seconds: 60);
}
