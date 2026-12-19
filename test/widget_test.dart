import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tiktok_downloader/models/tiktok_video.dart';
import 'package:tiktok_downloader/screens/home_screen.dart';
import 'package:tiktok_downloader/services/tiktok_service.dart';
import 'package:tiktok_downloader/widgets/glass_theme.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('TikTokService URL validation', () {
    final service = TikTokService();

    test('extracts valid vt.tiktok.com URL from shared text', () {
      final url = service.extractAndValidateUrl(
        'Lihat video ini! https://vt.tiktok.com/ZSNabcdef/ keren',
      );
      expect(url, 'https://vt.tiktok.com/ZSNabcdef/');
    });

    test('throws on empty input', () {
      expect(
        () => service.extractAndValidateUrl('   '),
        throwsA(isA<TikTokServiceException>()),
      );
    });

    test('throws on non-TikTok URL', () {
      expect(
        () => service.extractAndValidateUrl('https://youtube.com/watch?v=123'),
        throwsA(isA<TikTokServiceException>()),
      );
    });
  });

  group('TikTokVideo JSON parsing', () {
    test('normalizes relative TikWM URLs and detects HD/music availability', () {
      final video = TikTokVideo.fromTikWmJson(
        {
          'id': '730001',
          'title': 'Sample clip',
          'cover': '/cover/730001.jpg',
          'duration': 75,
          'play': '/play/730001.mp4',
          'hdplay': '/hdplay/730001.mp4',
          'music': '/music/730001.mp3',
          'size': 2621440,
          'hd_size': 6291456,
          'author': {
            'unique_id': 'creator_id',
            'nickname': 'Creator Name',
            'avatar': '/avatar/1.jpg',
          },
        },
        sourceUrl: 'https://www.tiktok.com/@creator_id/video/730001',
        baseHost: 'https://www.tikwm.com',
      );

      expect(video.coverUrl, 'https://www.tikwm.com/cover/730001.jpg');
      expect(video.playUrl, 'https://www.tikwm.com/play/730001.mp4');
      expect(video.hasHd, isTrue);
      expect(video.hasMusic, isTrue);
      expect(video.formattedDuration, '01:15');
      expect(video.displayAuthor, '@creator_id');
      expect(video.formattedSize, '2.5 MB');
      expect(video.formattedHdSize, '6.0 MB');
    });
  });

  group('HomeScreen UI flow', () {
    testWidgets('shows validation error on empty submit and switches tabs', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: GlassTheme.buildTheme(),
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TokSave'), findsOneWidget);
      expect(find.text('Ambil Video'), findsOneWidget);

      await tester.tap(find.text('Ambil Video'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Tautan masih kosong'),
        findsOneWidget,
      );

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada riwayat unduhan'), findsOneWidget);
    });

    testWidgets('opens Saweria donation link when Donasi button is tapped', (
      tester,
    ) async {
      Uri? launchedUri;

      await tester.pumpWidget(
        MaterialApp(
          theme: GlassTheme.buildTheme(),
          home: HomeScreen(
            onLaunchUrl: (uri) async {
              launchedUri = uri;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Donasi'), findsOneWidget);

      await tester.tap(find.text('Donasi'));
      await tester.pumpAndSettle();

      expect(launchedUri, Uri.parse('https://saweria.co/itoo28'));
    });
  });
}
