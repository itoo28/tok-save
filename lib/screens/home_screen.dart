import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/download_history_item.dart';
import '../models/tiktok_video.dart';
import '../services/download_service.dart';
import '../services/history_service.dart';
import '../services/tiktok_service.dart';
import '../widgets/ambient_background.dart';
import '../widgets/glass_container.dart';
import '../widgets/glass_theme.dart';
import '../widgets/history_list_item.dart';
import '../widgets/media_preview_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.tikTokService,
    this.downloadService,
    this.historyService,
    this.onLaunchUrl,
  });

  static final Uri donationUri = Uri.parse('https://saweria.co/itoo28');

  final TikTokService? tikTokService;
  final DownloadService? downloadService;
  final HistoryService? historyService;
  final Future<bool> Function(Uri uri)? onLaunchUrl;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TikTokService _tikTokService;
  late final DownloadService _downloadService;
  late final HistoryService _historyService;

  final TextEditingController _urlController = TextEditingController();
  final FocusNode _urlFocusNode = FocusNode();

  int _selectedTab = 0; // 0 = Unduh, 1 = Riwayat
  bool _isFetching = false;
  bool _isDownloading = false;
  DownloadMediaType? _activeMediaType;
  double _downloadProgress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  CancelToken? _cancelToken;

  TikTokVideo? _video;
  String? _errorMessage;
  List<DownloadHistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _tikTokService = widget.tikTokService ?? TikTokService();
    _downloadService = widget.downloadService ?? DownloadService();
    _historyService = widget.historyService ?? HistoryService();
    _urlController.addListener(_onInputChanged);
    _loadHistory();
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _urlController.removeListener(_onInputChanged);
    _urlController.dispose();
    _urlFocusNode.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadHistory() async {
    final items = await _historyService.loadHistory();
    if (!mounted) return;
    setState(() => _history = items);
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (text.isEmpty) {
        _showSnackBar('Clipboard masih kosong. Salin tautan TikTok terlebih dahulu.');
        return;
      }

      setState(() {
        _urlController.text = text;
        _urlController.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
        _errorMessage = null;
      });
    } catch (_) {
      _showSnackBar('Gagal membaca clipboard perangkat.', isError: true);
    }
  }

  void _clearInput() {
    if (_isDownloading) return;
    setState(() {
      _urlController.clear();
      _errorMessage = null;
      _video = null;
    });
    _urlFocusNode.requestFocus();
  }

  Future<void> _processLink() async {
    if (_isFetching || _isDownloading) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isFetching = true;
      _errorMessage = null;
    });

    try {
      final result = await _tikTokService.fetchVideoInfo(_urlController.text);
      if (!mounted) return;
      setState(() {
        _video = result;
        _isFetching = false;
      });
    } on TikTokServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _video = null;
        _errorMessage = e.message;
        _isFetching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _video = null;
        _errorMessage = 'Terjadi kendala saat memproses tautan. Coba lagi.';
        _isFetching = false;
      });
    }
  }

  Future<void> _startDownload(DownloadMediaType mediaType) async {
    final currentVideo = _video;
    if (currentVideo == null || _isDownloading) return;

    final token = CancelToken();
    setState(() {
      _isDownloading = true;
      _activeMediaType = mediaType;
      _downloadProgress = 0.0;
      _receivedBytes = 0;
      _totalBytes = 0;
      _cancelToken = token;
    });

    try {
      final result = await _downloadService.downloadMedia(
        video: currentVideo,
        mediaType: mediaType,
        cancelToken: token,
        onProgress: (progress, received, total) {
          if (!mounted) return;
          setState(() {
            _downloadProgress = progress;
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );

      final historyItem = DownloadHistoryItem(
        id: '${currentVideo.id}_${DateTime.now().millisecondsSinceEpoch}',
        title: currentVideo.displayTitle,
        authorUsername: currentVideo.displayAuthor,
        coverUrl: currentVideo.coverUrl,
        sourceUrl: currentVideo.sourceUrl,
        mediaType: mediaType,
        savedLocation: result.savedLocation,
        downloadedAt: DateTime.now(),
        durationSeconds: currentVideo.durationSeconds,
      );

      final updatedHistory = await _historyService.addItem(historyItem);

      if (!mounted) return;
      setState(() {
        _history = updatedHistory;
        _isDownloading = false;
        _activeMediaType = null;
        _cancelToken = null;
      });

      final isAudio = mediaType == DownloadMediaType.audio;
      final canOpenGallery = !isAudio && !kIsWeb;
      _showSnackBar(
        kIsWeb
            ? 'Unduhan ${mediaType.label} dibuka/dimulai di browser.'
            : isAudio
                ? 'Audio MP3 tersimpan di ${result.savedLocation}'
                : '${mediaType.label} tersimpan di ${result.savedLocation}',
        isSuccess: true,
        actionLabel: canOpenGallery ? 'Buka Galeri' : null,
        onAction: canOpenGallery ? () => _downloadService.openGallery() : null,
      );
    } on DownloadException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _activeMediaType = null;
        _cancelToken = null;
      });

      if (e.isCancelled) {
        _showSnackBar('Unduhan dibatalkan.');
        return;
      }

      _showSnackBar(
        e.message,
        isError: true,
        actionLabel: e.isPermissionDenied ? 'Pengaturan' : null,
        onAction: e.isPermissionDenied
            ? () => _downloadService.openDeviceSettings()
            : null,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _activeMediaType = null;
        _cancelToken = null;
      });
      _showSnackBar('Unduhan gagal: $e', isError: true);
    }
  }

  void _cancelDownload() {
    _cancelToken?.cancel('Dibatalkan pengguna');
  }

  Future<void> _deleteHistoryItem(DownloadHistoryItem item) async {
    final updated = await _historyService.removeItem(item.id);
    if (!mounted) return;
    setState(() => _history = updated);
  }

  Future<void> _confirmClearHistory() async {
    if (_history.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Hapus semua riwayat?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: GlassColors.textPrimary,
          ),
        ),
        content: const Text(
          'Daftar riwayat di aplikasi akan dibersihkan. File yang sudah tersimpan di perangkat tidak ikut terhapus.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: GlassColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: GlassColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus Semua',
              style: TextStyle(
                color: GlassColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _historyService.clearHistory();
      if (!mounted) return;
      setState(() => _history = []);
      _showSnackBar('Riwayat unduhan berhasil dibersihkan.');
    }
  }

  void _loadFromHistory(DownloadHistoryItem item) {
    if (_isDownloading) {
      _showSnackBar('Tunggu hingga unduhan yang berjalan selesai.');
      return;
    }
    setState(() {
      _selectedTab = 0;
      _urlController.text = item.sourceUrl;
      _errorMessage = null;
    });
    _processLink();
  }

  Future<void> _openDonationLink() async {
    try {
      final launcher = widget.onLaunchUrl;
      final launched = launcher != null
          ? await launcher(HomeScreen.donationUri)
          : await launchUrl(
              HomeScreen.donationUri,
              mode: LaunchMode.externalApplication,
              webOnlyWindowName: '_blank',
            );
      if (!launched && mounted) {
        _showSnackBar(
          'Tidak dapat membuka halaman donasi. Coba lagi.',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showSnackBar(
        'Gagal membuka halaman donasi. Coba lagi.',
        isError: true,
      );
    }
  }

  void _showSnackBar(
    String message, {
    bool isSuccess = false,
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    final accentColor = isError
        ? GlassColors.error
        : isSuccess
            ? GlassColors.success
            : GlassColors.silverHighlight;

    messenger.showSnackBar(
      SnackBar(
        duration: Duration(seconds: actionLabel != null ? 5 : 3),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : isSuccess
                      ? Icons.check_circle_outline_rounded
                      : Icons.info_outline_rounded,
              size: 19,
              color: accentColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  color: GlassColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: accentColor,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientGlassBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Column(
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 18),
                        _buildTabSwitcher(),
                      ],
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: _selectedTab == 0
                          ? _buildDownloaderTab()
                          : _buildHistoryTab(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: GlassColors.glassBorder(0.22),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/logo.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: Colors.white.withValues(alpha: 0.08),
              child: const Icon(
                Icons.download_rounded,
                color: GlassColors.silverHighlight,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TokSave',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: GlassColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Video tanpa watermark dan audio MP3',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  color: GlassColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _DonateButton(onTap: _openDonationLink),
      ],
    );
  }

  Widget _buildTabSwitcher() {
    return GlassContainer(
      padding: const EdgeInsets.all(4),
      borderRadius: 16,
      blurSigma: 14,
      fillAlpha: 0.06,
      borderAlpha: 0.13,
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Unduh',
              icon: Icons.download_rounded,
              selected: _selectedTab == 0,
              onTap: () => setState(() => _selectedTab = 0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: _history.isEmpty ? 'Riwayat' : 'Riwayat (${_history.length})',
              icon: Icons.history_rounded,
              selected: _selectedTab == 1,
              onTap: () => setState(() => _selectedTab = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloaderTab() {
    return SingleChildScrollView(
      key: const ValueKey('tab_downloader'),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputCard(),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: _buildResultSection(),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard() {
    final hasText = _urlController.text.isNotEmpty;

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tautan Video TikTok',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: GlassColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _urlFocusNode.hasFocus
                    ? GlassColors.glassBorder(0.32)
                    : GlassColors.glassBorder(0.14),
              ),
            ),
            child: Row(
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 14, right: 8),
                  child: Icon(
                    Icons.link_rounded,
                    size: 20,
                    color: GlassColors.textMuted,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    focusNode: _urlFocusNode,
                    enabled: !_isDownloading,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _processLink(),
                    style: const TextStyle(
                      fontSize: 14,
                      color: GlassColors.textPrimary,
                    ),
                    cursorColor: GlassColors.silverHighlight,
                    decoration: const InputDecoration(
                      hintText: 'Tempel tautan TikTok di sini...',
                      hintStyle: TextStyle(
                        fontSize: 13.5,
                        color: GlassColors.textMuted,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                if (hasText)
                  IconButton(
                    onPressed: _isDownloading ? null : _clearInput,
                    tooltip: 'Hapus tautan',
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: GlassColors.textSecondary,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 112,
                child: GlassButton(
                  label: 'Paste',
                  icon: Icons.content_paste_rounded,
                  variant: GlassButtonVariant.subtle,
                  height: 48,
                  onPressed: _isDownloading ? null : _pasteFromClipboard,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassButton(
                  label: _isFetching ? 'Memproses...' : 'Ambil Video',
                  icon: Icons.arrow_downward_rounded,
                  variant: GlassButtonVariant.primary,
                  height: 48,
                  isLoading: _isFetching,
                  onPressed: (_isFetching || _isDownloading) ? null : _processLink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultSection() {
    if (_isFetching) {
      return GlassContainer(
        key: const ValueKey('state_loading'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
        child: const Column(
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: GlassColors.silverHighlight,
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Mengambil metadata video TikTok...',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: GlassColors.textPrimary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Menyiapkan opsi video tanpa watermark dan audio MP3.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: GlassColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return GlassContainer(
        key: const ValueKey('state_error'),
        padding: const EdgeInsets.all(16),
        borderColor: GlassColors.error.withValues(alpha: 0.36),
        tintColor: GlassColors.error,
        fillAlpha: 0.08,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 20,
                  color: GlassColors.error,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: GlassColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _processLink,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
                style: TextButton.styleFrom(
                  foregroundColor: GlassColors.silverHighlight,
                  minimumSize: const Size(44, 40),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_video != null) {
      return MediaPreviewCard(
        key: ValueKey('preview_${_video!.id}'),
        video: _video!,
        isDownloading: _isDownloading,
        activeMediaType: _activeMediaType,
        downloadProgress: _downloadProgress,
        receivedBytes: _receivedBytes,
        totalBytes: _totalBytes,
        onDownload: _startDownload,
        onCancelDownload: _cancelDownload,
      );
    }

    // Idle state: tampilkan 3 riwayat terakhir jika ada, atau panduan ringkas.
    if (_history.isNotEmpty) {
      final recent = _history.take(3).toList();
      return Column(
        key: const ValueKey('state_recent'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Unduhan Terbaru',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: GlassColors.textSecondary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedTab = 1),
                style: TextButton.styleFrom(
                  foregroundColor: GlassColors.silverHighlight,
                  minimumSize: const Size(44, 38),
                ),
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in recent) ...[
            HistoryListItem(
              item: item,
              onTap: () => _loadFromHistory(item),
              onDelete: () => _deleteHistoryItem(item),
            ),
            const SizedBox(height: 10),
          ],
        ],
      );
    }

    return GlassContainer(
      key: const ValueKey('state_empty_guide'),
      padding: const EdgeInsets.all(18),
      fillAlpha: 0.05,
      borderAlpha: 0.11,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cara Menggunakan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: GlassColors.textPrimary,
            ),
          ),
          SizedBox(height: 12),
          _GuideRow(
            number: '1',
            text: 'Buka TikTok, tekan Bagikan lalu pilih Salin Tautan.',
          ),
          SizedBox(height: 10),
          _GuideRow(
            number: '2',
            text: 'Ketuk Paste di atas, lalu tekan Ambil Video.',
          ),
          SizedBox(height: 10),
          _GuideRow(
            number: '3',
            text: 'Unduh video tanpa watermark (MP4/HD) ke Galeri atau musik MP3 ke folder Music.',
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_history.isEmpty) {
      return Padding(
        key: const ValueKey('tab_history_empty'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          children: [
            GlassContainer(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.07),
                      border: Border.all(color: GlassColors.glassBorder(0.14)),
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      size: 24,
                      color: GlassColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Belum ada riwayat unduhan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: GlassColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Video dan audio MP3 yang berhasil Anda unduh akan tercatat otomatis di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: GlassColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  GlassButton(
                    label: 'Mulai Unduh Video',
                    icon: Icons.download_rounded,
                    variant: GlassButtonVariant.primary,
                    height: 46,
                    onPressed: () => setState(() => _selectedTab = 0),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      key: const ValueKey('tab_history_list'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_history.length} unduhan tersimpan',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: GlassColors.textSecondary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _confirmClearHistory,
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('Hapus Semua'),
                style: TextButton.styleFrom(
                  foregroundColor: GlassColors.error,
                  minimumSize: const Size(44, 40),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            itemCount: _history.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = _history[index];
              return HistoryListItem(
                item: item,
                onTap: () => _loadFromHistory(item),
                onDelete: () => _deleteHistoryItem(item),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DonateButton extends StatefulWidget {
  const _DonateButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_DonateButton> createState() => _DonateButtonState();
}

class _DonateButtonState extends State<_DonateButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(13);

    return Tooltip(
      message: 'Dukung via Saweria',
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) {
              if (_pressed != value) {
                setState(() => _pressed = value);
              }
            },
            borderRadius: radius,
            splashColor: const Color(0xFFF6C453).withValues(alpha: 0.18),
            highlightColor: const Color(0xFFF6C453).withValues(alpha: 0.10),
            child: Ink(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFFF6C453).withValues(alpha: 0.20),
                    const Color(0xFFF6C453).withValues(alpha: 0.08),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFF6C453).withValues(alpha: 0.34),
                  width: 1,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.volunteer_activism_rounded,
                    size: 16,
                    color: Color(0xFFF8D277),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Donasi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFFCE4A6),
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected
                ? Colors.white.withValues(alpha: 0.13)
                : Colors.transparent,
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected
                    ? GlassColors.textPrimary
                    : GlassColors.textMuted,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? GlassColors.textPrimary
                        : GlassColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.number,
    required this.text,
  });

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            color: Colors.white.withValues(alpha: 0.09),
            border: Border.all(color: GlassColors.glassBorder(0.16)),
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: GlassColors.silverHighlight,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: GlassColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
