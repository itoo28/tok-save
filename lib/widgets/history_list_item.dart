import 'package:flutter/material.dart';

import '../models/download_history_item.dart';
import 'glass_container.dart';
import 'glass_theme.dart';

class HistoryListItem extends StatelessWidget {
  const HistoryListItem({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final DownloadHistoryItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      blurSigma: 14,
      fillAlpha: 0.06,
      borderAlpha: 0.12,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: Colors.white.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 52,
                    height: 64,
                    color: Colors.white.withValues(alpha: 0.07),
                    child: item.coverUrl.isNotEmpty
                        ? Image.network(
                            item.coverUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _fallbackIcon(),
                          )
                        : _fallbackIcon(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: GlassColors.glassBorder(0.16),
                              ),
                            ),
                            child: Text(
                              item.mediaType.shortBadge,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: GlassColors.silverHighlight,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.authorUsername,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: GlassColors.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            item.formattedTime,
                            style: const TextStyle(
                              fontSize: 11,
                              color: GlassColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: GlassColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.savedLocation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: GlassColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus dari riwayat',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: GlassColors.textMuted,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallbackIcon() {
    return Center(
      child: Icon(
        item.mediaType == DownloadMediaType.audio
            ? Icons.music_note_rounded
            : Icons.videocam_outlined,
        size: 22,
        color: GlassColors.textMuted,
      ),
    );
  }
}
