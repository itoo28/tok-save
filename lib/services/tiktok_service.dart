import 'package:dio/dio.dart';

import '../models/tiktok_video.dart';

class TikTokServiceException implements Exception {
  const TikTokServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Layanan API untuk mengambil metadata dan URL unduhan TikTok.
///
/// Seluruh pemanggilan API publik dipusatkan di kelas ini agar mudah diganti
/// dengan penyedia API lain tanpa mengubah UI atau logika unduhan.
class TikTokService {
  TikTokService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 25),
                sendTimeout: const Duration(seconds: 20),
                headers: const {
                  'Accept': 'application/json',
                  'User-Agent': 'TokSave-Android/1.0',
                },
              ),
            );

  static const String _apiEndpoint = 'https://www.tikwm.com/api/';
  static const String _baseHost = 'https://www.tikwm.com';

  final Dio _dio;

  static final RegExp _urlPattern = RegExp(
    r'https?://[^\s]+',
    caseSensitive: false,
  );

  static const List<String> _allowedHosts = [
    'tiktok.com',
    'www.tiktok.com',
    'm.tiktok.com',
    'vm.tiktok.com',
    'vt.tiktok.com',
    'douyin.com',
    'www.douyin.com',
    'v.douyin.com',
  ];

  /// Mengekstrak dan memvalidasi tautan TikTok dari teks yang ditempel pengguna.
  String extractAndValidateUrl(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      throw const TikTokServiceException(
        'Tautan masih kosong. Tempel tautan video TikTok terlebih dahulu.',
      );
    }

    final match = _urlPattern.firstMatch(trimmed);
    var candidate = match != null ? match.group(0)! : trimmed;
    candidate = candidate.replaceAll(RegExp(r'[)\],.!?;:]+$'), '');

    if (!candidate.startsWith('http://') && !candidate.startsWith('https://')) {
      if (candidate.contains('tiktok.com') || candidate.contains('douyin.com')) {
        candidate = 'https://$candidate';
      } else {
        throw const TikTokServiceException(
          'Tautan tidak valid. Pastikan Anda menempel tautan dari TikTok.',
        );
      }
    }

    final uri = Uri.tryParse(candidate);
    if (uri == null || uri.host.isEmpty) {
      throw const TikTokServiceException(
        'Format tautan tidak dikenali. Periksa kembali tautan TikTok Anda.',
      );
    }

    final host = uri.host.toLowerCase();
    final isTikTokHost = _allowedHosts.any(
      (allowed) => host == allowed || host.endsWith('.$allowed'),
    );

    if (!isTikTokHost) {
      throw const TikTokServiceException(
        'Tautan bukan berasal dari TikTok. Gunakan tautan tiktok.com, vt.tiktok.com, atau vm.tiktok.com.',
      );
    }

    return candidate;
  }

  /// Mengambil metadata video serta tautan video (No Watermark, HD) dan audio MP3.
  Future<TikTokVideo> fetchVideoInfo(String rawInput) async {
    final validatedUrl = extractAndValidateUrl(rawInput);

    try {
      final response = await _dio.post<dynamic>(
        _apiEndpoint,
        data: FormData.fromMap({
          'url': validatedUrl,
          'hd': 1,
        }),
      );

      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const TikTokServiceException(
          'Respons server tidak sesuai format. Coba beberapa saat lagi.',
        );
      }

      final code = body['code'];
      final serverMessage = (body['msg'] ?? '').toString().trim();

      if (code != 0) {
        final lower = serverMessage.toLowerCase();
        if (lower.contains('limit') || lower.contains('frequent') || lower.contains('1 request')) {
          throw const TikTokServiceException(
            'Server sedang membatasi permintaan. Tunggu beberapa detik lalu coba lagi.',
          );
        }
        if (lower.contains('not found') || lower.contains('private') || lower.contains('deleted')) {
          throw const TikTokServiceException(
            'Video tidak ditemukan atau bersifat privat. Pastikan tautan video publik.',
          );
        }
        throw TikTokServiceException(
          serverMessage.isNotEmpty
              ? 'Gagal mengambil data video: $serverMessage'
              : 'Video tidak dapat diproses. Periksa kembali tautan TikTok Anda.',
        );
      }

      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const TikTokServiceException(
          'Metadata video tidak tersedia untuk tautan ini.',
        );
      }

      final video = TikTokVideo.fromTikWmJson(
        data,
        sourceUrl: validatedUrl,
        baseHost: _baseHost,
      );

      if (video.playUrl.isEmpty && !video.hasMusic) {
        throw const TikTokServiceException(
          'Tautan media tidak ditemukan. Konten mungkin berupa slideshow atau dibatasi.',
        );
      }

      return video;
    } on TikTokServiceException {
      rethrow;
    } on DioException catch (e) {
      throw TikTokServiceException(_mapDioError(e));
    } catch (_) {
      throw const TikTokServiceException(
        'Terjadi kesalahan tak terduga saat memproses tautan. Coba lagi.',
      );
    }
  }

  String _mapDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'Koneksi ke server habis waktu. Periksa jaringan internet Anda lalu coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak ada koneksi internet. Pastikan Wi-Fi atau data seluler aktif.';
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        if (statusCode == 429) {
          return 'Terlalu banyak permintaan ke API. Tunggu beberapa detik lalu coba lagi.';
        }
        if (statusCode != null && statusCode >= 500) {
          return 'Server API sedang mengalami gangguan ($statusCode). Coba lagi nanti.';
        }
        return 'Server menolak permintaan (kode ${statusCode ?? '-'}).';
      case DioExceptionType.cancel:
        return 'Permintaan dibatalkan.';
      case DioExceptionType.badCertificate:
        return 'Sertifikat keamanan server bermasalah. Periksa tanggal dan waktu perangkat.';
      case DioExceptionType.unknown:
        return 'Gagal terhubung ke server. Periksa koneksi internet Anda.';
    }
  }
}
