enum DownloadMediaType {
  video,
  videoHd,
  audio;

  String get label {
    switch (this) {
      case DownloadMediaType.video:
        return 'Video MP4';
      case DownloadMediaType.videoHd:
        return 'Video HD';
      case DownloadMediaType.audio:
        return 'Musik MP3';
    }
  }

  String get shortBadge {
    switch (this) {
      case DownloadMediaType.video:
        return 'MP4';
      case DownloadMediaType.videoHd:
        return 'HD';
      case DownloadMediaType.audio:
        return 'MP3';
    }
  }

  static DownloadMediaType fromName(String? value) {
    return DownloadMediaType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DownloadMediaType.video,
    );
  }
}

class DownloadHistoryItem {
  const DownloadHistoryItem({
    required this.id,
    required this.title,
    required this.authorUsername,
    required this.coverUrl,
    required this.sourceUrl,
    required this.mediaType,
    required this.savedLocation,
    required this.downloadedAt,
    required this.durationSeconds,
  });

  final String id;
  final String title;
  final String authorUsername;
  final String coverUrl;
  final String sourceUrl;
  final DownloadMediaType mediaType;
  final String savedLocation;
  final DateTime downloadedAt;
  final int durationSeconds;

  String get formattedDuration {
    if (durationSeconds <= 0) return '00:00';
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedTime {
    final now = DateTime.now();
    final diff = now.difference(downloadedAt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    final dd = downloadedAt.day.toString().padLeft(2, '0');
    final mm = downloadedAt.month.toString().padLeft(2, '0');
    final hh = downloadedAt.hour.toString().padLeft(2, '0');
    final min = downloadedAt.minute.toString().padLeft(2, '0');
    return '$dd/$mm $hh:$min';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'authorUsername': authorUsername,
      'coverUrl': coverUrl,
      'sourceUrl': sourceUrl,
      'mediaType': mediaType.name,
      'savedLocation': savedLocation,
      'downloadedAt': downloadedAt.toIso8601String(),
      'durationSeconds': durationSeconds,
    };
  }

  factory DownloadHistoryItem.fromJson(Map<String, dynamic> json) {
    return DownloadHistoryItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Video TikTok').toString(),
      authorUsername: (json['authorUsername'] ?? '@tiktok_user').toString(),
      coverUrl: (json['coverUrl'] ?? '').toString(),
      sourceUrl: (json['sourceUrl'] ?? '').toString(),
      mediaType: DownloadMediaType.fromName(json['mediaType']?.toString()),
      savedLocation: (json['savedLocation'] ?? '').toString(),
      downloadedAt:
          DateTime.tryParse((json['downloadedAt'] ?? '').toString()) ??
              DateTime.now(),
      durationSeconds: json['durationSeconds'] is int
          ? json['durationSeconds'] as int
          : int.tryParse((json['durationSeconds'] ?? '0').toString()) ?? 0,
    );
  }
}
