import 'dart:io';

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/export_sheet.dart';
import 'package:design_maker/screens/editor/video_timeline_panel.dart';
import 'package:design_maker/services/canvas_exporter.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:design_maker/services/svg_exporter.dart';
import 'package:design_maker/widgets/camera_roll_sheet.dart';
import 'package:design_maker/widgets/downloading_sheet.dart';
import 'package:design_maker/widgets/editor_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    JsonFileStore.memoryOverride = {};
  });

  tearDown(() {
    JsonFileStore.memoryOverride = null;
  });

  Widget wrapCanvas(Draft draft) => LiquidGlassWidgets.wrap(
    theme: const GlassThemeData.minimal(),
    brightnessResolver: Theme.maybeBrightnessOf,
    child: MaterialApp(home: CanvasScreen(draft: draft)),
  );

  test('video element and page audio round-trip cleanly through JSON', () {
    final clip = EditorElement(
      id: 'vid1',
      type: ElementType.video,
      width: 1080,
      height: 1920,
      videoPath: '/tmp/clip.mp4',
      videoDurationMs: 7000,
      videoTrimStartMs: 1000,
      videoTrimEndMs: 5000,
      videoVolume: 0.6,
      videoMuted: true,
      videoSpeed: 1.5,
      videoIsOverlay: true,
      timelineStartMs: 2500,
    );
    final copied = clip.copy();
    expect(copied.type, ElementType.video);
    expect(copied.videoPath, '/tmp/clip.mp4');
    expect(copied.videoDurationMs, 7000);
    expect(copied.videoTrimStartMs, 1000);
    expect(copied.videoTrimEndMs, 5000);
    expect(copied.videoVolume, 0.6);
    expect(copied.videoMuted, isTrue);
    expect(copied.videoSpeed, 1.5);
    expect(copied.videoIsOverlay, isTrue);
    expect(copied.timelineStartMs, 2500);
    expect(copied.trimmedVideoDurationMs, (4000 / 1.5).round());

    final plainPage = CanvasPage();
    expect(plainPage.toJson().containsKey('audioPath'), isFalse);

    final audioPage = CanvasPage.fromJson(
      CanvasPage(
        audioPath: '/tmp/song.mp3',
        audioLabel: 'song.mp3',
        audioVolume: 0.75,
      ).toJson(),
    );
    expect(audioPage.audioPath, '/tmp/song.mp3');
    expect(audioPage.audioLabel, 'song.mp3');
    expect(audioPage.audioVolume, 0.75);

    final svg = SvgExporter.buildSvg(
      width: 1080,
      height: 1920,
      backgroundColor: Colors.black,
      elements: [clip],
    );
    expect(svg, contains('<rect '));
  });

  testWidgets('Video timeline panel and contextual bar render and split clips', (
    tester,
  ) async {
    final clip = EditorElement(
      id: 'vid1',
      type: ElementType.video,
      x: 100,
      y: 100,
      width: 880,
      height: 880,
      videoPath: '',
      videoDurationMs: 7000,
      videoTrimEndMs: 7000,
    );
    final draft = Draft(
      id: 'video_test',
      title: 'Video Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
      elements: [clip],
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    // Timeline panel appears automatically when a video exists on the page.
    expect(find.byKey(const ValueKey('video-timeline-panel')), findsOneWidget);
    expect(find.text('0:00 / 0:07'), findsOneWidget);
    expect(find.text('Add elements'), findsOneWidget);
    expect(find.text('Add audio'), findsOneWidget);
    expect(find.text('7.0s'), findsOneWidget);
    expect(find.byKey(const ValueKey('video-timeline-add-clip')), findsOneWidget);

    // The timeline `+` opens the Media / Camera Roll / Blank popover.
    await tester.tap(find.byKey(const ValueKey('video-timeline-add-clip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('video-add-clip-popover')), findsOneWidget);
    expect(find.text('Media'), findsOneWidget);
    expect(find.text('Camera Roll'), findsOneWidget);
    expect(find.text('Blank'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('video-add-clip-popover')), findsNothing);

    // Select the clip from the timeline and verify contextual toolbar actions.
    await tester.tap(find.byKey(const ValueKey('video-clip-vid1')));
    await tester.pumpAndSettle();
    expect(find.text('Replace'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Trim'), findsOneWidget);
    expect(find.text('Split'), findsOneWidget);
    expect(find.text('Overlay'), findsOneWidget);

    // Split creates two 3.5s clips.
    await tester.tap(find.text('Split'));
    await tester.pumpAndSettle();
    expect(find.text('3.5s'), findsNWidgets(2));

    // Undo restores the single 7.0s clip.
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('7.0s'), findsOneWidget);

    // Collapse chevron hides the timeline tracks cleanly.
    await tester.tap(find.byKey(const ValueKey('video-timeline-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Add elements'), findsNothing);
    expect(find.byType(VideoTimelinePanel), findsOneWidget);

    // Re-expand and verify Add elements popover shows Elements + Text.
    await tester.tap(find.byKey(const ValueKey('video-timeline-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('video-lane-elements')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('video-add-elements-popover')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('video-popover-elements')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('video-popover-text')), findsOneWidget);

    // Tapping Elements opens the Elements sheet and hides the timeline.
    await tester.tap(find.byKey(const ValueKey('video-popover-elements')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('video-add-elements-popover')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('elements-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('video-timeline-panel')), findsNothing);
  });

  testWidgets('Timeline scroll seeks to first and last frames while playing', (
    tester,
  ) async {
    final clip = EditorElement(
      id: 'vid1',
      type: ElementType.video,
      width: 880,
      height: 880,
      videoPath: '',
      videoDurationMs: 7000,
      videoTrimEndMs: 7000,
    );
    final playhead = ValueNotifier<int>(0);
    final playing = ValueNotifier<bool>(false);
    var lastSeek = -1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 220,
            child: VideoTimelinePanel(
              clips: [clip],
              selectedId: 'vid1',
              thumbnailsByPath: const {},
              playheadListenable: playhead,
              playingListenable: playing,
              totalDurationMs: 7000,
              collapsed: false,
              onToggleCollapsed: () {},
              onTogglePlay: () {},
              onSeek: (ms) {
                lastSeek = ms;
                playing.value = false;
                playhead.value = ms;
              },
              onSelectClip: (_) {},
              onTrimChanged: (_, _, _) {},
              onTrimEnd: () {},
              onAddMedia: () {},
              onAddCameraRoll: () {},
              onAddBlank: () {},
              onAddBlankBetween: (_) {},
              onTransitionChanged: (_, _, _) {},
              onAddElements: () {},
              onAddAudio: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    playing.value = true;
    playhead.value = 2000;
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(lastSeek, 0);
    expect(playhead.value, 0);
    expect(playing.value, isFalse);

    playing.value = true;
    playhead.value = 7000;
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    expect(lastSeek, 7000);
    expect(playhead.value, 7000);
    expect(playing.value, isFalse);
  });

  testWidgets('Add clip menu pauses playback and closes when timeline scrolls', (
    tester,
  ) async {
    final clip = EditorElement(
      id: 'vid1',
      type: ElementType.video,
      width: 880,
      height: 880,
      videoPath: '',
      videoDurationMs: 2000,
      videoTrimEndMs: 2000,
    );
    final playhead = ValueNotifier<int>(0);
    final playing = ValueNotifier<bool>(true);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 220,
            child: VideoTimelinePanel(
              clips: [clip],
              selectedId: 'vid1',
              thumbnailsByPath: const {},
              playheadListenable: playhead,
              playingListenable: playing,
              totalDurationMs: 2000,
              collapsed: false,
              onToggleCollapsed: () {},
              onTogglePlay: () => playing.value = !playing.value,
              onSeek: (ms) => playhead.value = ms,
              onSelectClip: (_) {},
              onTrimChanged: (_, _, _) {},
              onTrimEnd: () {},
              onAddMedia: () {},
              onAddCameraRoll: () {},
              onAddBlank: () {},
              onAddBlankBetween: (_) {},
              onTransitionChanged: (_, _, _) {},
              onAddElements: () {},
              onAddAudio: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('video-timeline-add-clip')));
    await tester.pumpAndSettle();
    expect(playing.value, isFalse);
    expect(
      find.byKey(const ValueKey('video-add-clip-popover')),
      findsOneWidget,
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('video-add-clip-popover')),
      findsNothing,
    );
  });

  testWidgets('Timeline plus Blank adds a 5s blank video clip', (tester) async {
    final tmpDir = Directory.systemTemp.createTempSync('blank_clip_test');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => tmpDir.path,
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            null,
          ),
    );

    final clip = EditorElement(
      id: 'vid1',
      type: ElementType.video,
      x: 100,
      y: 100,
      width: 880,
      height: 880,
      videoPath: '',
      videoDurationMs: 7000,
      videoTrimEndMs: 7000,
    );
    final draft = Draft(
      id: 'blank_clip_test',
      title: 'Blank Clip Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
      elements: [clip],
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('video-timeline-add-clip')));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('video-popover-blank')));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    expect(find.text('5.0s'), findsOneWidget);
    expect(find.text('0:00 / 0:12'), findsOneWidget);
    expect(
      File('${tmpDir.path}/uploads/sajilo_blank_5s.mp4').existsSync(),
      isTrue,
    );
  });

  testWidgets('Image clips are sequential timeline clips, not canvas overlays', (
    tester,
  ) async {
    final first = EditorElement(
      id: 'img1',
      type: ElementType.image,
      x: 0,
      y: 0,
      width: 1080,
      height: 1080,
      imagePath: '',
      imageDurationMs: 5000,
      timelineStartMs: 0,
    );
    final second = EditorElement(
      id: 'img2',
      type: ElementType.image,
      x: 0,
      y: 0,
      width: 1080,
      height: 1080,
      imagePath: '',
      imageDurationMs: 5000,
      timelineStartMs: 5000,
    );
    final draft = Draft(
      id: 'image_timeline_test',
      title: 'Image Timeline',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
      elements: [first, second],
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('video-timeline-panel')), findsOneWidget);
    expect(find.text('0:00 / 0:10'), findsOneWidget);

    Visibility visibilityOf(String id) => tester.widget<Visibility>(
      find
          .descendant(
            of: find.byKey(ValueKey('element-$id')),
            matching: find.byType(Visibility),
            skipOffstage: false,
          )
          .first,
    );

    expect(visibilityOf('img1').visible, isTrue);
    expect(visibilityOf('img2').visible, isFalse);

    await tester.ensureVisible(find.byKey(const ValueKey('video-clip-img2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('video-clip-img2')));
    await tester.pumpAndSettle();
    expect(visibilityOf('img1').visible, isFalse);
    expect(visibilityOf('img2').visible, isTrue);
  });

  testWidgets('Transitions can be added between sequential clips', (
    tester,
  ) async {
    final first = EditorElement(
      id: 'v1',
      type: ElementType.video,
      x: 0,
      y: 0,
      width: 1080,
      height: 1080,
      videoPath: '',
      videoDurationMs: 2000,
      videoTrimEndMs: 2000,
    );
    final second = EditorElement(
      id: 'v2',
      type: ElementType.video,
      x: 0,
      y: 0,
      width: 1080,
      height: 1080,
      videoPath: '',
      videoDurationMs: 2000,
      videoTrimEndMs: 2000,
      timelineStartMs: 2000,
    );
    final draft = Draft(
      id: 'transition_test',
      title: 'Transition Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
      elements: [first, second],
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('video-transition-v2')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('video-transition-v2')));
    await tester.pumpAndSettle();
    expect(find.text('Add'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('video-add-between-blank')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('video-add-between-transition')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('video-add-between-transition')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('video-transition-list')), findsOneWidget);
    for (final id in ['none', 'dissolve', 'slide']) {
      expect(
        find.byKey(ValueKey('video-transition-option-$id')),
        findsOneWidget,
      );
    }
    final transitionScrollable = find.descendant(
      of: find.byKey(const ValueKey('video-transition-list')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('video-transition-option-chop')),
      300,
      scrollable: transitionScrollable,
    );
    expect(
      find.byKey(const ValueKey('video-transition-option-chop')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('video-transition-option-dissolve')),
      -300,
      scrollable: transitionScrollable,
    );
    await tester.tap(
      find.byKey(const ValueKey('video-transition-option-dissolve')),
    );
    await tester.pumpAndSettle();
    // First tap selects the transition and stays on the carousel.
    expect(find.byType(SajiloSlider), findsNothing);
    expect(
      find.byKey(const ValueKey('video-transition-settings-dissolve')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('video-transition-settings-dissolve')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SajiloSlider), findsOneWidget);
    final slider = tester.widget<SajiloSlider>(find.byType(SajiloSlider));
    expect(slider.min, 0.1);
    expect(slider.max, 5.0);
    expect(find.text('0.5'), findsOneWidget);

    final saved = (await DraftStore.load()).firstWhere(
      (d) => d.id == 'transition_test',
    );
    expect(saved.elements.last.transition, 'dissolve');
  });

  testWidgets('Deleting the last video restores a white canvas', (tester) async {
    final draft = Draft(
      id: 'black_video_bg',
      title: 'Black Video Bg',
      width: 1080,
      height: 1080,
      backgroundColor: const Color(0xFF000000),
      createdAt: DateTime(2026, 12, 30),
      elements: [
        EditorElement(
          id: 'vid1',
          type: ElementType.video,
          x: 0,
          y: 0,
          width: 1080,
          height: 1080,
          videoPath: '',
          videoDurationMs: 5000,
          videoTrimEndMs: 5000,
        ),
      ],
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('video-clip-vid1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    final saved = (await DraftStore.load()).singleWhere(
      (d) => d.id == 'black_video_bg',
    );
    expect(
      saved.backgroundColor.toARGB32(),
      const Color(0xFFFFFFFF).toARGB32(),
    );
  });

  test('VideoTimelineMath repacks, splits purely, and gates active clips', () {
    final a = EditorElement(
      id: 'a',
      type: ElementType.video,
      videoDurationMs: 6000,
      videoTrimEndMs: 4000,
      timelineStartMs: 500,
    );
    final b = EditorElement(
      id: 'b',
      type: ElementType.video,
      videoDurationMs: 5000,
      videoTrimEndMs: 5000,
      timelineStartMs: 9000,
    );
    final overlay = EditorElement(
      id: 'o',
      type: ElementType.video,
      videoDurationMs: 2000,
      videoTrimEndMs: 2000,
      videoIsOverlay: true,
      timelineStartMs: 1500,
    );
    final list = [a, b, overlay];
    VideoTimelineMath.repackSequential(list);
    expect(a.timelineStartMs, 0);
    expect(b.timelineStartMs, 4000);
    expect(overlay.timelineStartMs, 1500);
    expect(VideoTimelineMath.totalDurationMs(list), 9000);

    final sorted = VideoTimelineMath.sortedClips(list);
    expect(VideoTimelineMath.isClipActiveAt(a, 1000, sorted), isTrue);
    expect(VideoTimelineMath.isClipActiveAt(b, 1000, sorted), isFalse);
    expect(VideoTimelineMath.isClipActiveAt(b, 4000, sorted), isTrue);
    expect(VideoTimelineMath.isClipActiveAt(b, 9000, sorted), isTrue);
    expect(VideoTimelineMath.isClipActiveAt(overlay, 1000, sorted), isFalse);
    expect(VideoTimelineMath.isClipActiveAt(overlay, 2000, sorted), isTrue);

    final split = VideoTimelineMath.splitClip(
      a,
      playheadMs: 1200,
      newId: 'a2',
      nextZIndex: 3,
    );
    expect(split, isNotNull);
    expect(a.videoTrimEndMs, 4000); // pure: original clip not mutated
    expect(split!.firstTrimEndMs, 1200);
    expect(split.second.videoTrimStartMs, 1200);
    expect(split.second.videoTrimEndMs, 4000);

    final img = EditorElement(
      id: 'img',
      type: ElementType.image,
      imagePath: '/tmp/photo.png',
      imageDurationMs: 5000,
      timelineStartMs: 12000,
    );
    final imageClips = [b, img];
    VideoTimelineMath.repackSequential(imageClips);
    expect(b.timelineStartMs, 0);
    expect(img.timelineStartMs, 5000);
    expect(VideoTimelineMath.totalDurationMs(imageClips), 10000);
    expect(VideoTimelineMath.sortedClips(imageClips), [b, img]);
    final imgSplit = VideoTimelineMath.splitClip(
      img,
      playheadMs: 7000,
      newId: 'img2',
      nextZIndex: 4,
    );
    expect(imgSplit, isNotNull);
    expect(imgSplit!.firstTrimEndMs, 2000);
    expect(imgSplit.second.imageDurationMs, 3000);

    final out = EditorElement(
      id: 'out',
      type: ElementType.video,
      videoDurationMs: 2000,
      videoTrimEndMs: 2000,
      timelineStartMs: 0,
    );
    final into = EditorElement(
      id: 'into',
      type: ElementType.video,
      videoDurationMs: 2000,
      videoTrimEndMs: 2000,
      timelineStartMs: 2000,
      transition: 'dissolve',
      transitionDurationMs: 500,
    );
    final transitionClips = [out, into];
    expect(VideoTimelineMath.isClipActiveAt(out, 2300, transitionClips), isTrue);
    expect(
      VideoTimelineMath.isClipActiveAt(out, 2501, transitionClips),
      isFalse,
    );
    expect(
      VideoTimelineMath.isClipActiveAt(into, 2300, transitionClips),
      isTrue,
    );
  });

  testWidgets('Video is removed from Tools and lives in home Camera roll picker', (
    tester,
  ) async {
    final draft = Draft(
      id: 'tools_no_video',
      title: 'Tools No Video',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tools'));
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('canvas-tool-video')), findsNothing);

    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: const MaterialApp(
          home: Scaffold(body: CameraRollSheet(allowVideo: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Video'), findsNothing);
  });

  testWidgets('ExportSheet shows MP4 Video + 480p/720p/1080p for video drafts', (
    tester,
  ) async {
    final videoDraft = Draft(
      id: 'vid_export',
      title: 'Video Export',
      width: 1080,
      height: 1920,
      createdAt: DateTime(2026, 12, 30),
      elements: [
        EditorElement(
          id: 'v1',
          type: ElementType.video,
          width: 1080,
          height: 1920,
          videoDurationMs: 7000,
          videoTrimEndMs: 7000,
        ),
      ],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ExportSheet(
              draft: videoDraft,
              onDownload: (_) async {},
              onShare: (_) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MP4 Video'), findsOneWidget);
    expect(find.text('Suggested'), findsOneWidget);
    expect(find.text('Quality • 1,080 × 1,920 px'), findsOneWidget);
    expect(find.text('480p'), findsOneWidget);
    expect(find.text('720p'), findsOneWidget);
    expect(find.text('1080p'), findsOneWidget);

    await tester.tap(find.text('720p'));
    await tester.pumpAndSettle();
    expect(find.text('Quality • 720 × 1,280 px'), findsOneWidget);

    const opt480 = ExportOptions(
      format: ExportFormat.mp4,
      videoQuality: VideoQuality.p480,
    );
    expect(opt480.outputWidth(1080, 1920), 480);
    expect(opt480.outputHeight(1920, 1080), 854);
  });

  testWidgets('Downloading sheet shows progress and Cancel', (tester) async {
    final progress = ValueNotifier<double>(0.4);
    var canceled = false;
    final draft = Draft(
      id: 'downloading_sheet_test',
      title: 'Untitled Design',
      width: 1080,
      height: 1920,
      createdAt: DateTime(2026, 12, 30),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DownloadingSheet(
            title: 'Untitled Design',
            draft: draft,
            progress: progress,
            onClose: () {},
            onCancel: () async => canceled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Downloading'), findsOneWidget);
    expect(find.text('Untitled Design'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(canceled, isTrue);
    progress.value = 0.8;
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
