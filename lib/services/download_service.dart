import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/download_history_item.dart';
import '../models/tiktok_video.dart';
import 'web_downloader_stub.dart'
    if (dart.library.js_interop) 'web_downloader_web.dart';

class DownloadException implements Exception {
  const DownloadException(
    this.message, {
    this.isPermissionDenied = false,
    this.isCancelled = false,
  });

  final String message;
  final bool isPermissionDenied;
  final bool isCancelled;

  @override
  String toString() => message;
}

class DownloadResult {
  const DownloadResult({
    required this.savedLocation,
    required this.mediaType,
  });

  final String savedLocation;
  final DownloadMediaType mediaType;
}

typedef DownloadProgressCallback = void Function(
  double progress,
  int receivedBytes,
  int totalBytes,
);

class DownloadService {
  DownloadService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(minutes: 5),
                followRedirects: true,
                maxRedirects: 5,
                headers: const {
                  'User-Agent':
                      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
                  'Referer': 'https://www.tiktok.com/',
                },
              ),
            );

  static const MethodChannel _mediaStoreChannel = MethodChannel(
    'com.toksave.tiktok_downloader/media_store',
  );
  static const String _albumName = 'TokSave';

  final Dio _dio;

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<int> _getAndroidSdkInt() async {
    if (!_isAndroid) return 0;
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      return info.version.sdkInt;
    } catch (_) {
      return 33;
    }
  }

  /// Memastikan izin penyimpanan/media telah diberikan sesuai versi Android.
  Future<void> _ensurePermission(DownloadMediaType mediaType) async {
    if (!_isAndroid) return;

    final sdkInt = await _getAndroidSdkInt();

    if (mediaType == DownloadMediaType.audio) {
      if (sdkInt <= 28) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          throw DownloadException(
            status.isPermanentlyDenied
                ? 'Izin penyimpanan ditolak permanen. Buka Pengaturan untuk mengaktifkan izin penyimpanan.'
                : 'Izin penyimpanan diperlukan untuk menyimpan file musik MP3.',
            isPermissionDenied: true,
          );
        }
      }
      return;
    }

    // Android 10 (API 29) ke bawah memerlukan izin storage untuk menulis ke album publik.
    if (sdkInt <= 29) {
      final storagePerm = await Permission.storage.request();
      if (!storagePerm.isGranted) {
        throw DownloadException(
          storagePerm.isPermanentlyDenied
              ? 'Izin penyimpanan ditolak permanen. Aktifkan izin di Pengaturan aplikasi.'
              : 'Izin penyimpanan diperlukan untuk menyimpan video ke Galeri.',
          isPermissionDenied: true,
        );
      }
    }

    final hasGalAccess = await Gal.hasPermission(toAlbum: true);
    if (!hasGalAccess) {
      final granted = await Gal.requestPermission(toAlbum: true);
      if (!granted) {
        throw const DownloadException(
          'Izin menyimpan ke Galeri ditolak. Izinkan akses media agar video dapat disimpan.',
          isPermissionDenied: true,
        );
      }
    }
  }

  Future<Directory> _resolveTempDirectory() async {
    try {
      return await getTemporaryDirectory();
    } catch (_) {
      if (_isAndroid) {
        try {
          final nativeCache =
              await _mediaStoreChannel.invokeMethod<String>('getCacheDir');
          if (nativeCache != null && nativeCache.isNotEmpty) {
            return Directory(nativeCache);
          }
        } catch (_) {}
      }
      return Directory.systemTemp;
    }
  }

  String _sanitizeFileName(String raw, {required String fallback}) {
    final cleaned = raw
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
    if (cleaned.isEmpty) return fallback;
    return cleaned.length > 42 ? cleaned.substring(0, 42) : cleaned;
  }

  /// Mengunduh video (No Watermark / HD) atau audio (MP3) dengan progress real-time.
  Future<DownloadResult> downloadMedia({
    required TikTokVideo video,
    required DownloadMediaType mediaType,
    required DownloadProgressCallback onProgress,
    CancelToken? cancelToken,
  }) async {
    final downloadUrl = switch (mediaType) {
      DownloadMediaType.video => video.playUrl,
      DownloadMediaType.videoHd => video.hdPlayUrl ?? '',
      DownloadMediaType.audio => video.musicUrl ?? '',
    };

    if (downloadUrl.isEmpty) {
      throw const DownloadException(
        'Tautan unduhan tidak tersedia untuk format yang dipilih.',
      );
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = mediaType == DownloadMediaType.audio ? 'mp3' : 'mp4';
    final baseName = _sanitizeFileName(
      mediaType == DownloadMediaType.audio
          ? (video.musicTitle ?? video.authorUsername)
          : video.authorUsername,
      fallback: 'tiktok',
    );
    final suffix = mediaType == DownloadMediaType.videoHd ? '_HD' : '';
    final fileName = 'TokSave_$baseName${suffix}_$timestamp.$extension';

    // Mode browser (misalnya saat testing di Chrome): unduh langsung via browser.
    if (kIsWeb) {
      try {
        onProgress(0.5, 0, 0);
        final saved = await triggerWebDownload(
          url: downloadUrl,
          fileName: fileName,
        );
        onProgress(1.0, 0, 0);
        return DownloadResult(savedLocation: saved, mediaType: mediaType);
      } catch (e) {
        throw DownloadException('Gagal memulai unduhan di browser: $e');
      }
    }

    String? tempFilePath;

    try {
      await _ensurePermission(mediaType);

      final tempDir = await _resolveTempDirectory();
      tempFilePath = '${tempDir.path}${Platform.pathSeparator}$fileName';

      await _dio.download(
        downloadUrl,
        tempFilePath,
        cancelToken: cancelToken,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            final ratio = (received / total).clamp(0.0, 1.0);
            onProgress(ratio, received, total);
          } else {
            onProgress(-1, received, total);
          }
        },
      );

      final downloadedFile = File(tempFilePath);
      if (!await downloadedFile.exists() || await downloadedFile.length() == 0) {
        throw const DownloadException(
          'File yang diunduh kosong atau rusak. Coba unduh ulang.',
        );
      }

      if (mediaType == DownloadMediaType.audio) {
        final savedLocation = await _saveAudioToDevice(tempFilePath, fileName);
        return DownloadResult(
          savedLocation: savedLocation,
          mediaType: mediaType,
        );
      } else {
        await Gal.putVideo(tempFilePath, album: _albumName);
        return DownloadResult(
          savedLocation: 'Galeri / $_albumName',
          mediaType: mediaType,
        );
      }
    } on DownloadException {
      rethrow;
    } on GalException catch (e) {
      if (e.type == GalExceptionType.permissionDenied) {
        throw const DownloadException(
          'Izin akses Galeri ditolak. Berikan izin penyimpanan di Pengaturan.',
          isPermissionDenied: true,
        );
      }
      if (e.type == GalExceptionType.notEnoughSpace) {
        throw const DownloadException(
          'Ruang penyimpanan perangkat tidak mencukupi.',
        );
      }
      throw DownloadException('Gagal menyimpan video ke Galeri: ${e.type.message}');
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const DownloadException(
          'Unduhan dibatalkan.',
          isCancelled: true,
        );
      }
      if (e.type == DioExceptionType.connectionError) {
        throw const DownloadException(
          'Koneksi internet terputus saat mengunduh. Coba lagi.',
        );
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.transformTimeout) {
        throw const DownloadException(
          'Waktu unduhan habis karena koneksi lambat. Coba lagi.',
        );
      }
      final code = e.response?.statusCode;
      throw DownloadException(
        code != null
            ? 'Server menolak unduhan (HTTP $code). Proses ulang tautan lalu coba lagi.'
            : 'Gagal mengunduh file dari server. Tautan mungkin sudah kedaluwarsa, proses ulang link.',
      );
    } catch (e) {
      throw DownloadException('Gagal memproses unduhan: $e');
    } finally {
      if (tempFilePath != null) {
        final tempFile = File(tempFilePath);
        if (await tempFile.exists()) {
          try {
            await tempFile.delete();
          } catch (_) {}
        }
      }
    }
  }

  Future<String> _saveAudioToDevice(String tempPath, String fileName) async {
    if (_isAndroid) {
      try {
        final savedPath = await _mediaStoreChannel.invokeMethod<String>(
          'saveAudioToMusic',
          {
            'sourcePath': tempPath,
            'fileName': fileName,
          },
        );
        if (savedPath != null && savedPath.isNotEmpty) {
          return savedPath;
        }
      } on PlatformException {
        // Fallback ke direktori eksternal jika MediaStore gagal.
      }
    }

    final fallbackDirs = [
      Directory('/storage/emulated/0/Music/TokSave'),
      Directory('/storage/emulated/0/Download/TokSave'),
    ];

    for (final dir in fallbackDirs) {
      try {
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final target = File('${dir.path}${Platform.pathSeparator}$fileName');
        await File(tempPath).copy(target.path);
        return target.path;
      } catch (_) {
        continue;
      }
    }

    final appDir =
        await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final targetDir = Directory('${appDir.path}${Platform.pathSeparator}TokSave_Audio');
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final targetFile = File('${targetDir.path}${Platform.pathSeparator}$fileName');
    await File(tempPath).copy(targetFile.path);
    return targetFile.path;
  }

  Future<void> openGallery() async {
    if (kIsWeb) return;
    try {
      await Gal.open();
    } catch (_) {}
  }

  Future<void> openDeviceSettings() async {
    if (kIsWeb) return;
    await openAppSettings();
  }
}
