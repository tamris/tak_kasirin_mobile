import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../core/constants/app_constants.dart';
import 'storage_service.dart';

class AppUpdateService extends GetxService {
  static const _channel = MethodChannel('com.takkasirin.pos/permissions');
  bool _dialogShown = false;

  @override
  void onReady() {
    super.onReady();
    Future.delayed(const Duration(milliseconds: 1500), () {
      checkForUpdate();
    });
  }

  Future<void> checkForUpdate({bool manual = false}) async {
    if (_dialogShown && !manual) return;

    try {
      final storage = Get.find<StorageService>();
      final baseUrl = storage.baseUrl.replaceAll(RegExp(r'/+$'), '');
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: {'Accept': 'application/json'},
      ));

      final response = await dio.get('$baseUrl/app/version');
      final body = response.data;
      if (body is! Map || body['status'] != 'success' || body['data'] is! Map) {
        return;
      }

      final data = Map<String, dynamic>.from(body['data'] as Map);
      final serverBuild = int.tryParse('${data['build_number'] ?? 0}') ?? 0;
      final localBuild = int.tryParse(AppConstants.appBuild) ?? 1;

      if (serverBuild <= localBuild) {
        return;
      }

      final version = '${data['version'] ?? ''}'.trim();
      final downloadUrl = '${data['download_url'] ?? ''}'.trim();
      final releaseNotes = '${data['release_notes'] ?? ''}'.trim();
      final fileSize = '${data['file_size_formatted'] ?? ''}'.trim();
      final isMandatory = data['is_mandatory'] == true || data['is_mandatory'] == 1;

      if (downloadUrl.isEmpty) return;

      _showUpdateDialog(
        version: version,
        buildNumber: serverBuild,
        downloadUrl: downloadUrl,
        releaseNotes: releaseNotes,
        fileSize: fileSize,
        isMandatory: isMandatory,
      );
    } catch (_) {
      // Abaikan error jaringan agar mode offline-first tetap lancar
    }
  }

  void _showUpdateDialog({
    required String version,
    required int buildNumber,
    required String downloadUrl,
    required String releaseNotes,
    required String fileSize,
    required bool isMandatory,
  }) {
    if (Get.isDialogOpen == true && _dialogShown) return;
    _dialogShown = true;

    Get.dialog(
      PopScope(
        canPop: !isMandatory,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
          contentPadding: const EdgeInsets.fromLTRB(22, 4, 22, 16),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isMandatory
                      ? Colors.amber.withValues(alpha: 0.15)
                      : const Color(0xFF102F15).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isMandatory ? Icons.system_update_rounded : Icons.download_rounded,
                  size: 20,
                  color: isMandatory ? Colors.amber.shade800 : const Color(0xFF102F15),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMandatory ? 'Pembaruan Wajib Tersedia' : 'Pembaruan Tersedia',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Versi $version${fileSize.isNotEmpty ? ' · $fileSize' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isMandatory
                    ? 'Perbarui TakKasirin ke versi terbaru untuk menjaga keamanan dan kelancaran transaksi Anda.'
                    : 'Versi terbaru TakKasirin kini tersedia dengan peningkatan performa dan stabilitas.',
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
              if (releaseNotes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Catatan Rilis:',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        releaseNotes,
                        style: const TextStyle(fontSize: 12, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (!isMandatory)
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Nanti Saja'),
              ),
            ElevatedButton.icon(
              onPressed: () => _openDownloadUrl(downloadUrl),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF102F15),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              ),
              icon: const Icon(Icons.download_rounded, size: 17),
              label: const Text('Perbarui Sekarang'),
            ),
          ],
        ),
      ),
      barrierDismissible: !isMandatory,
    );
  }

  static const Set<String> _allowedDownloadHosts = {
    'takkasirin.appslab.ai.id',
    'github.com',
    'objects.githubusercontent.com',
  };

  Future<void> _openDownloadUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        !_allowedDownloadHosts.contains(uri.host.toLowerCase())) {
      Get.snackbar(
        'Tautan Tidak Valid',
        'Tautan unduhan pembaruan tidak berasal dari sumber resmi.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      await _channel.invokeMethod('openUrl', {'url': uri.toString()});
    } catch (_) {
      Get.snackbar(
        'Gagal Membuka Browser',
        'Silakan buka ${uri.toString()} secara manual di browser.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
