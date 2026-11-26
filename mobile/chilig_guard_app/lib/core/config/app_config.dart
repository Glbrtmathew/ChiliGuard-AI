class AppConfig {
  static const String appName = 'ChiliGuard AI';

  /// Android Emulator: 10.0.2.2. HP fisik: gunakan IPv4 laptop di Wi-Fi yang sama.
  /// Alamat dapat diubah dari menu server pada halaman Beranda.
  static const String defaultBaseUrl = 'http://192.168.1.6:8000';

  static const String predictPath = '/api/v1/predict';
  static const String healthPath = '/health';

  /// Full Scan memakai dua model dan dapat lebih lama pada CPU laptop.
  static const Duration requestTimeout = Duration(seconds: 120);
  static const Duration realtimeTimeout = Duration(seconds: 15);
  static const Duration healthTimeout = Duration(seconds: 6);

  /// Jangan mengirim frame terlalu sering pada laptop CPU.
  static const Duration realtimeInterval = Duration(milliseconds: 1800);

  static const int maxHistoryItems = 100;
}
