class ReleaseNote {
  final String version;
  final String date;
  final List<String> highlights;

  const ReleaseNote({
    required this.version,
    required this.date,
    required this.highlights,
  });
}

class AppConstants {
  static const String appName = 'Tak Kasirin POS';
  static const String appVersion = '1.0.0';
  static const String appBuild = '1';
  static const String appReleaseType = 'Stabil';

  static String get fullVersion => 'v$appVersion+$appBuild';
  static String get versionTag => 'v$appVersion';
  static String get displayVersion => '$appName v$appVersion';

  /// Catatan pembaruan aplikasi (tambahkan versi baru di paling atas)
  static const List<ReleaseNote> releaseNotes = [
    ReleaseNote(
      version: '1.0.0',
      date: '29 Des 2026',
      highlights: [
        'Rilis awal Tak Kasirin POS versi SaaS.',
        'Transaksi kasir lengkap: Dine In, Take Away, Delivery, Open Bill, serta manajemen Shift & Arus Kas.',
        'Dukungan penuh Mode Offline dengan sinkronisasi otomatis untuk transaksi, Open Bill, dan Shift saat internet kembali terhubung.',
        'Cetak struk otomatis ke printer Bluetooth & LAN untuk Kasir, Barista, Dapur, Captain Order, serta QR Code masukan pelanggan.',
        'Sistem Member & tukar poin langsung potong harga, plus dukungan Biaya Take Away dan sinkronisasi pengaturan dari Admin Web.',
        'Tampilan responsif untuk HP & Tablet dengan dukungan Light Mode dan Dark Mode.',
      ],
    ),
  ];
}
