import 'package:flutter/material.dart';

import '../models/download_history_item.dart';
import '../models/tiktok_video.dart';
import 'glass_container.dart';
import 'glass_theme.dart';

class MediaPreviewCard extends StatelessWidget {
  const MediaPreviewCard({
    super.key,
    required this.video,
    required this.isDownloading,
    required this.activeMediaType,
    required this.downloadProgress,
    required this.receivedBytes,
    required this.totalBytes,
    required this.onDownload,
    required this.onCancelDownload,
  });

  final TikTokVideo video;
  final bool isDownloading;
  final DownloadMediaType? activeMediaType;
  final double downloadProgress;
  final int receivedBytes;
  final int totalBytes;
  final ValueChanged<DownloadMediaType> onDownload;
  final VoidCallback onCancelDownload;

  String _formatMb(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final thumbWidth = screenWidth < 360 ? 86.0 : 102.0;
    final thumbHeight = screenWidth < 360 ? 118.0 : 140.0;

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _VideoThumbnail(
                coverUrl: video.coverUrl,
                durationText: video.formattedDuration,
                width: thumbWidth,
                height: thumbHeight,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _AuthorAvatar(
                          avatarUrl: video.authorAvatarUrl,
                          fallbackText: video.displayAuthor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                video.displayAuthor,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: GlassColors.textPrimary,
                                ),
                              ),
                              if (video.authorName.trim().isNotEmpty &&
                                  video.authorName.trim().toLowerCase() !=
                                      video.authorUsername.trim().toLowerCase())
                                Text(
                                  video.authorName.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: GlassColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      video.displayTitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: GlassColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MetaChip(
                          icon: Icons.schedule_rounded,
                          text: video.formattedDuration,
                        ),
                        if (video.hasHd)
                          const _MetaChip(
                            icon: Icons.hd_outlined,
                            text: 'HD Tersedia',
                          ),
                        if (video.hasMusic)
                          const _MetaChip(
                            icon: Icons.music_note_rounded,
                            text: 'MP3',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: GlassColors.glassBorder(0.10),
          ),
          const SizedBox(height: 16),

          // Panel progress unduhan saat aktif
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: isDownloading
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _DownloadProgressPanel(
                      mediaType: activeMediaType ?? DownloadMediaType.video,
                      progress: downloadProgress,
                      receivedLabel: _formatMb(receivedBytes),
                      totalLabel: totalBytes > 0 ? _formatMb(totalBytes) : null,
                      onCancel: onCancelDownload,
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Tombol Download Video (No Watermark)
          if (video.playUrl.isNotEmpty) ...[
            GlassButton(
              label: 'Download Video (No Watermark)',
              subtitle: video.formattedSize != null
                  ? 'Format MP4, ukuran ${video.formattedSize}'
                  : 'Simpan langsung ke Galeri',
              icon: Icons.videocam_outlined,
              variant: GlassButtonVariant.primary,
              isLoading: isDownloading &&
                  activeMediaType == DownloadMediaType.video,
              onPressed: isDownloading
                  ? null
                  : () => onDownload(DownloadMediaType.video),
              trailing: _FormatPill(label: video.formattedSize ?? 'MP4'),
            ),
            const SizedBox(height: 10),
          ],

          // Tombol Download Video HD (tampilkan hanya jika URL HD tersedia)
          if (video.hasHd) ...[
            GlassButton(
              label: 'Download Video HD',
              subtitle: video.formattedHdSize != null
                  ? 'Resolusi tinggi, ukuran ${video.formattedHdSize}'
                  : 'Kualitas jernih tanpa watermark',
              icon: Icons.high_quality_outlined,
              variant: GlassButtonVariant.secondary,
              isLoading: isDownloading &&
                  activeMediaType == DownloadMediaType.videoHd,
              onPressed: isDownloading
                  ? null
                  : () => onDownload(DownloadMediaType.videoHd),
              trailing: _FormatPill(label: video.formattedHdSize ?? 'HD'),
            ),
            const SizedBox(height: 10),
          ],

          // Tombol Download Musik (MP3)
          GlassButton(
            label: 'Download Musik (MP3)',
            subtitle: video.hasMusic
                ? (video.musicTitle ?? 'Simpan audio ke folder Music/TokSave')
                : 'Audio tidak tersedia untuk konten ini',
            icon: Icons.audiotrack_rounded,
            variant: GlassButtonVariant.secondary,
            isLoading: isDownloading &&
                activeMediaType == DownloadMediaType.audio,
            onPressed: (!video.hasMusic || isDownloading)
                ? null
                : () => onDownload(DownloadMediaType.audio),
            trailing: const _FormatPill(label: 'MP3'),
          ),
        ],
      ),
    );
  }
}

class _VideoThumbnail extends StatelessWidget {
  const _VideoThumbnail({
    required this.coverUrl,
    required this.durationText,
    required this.width,
    required this.height,
  });

  final String coverUrl;
  final String durationText;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          border: Border.all(color: GlassColors.glassBorder(0.14)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (coverUrl.isNotEmpty)
              Image.network(
                coverUrl,
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, wasSync) {
                  if (wasSync) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 260),
                    child: child,
                  );
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: GlassColors.silverMid,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.movie_outlined,
                    color: GlassColors.textMuted,
                    size: 28,
                  ),
                ),
              )
            else
              const Center(
                child: Icon(
                  Icons.movie_outlined,
                  color: GlassColors.textMuted,
                  size: 28,
                ),
              ),
            Positioned(
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  durationText,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: GlassColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthorAvatar extends StatelessWidget {
  const _AuthorAvatar({
    required this.avatarUrl,
    required this.fallbackText,
  });

  final String avatarUrl;
  final String fallbackText;

  @override
  Widget build(BuildContext context) {
    final cleaned = fallbackText.replaceAll('@', '').trim();
    final initial = cleaned.isNotEmpty ? cleaned[0].toUpperCase() : 'T';

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.10),
        border: Border.all(color: GlassColors.glassBorder(0.18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: avatarUrl.isNotEmpty
          ? Image.network(
              avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: GlassColors.textPrimary,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: GlassColors.textPrimary,
                ),
              ),
            ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: GlassColors.glassBorder(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: GlassColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: GlassColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatPill extends StatelessWidget {
  const _FormatPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: GlassColors.glassBorder(0.16)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: GlassColors.textPrimary,
        ),
      ),
    );
  }
}

class _DownloadProgressPanel extends StatelessWidget {
  const _DownloadProgressPanel({
    required this.mediaType,
    required this.progress,
    required this.receivedLabel,
    required this.totalLabel,
    required this.onCancel,
  });

  final DownloadMediaType mediaType;
  final double progress;
  final String receivedLabel;
  final String? totalLabel;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final isIndeterminate = progress < 0;
    final clamped = isIndeterminate ? 0.0 : progress.clamp(0.0, 1.0);
    final percentText =
        isIndeterminate ? 'Mengunduh...' : '${(clamped * 100).round()}%';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GlassColors.glassBorder(0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mengunduh ${mediaType.label}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: GlassColors.textPrimary,
                  ),
                ),
              ),
              Text(
                percentText,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: GlassColors.silverHighlight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: isIndeterminate
                ? LinearProgressIndicator(
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.09),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      GlassColors.silverHighlight,
                    ),
                  )
                : TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: clamped),
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.09),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          GlassColors.silverHighlight,
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  totalLabel != null
                      ? '$receivedLabel dari $totalLabel'
                      : 'Tersimpan sementara: $receivedLabel',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: GlassColors.textMuted,
                  ),
                ),
              ),
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: GlassColors.error,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: const Size(44, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Batalkan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
