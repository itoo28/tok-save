class TikTokVideo {
  const TikTokVideo({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.authorName,
    required this.authorUsername,
    required this.authorAvatarUrl,
    required this.durationSeconds,
    required this.playUrl,
    required this.sourceUrl,
    this.hdPlayUrl,
    this.musicUrl,
    this.musicTitle,
    this.musicAuthor,
    this.sizeBytes,
    this.hdSizeBytes,
  });

  final String id;
  final String title;
  final String coverUrl;
  final String authorName;
  final String authorUsername;
  final String authorAvatarUrl;
  final int durationSeconds;
  final String playUrl;
  final String? hdPlayUrl;
  final String? musicUrl;
  final String? musicTitle;
  final String? musicAuthor;
  final String sourceUrl;
  final int? sizeBytes;
  final int? hdSizeBytes;

  bool get hasHd =>
      hdPlayUrl != null &&
      hdPlayUrl!.trim().isNotEmpty &&
      hdPlayUrl != playUrl;

  bool get hasMusic => musicUrl != null && musicUrl!.trim().isNotEmpty;

  String get displayAuthor {
    final cleaned = authorUsername.trim();
    if (cleaned.isNotEmpty) {
      return cleaned.startsWith('@') ? cleaned : '@$cleaned';
    }
    final name = authorName.trim();
    return name.isNotEmpty ? name : '@tiktok_user';
  }

  String get displayTitle {
    final cleaned = title.trim();
    return cleaned.isNotEmpty ? cleaned : 'Video TikTok tanpa judul';
  }

  String get formattedDuration {
    if (durationSeconds <= 0) return '00:00';
    final hours = durationSeconds ~/ 3600;
    final minutes = (durationSeconds % 3600) ~/ 60;
    final seconds = durationSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
    }
    return '$mm:$ss';
  }

  String? get formattedSize => _formatBytes(sizeBytes);
  String? get formattedHdSize => _formatBytes(hdSizeBytes);

  static String? _formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return null;
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory TikTokVideo.fromTikWmJson(
    Map<String, dynamic> data, {
    required String sourceUrl,
    required String baseHost,
  }) {
    String normalizeUrl(dynamic raw) {
      final value = (raw ?? '').toString().trim();
      if (value.isEmpty) return '';
      if (value.startsWith('http://') || value.startsWith('https://')) {
        return value;
      }
      if (value.startsWith('//')) {
        return 'https:$value';
      }
      if (value.startsWith('/')) {
        return '$baseHost$value';
      }
      return value;
    }

    int? parseInt(dynamic raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw);
      return null;
    }

    final authorMap = data['author'] is Map<String, dynamic>
        ? data['author'] as Map<String, dynamic>
        : <String, dynamic>{};

    final musicInfo = data['music_info'] is Map<String, dynamic>
        ? data['music_info'] as Map<String, dynamic>
        : <String, dynamic>{};

    final cover = normalizeUrl(data['cover']).isNotEmpty
        ? normalizeUrl(data['cover'])
        : normalizeUrl(data['origin_cover']);

    final play = normalizeUrl(data['play']);
    final hdPlay = normalizeUrl(data['hdplay']);
    final music = normalizeUrl(data['music']).isNotEmpty
        ? normalizeUrl(data['music'])
        : normalizeUrl(musicInfo['play']);

    return TikTokVideo(
      id: (data['id'] ?? DateTime.now().millisecondsSinceEpoch).toString(),
      title: (data['title'] ?? '').toString(),
      coverUrl: cover,
      authorName: (authorMap['nickname'] ?? '').toString(),
      authorUsername: (authorMap['unique_id'] ?? '').toString(),
      authorAvatarUrl: normalizeUrl(authorMap['avatar']),
      durationSeconds: parseInt(data['duration']) ?? 0,
      playUrl: play,
      hdPlayUrl: hdPlay.isNotEmpty ? hdPlay : null,
      musicUrl: music.isNotEmpty ? music : null,
      musicTitle: (musicInfo['title'] ?? '').toString().trim().isNotEmpty
          ? (musicInfo['title'] ?? '').toString().trim()
          : null,
      musicAuthor: (musicInfo['author'] ?? '').toString().trim().isNotEmpty
          ? (musicInfo['author'] ?? '').toString().trim()
          : null,
      sourceUrl: sourceUrl,
      sizeBytes: parseInt(data['size']),
      hdSizeBytes: parseInt(data['hd_size']),
    );
  }
}
