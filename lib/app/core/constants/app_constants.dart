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
  static const String appName = 'TakKasirin';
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
      date: '31 Des 2026',
      highlights: [
        'Rilis awal TakKasirin Mobile versi SaaS multi-outlet.',
        'Transaksi kasir lengkap: Dine In, Take Away, Delivery, Open Bill, serta manajemen Shift & Arus Kas.',
        'Dukungan penuh Mode Offline dengan sinkronisasi otomatis untuk transaksi, Open Bill, dan Shift saat internet kembali terhubung.',
        'Cetak struk otomatis ke printer Bluetooth & LAN untuk Kasir, Barista, Dapur, Captain Order, plus dukungan Custom QR Code struk dari Admin Web.',
        'Sistem Member & tukar poin langsung potong harga, lengkap dengan ringkasan Poin Member (poin didapat, digunakan, dan sisa saldo) pada struk cetak & pratinjau.',
        'Tampilan responsif untuk HP & Tablet dengan dukungan Light Mode, Dark Mode, serta logo outlet dinamis dari Admin Web.',
      ],
    ),
  ];
}
