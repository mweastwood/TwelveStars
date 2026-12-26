import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import '../test_helper.dart';

class FakeUrlLauncherPlatform extends UrlLauncherPlatform {
  bool canLaunchValue = true;
  bool launchValue = false;
  String? lastLaunchedUrl;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => canLaunchValue;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    lastLaunchedUrl = url;
    return launchValue;
  }
}

class FakeWebViewPlatform extends WebViewPlatform {
  FakePlatformWebViewController? lastCreatedController;
  FakePlatformNavigationDelegate? lastCreatedNavigationDelegate;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    final controller = FakePlatformWebViewController(params);
    lastCreatedController = controller;
    return controller;
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) {
    final delegate = FakePlatformNavigationDelegate(params);
    lastCreatedNavigationDelegate = delegate;
    return delegate;
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    return FakePlatformWebViewWidget(params);
  }
}

class FakePlatformWebViewController extends PlatformWebViewController {
  FakePlatformWebViewController(super.params) : super.implementation();

  bool canGoBackValue = false;
  bool canGoForwardValue = false;
  int goBackCalls = 0;
  int goForwardCalls = 0;
  int reloadCalls = 0;
  Uri? loadedUri;
  PlatformNavigationDelegate? navigationDelegate;

  @override
  Future<bool> canGoBack() async => canGoBackValue;

  @override
  Future<bool> canGoForward() async => canGoForwardValue;

  @override
  Future<void> goBack() async {
    goBackCalls++;
  }

  @override
  Future<void> goForward() async {
    goForwardCalls++;
  }

  @override
  Future<void> reload() async {
    reloadCalls++;
  }

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    loadedUri = params.uri;
  }

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {
    navigationDelegate = handler;
  }

  final List<String> executedScripts = [];
  Object scriptReturnValue = true;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> runJavaScript(String javaScript) async {
    executedScripts.add(javaScript);
  }

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    executedScripts.add(javaScript);
    return scriptReturnValue;
  }
}

class FakePlatformNavigationDelegate extends PlatformNavigationDelegate {
  FakePlatformNavigationDelegate(super.params) : super.implementation();

  ProgressCallback? onProgress;
  PageEventCallback? onPageStarted;
  PageEventCallback? onPageFinished;
  WebResourceErrorCallback? onWebResourceError;
  NavigationRequestCallback? onNavigationRequest;

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async {
    this.onProgress = onProgress;
  }

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {
    this.onPageStarted = onPageStarted;
  }

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {
    this.onPageFinished = onPageFinished;
  }

  @override
  Future<void> setOnWebResourceError(
    WebResourceErrorCallback onWebResourceError,
  ) async {
    this.onWebResourceError = onWebResourceError;
  }

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async {
    this.onNavigationRequest = onNavigationRequest;
  }
}

class FakePlatformWebViewWidget extends PlatformWebViewWidget {
  FakePlatformWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(key: Key('mock_web_view'));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> clipboardLog = [];
  late FakeWebViewPlatform fakePlatform;
  late FakeUrlLauncherPlatform fakeUrlLauncher;
  final originalPlatform = WebViewPlatform.instance;
  final originalUrlLauncher = UrlLauncherPlatform.instance;

  setUp(() {
    clipboardLog.clear();
    fakePlatform = FakeWebViewPlatform();
    WebViewPlatform.instance = fakePlatform;

    fakeUrlLauncher = FakeUrlLauncherPlatform();
    UrlLauncherPlatform.instance = fakeUrlLauncher;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (
          MethodCall methodCall,
        ) async {
          if (methodCall.method == 'Clipboard.setData') {
            final args = methodCall.arguments as Map<dynamic, dynamic>?;
            final text = args?['text'] as String?;
            if (text != null) clipboardLog.add(text);
            return null;
          }
          if (methodCall.method == 'Clipboard.getData') {
            return {'text': clipboardLog.isNotEmpty ? clipboardLog.last : ''};
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    if (originalPlatform != null) {
      WebViewPlatform.instance = originalPlatform;
    }
    UrlLauncherPlatform.instance = originalUrlLauncher;
  });

  const testTitle = 'Catechism of the Catholic Church';
  const testUrl =
      'https://www.usccb.org/beliefs-and-teachings/what-we-believe/catechism/catechism-of-the-catholic-church';

  group('WebsiteViewerScreen', () {
    testWidgets(
      'renders app bar title, domain subtitle, leading exit, and navigation action icons',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        try {
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(title: testTitle, url: testUrl),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(testTitle),
            findsNWidgets(2),
          ); // AppBar + Fallback card
          expect(
            find.text('usccb.org'),
            findsNWidgets(2),
          ); // AppBar + Fallback card
          expect(find.byTooltip('Back to library'), findsOneWidget);
          expect(find.byTooltip('Back'), findsOneWidget);
          expect(find.byTooltip('Forward'), findsOneWidget);
          expect(find.byTooltip('Refresh'), findsOneWidget);
          expect(find.byTooltip('More options'), findsOneWidget);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets('leading back button directly pops the screen', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WebsiteViewerScreen(
                          title: testTitle,
                          url: testUrl,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Viewer'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Viewer'));
        await tester.pumpAndSettle();
        expect(find.byType(WebsiteViewerScreen), findsOneWidget);

        await tester.tap(find.byTooltip('Back to library'));
        await tester.pumpAndSettle();
        expect(find.byType(WebsiteViewerScreen), findsNothing);
        expect(find.text('Open Viewer'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('renders desktop fallback card on non-webview platform', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        await tester.pumpWidget(
          buildTestableWidget(
            child: const WebsiteViewerScreen(title: testTitle, url: testUrl),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Embedded web browsing is not available on this platform. You can read this work directly in your web browser.',
          ),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(FilledButton, 'Open in External Browser'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(OutlinedButton, 'Copy Link'),
          findsOneWidget,
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets(
      'copies url to clipboard from fallback card button and shows snackbar',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        try {
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(title: testTitle, url: testUrl),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.widgetWithText(OutlinedButton, 'Copy Link'));
          await tester.pumpAndSettle();

          expect(clipboardLog, contains(testUrl));
          expect(find.text('URL copied to clipboard'), findsOneWidget);
          final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
          expect(clipboardData?.text, testUrl);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets(
      'shows snackbar when external browser launch fails from fallback card',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        try {
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(title: testTitle, url: testUrl),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.widgetWithText(FilledButton, 'Open in External Browser'),
          );
          await tester.pumpAndSettle();

          expect(find.text('Could not open external browser'), findsOneWidget);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets(
      'more options popup menu displays Open in External Browser and Copy URL',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        try {
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(title: testTitle, url: testUrl),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byTooltip('More options'));
          await tester.pumpAndSettle();

          expect(
            find.text('Open in External Browser'),
            findsNWidgets(2),
          ); // 1 on card, 1 in menu
          expect(find.text('Copy URL'), findsOneWidget);

          await tester.tap(find.text('Copy URL'));
          await tester.pumpAndSettle();

          expect(clipboardLog, contains(testUrl));
          expect(find.text('URL copied to clipboard'), findsOneWidget);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets(
      'gracefully falls back when platform does not have webview support',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        try {
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(title: testTitle, url: testUrl),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(
              'Embedded web browsing is not available on this platform. You can read this work directly in your web browser.',
            ),
            findsOneWidget,
          );
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets(
      'exercises injected controller parameter and navigation actions',
      (tester) async {
        final mockParams = PlatformWebViewControllerCreationParams();
        final mockPlatformController = FakePlatformWebViewController(
          mockParams,
        );
        mockPlatformController.canGoBackValue = true;
        mockPlatformController.canGoForwardValue = false;
        final controller = WebViewController.fromPlatform(
          mockPlatformController,
        );

        await tester.pumpWidget(
          buildTestableWidget(
            child: WebsiteViewerScreen(
              title: testTitle,
              url: testUrl,
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('mock_web_view')), findsOneWidget);

        final backFinder = find.widgetWithIcon(
          IconButton,
          Icons.arrow_back_ios_new_rounded,
        );
        final backButton = tester.widget<IconButton>(backFinder);
        expect(backButton.onPressed, isNotNull);

        final forwardFinder = find.widgetWithIcon(
          IconButton,
          Icons.arrow_forward_ios_rounded,
        );
        final forwardButton = tester.widget<IconButton>(forwardFinder);
        expect(forwardButton.onPressed, isNull);

        await tester.tap(backFinder);
        await tester.pumpAndSettle();
        expect(mockPlatformController.goBackCalls, 1);
      },
    );

    testWidgets(
      'handles progress, subresource errors, main frame errors, and retry on supported platform',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(title: testTitle, url: testUrl),
            ),
          );
          await tester.pump();

          final delegate = fakePlatform.lastCreatedNavigationDelegate;
          final controller = fakePlatform.lastCreatedController;
          expect(delegate, isNotNull);
          expect(controller, isNotNull);

          // Test progress indicator
          delegate!.onProgress!(45);
          await tester.pump();
          final progressFinder = find.byType(LinearProgressIndicator);
          expect(progressFinder, findsOneWidget);
          final indicator = tester.widget<LinearProgressIndicator>(
            progressFinder,
          );
          expect(indicator.value, closeTo(0.45, 0.001));

          // Subresource error should NOT trigger error view
          const subresourceError = WebResourceError(
            errorCode: 404,
            description: 'Favicon missing',
            isForMainFrame: false,
          );
          delegate.onWebResourceError!(subresourceError);
          await tester.pump();
          expect(find.text('Unable to Load Page'), findsNothing);

          // Cancelled request (-999) should NOT trigger error view
          const cancelledError = WebResourceError(
            errorCode: -999,
            description: 'Request cancelled',
            isForMainFrame: true,
          );
          delegate.onWebResourceError!(cancelledError);
          await tester.pump();
          expect(find.text('Unable to Load Page'), findsNothing);

          // Main frame error DOES trigger error view
          const mainFrameError = WebResourceError(
            errorCode: 500,
            description: 'Internal server error occurred',
            isForMainFrame: true,
          );
          delegate.onWebResourceError!(mainFrameError);
          await tester.pump();
          expect(find.text('Unable to Load Page'), findsOneWidget);
          expect(find.text('Internal server error occurred'), findsOneWidget);

          // Tapping Retry invokes reload() and clears error view
          await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
          await tester.pump();
          expect(controller!.reloadCalls, 1);
          expect(find.text('Unable to Load Page'), findsNothing);
          expect(find.byKey(const Key('mock_web_view')), findsOneWidget);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets(
      'displays paragraph target in AppBar subtitle and injects scroll JS once on page finished',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          const cccUrl = 'https://www.vatican.va/archive/ENG0015/__P1K.HTM';
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(
                title: 'Catechism of the Catholic Church (§ 552)',
                url: cccUrl,
                scrollToParagraph: '552',
              ),
            ),
          );
          await tester.pump();

          expect(find.text('vatican.va · § 552'), findsOneWidget);

          final delegate = fakePlatform.lastCreatedNavigationDelegate!;
          final controller = fakePlatform.lastCreatedController!;
          expect(controller.executedScripts, isEmpty);

          // First onPageFinished injects the scroll script once
          delegate.onPageFinished!(cccUrl);
          await tester.pump();
          expect(controller.executedScripts, hasLength(1));
          expect(
            controller.executedScripts.first,
            equals(WebsiteViewerScreen.buildScrollToParagraphJs('552')),
          );

          // Subsequent navigation finishes do NOT re-inject the initial scroll target
          delegate.onPageFinished!(
            'https://www.vatican.va/archive/ENG0015/__P1L.HTM',
          );
          await tester.pump();
          expect(controller.executedScripts, hasLength(1));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    test(
      'buildScrollToParagraphJs uses DOM lookups without CSS selector interpolation and ignores wrapper divs',
      () {
        expect(WebsiteViewerScreen.normalizeParagraphTarget('§ 552'), '552');
        expect(WebsiteViewerScreen.normalizeParagraphTarget('  §§  14 '), '14');

        final js = WebsiteViewerScreen.buildScrollToParagraphJs(
          '552"; alert("xss"); //\\',
        );
        // Target is embedded via jsonEncode, never interpolated into a CSS selector
        expect(js, contains(r'var target = "552\"; alert(\"xss\"); //\\";'));
        expect(js, contains('document.getElementById(target)'));
        expect(js, contains('document.getElementsByName(target)'));
        expect(js, isNot(contains('a[name="')));
        // Leaf-div guard prevents outer <div class="documento"> containers from matching
        expect(js, contains("divs[j].querySelector('p, div, li')"));
        expect(js, contains('scrollIntoView'));
      },
    );

    testWidgets(
      'normalizes leading § in AppBar subtitle, skips scroll on error page, and resets scroll state on Retry and Refresh',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          const cccUrl = 'https://www.vatican.va/archive/ENG0015/__P1K.HTM';
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(
                title: 'Catechism (§ 552)',
                url: cccUrl,
                scrollToParagraph: '§ 552',
              ),
            ),
          );
          await tester.pump();

          // Leading § must not double up to "§ § 552"
          expect(find.text('vatican.va · § 552'), findsOneWidget);

          final delegate = fakePlatform.lastCreatedNavigationDelegate!;
          final controller = fakePlatform.lastCreatedController!;

          // Main frame error followed by error-page onPageFinished must NOT burn scroll state
          delegate.onWebResourceError!(
            const WebResourceError(
              errorCode: -2,
              description: 'Offline',
              isForMainFrame: true,
            ),
          );
          await tester.pump();
          delegate.onPageFinished!(cccUrl);
          await tester.pump();
          expect(controller.executedScripts, isEmpty);

          // Tapping Retry clears error & resets scroll state so recovery load scrolls
          await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
          await tester.pump();
          delegate.onPageFinished!(cccUrl);
          await tester.pump();
          expect(controller.executedScripts, hasLength(1));

          // Tapping Refresh resets scroll state so reloaded page scrolls again
          await tester.tap(find.byTooltip('Refresh'));
          await tester.pump();
          delegate.onPageFinished!(cccUrl);
          await tester.pump();
          expect(controller.executedScripts, hasLength(2));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets(
      'didUpdateWidget reloads WebView and resets scroll state when URL changes on same mounted widget',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          const url1 = 'https://www.vatican.va/archive/ENG0015/__P1K.HTM';
          const url2 = 'https://www.vatican.va/archive/ENG0015/__P2I.HTM';

          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(
                title: 'CCC § 552',
                url: url1,
                scrollToParagraph: '552',
              ),
            ),
          );
          await tester.pump();

          final delegate = fakePlatform.lastCreatedNavigationDelegate!;
          final controller = fakePlatform.lastCreatedController!;
          delegate.onPageFinished!(url1);
          await tester.pump();
          expect(controller.executedScripts, hasLength(1));

          // Rebuild same mounted WebsiteViewerScreen with new URL & paragraph
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(
                title: 'CCC § 1001',
                url: url2,
                scrollToParagraph: '1001',
              ),
            ),
          );
          await tester.pump();
          expect(controller.loadedUri, equals(Uri.parse(url2)));

          delegate.onPageFinished!(url2);
          await tester.pump();
          expect(controller.executedScripts, hasLength(2));
          expect(controller.executedScripts.last, contains('"1001"'));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    test(
      'buildScrollToFragmentJs percent-decodes safely and isSamePageTarget ignores fragments',
      () {
        expect(WebsiteViewerScreen.buildScrollToFragmentJs(''), isNull);
        expect(WebsiteViewerScreen.buildScrollToFragmentJs('   '), isNull);

        final js = WebsiteViewerScreen.buildScrollToFragmentJs(
          'divine-mercy%20day%22-1',
        );
        expect(js, isNotNull);
        expect(js, contains(r'var id = "divine-mercy day\"-1";'));
        expect(js, contains('document.getElementById(id)'));

        expect(
          WebsiteViewerScreen.isSamePageTarget(
            'https://www.praymorenovenas.com/divine-mercy-novena/',
            'https://www.praymorenovenas.com/divine-mercy-novena#divine-mercy-novena-day-1',
          ),
          isTrue,
        );
        expect(
          WebsiteViewerScreen.isSamePageTarget(
            'https://www.praymorenovenas.com/about',
            'https://www.praymorenovenas.com/divine-mercy-novena#divine-mercy-novena-day-1',
          ),
          isFalse,
        );
      },
    );

    testWidgets(
      'scrolls to URL #fragment on matching page, skips unrelated pages, and renders bottomBar & backTooltip',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          const pmnUrl =
              'https://www.praymorenovenas.com/divine-mercy-novena#divine-mercy-novena-day-3';
          await tester.pumpWidget(
            buildTestableWidget(
              child: const WebsiteViewerScreen(
                title: 'Divine Mercy · Day 3',
                url: pmnUrl,
                backTooltip: 'Back to novena',
                bottomBar: SizedBox(
                  key: Key('custom_bottom_bar'),
                  height: 48,
                  child: Text('Mark Day 3 Done'),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(find.byKey(const Key('custom_bottom_bar')), findsOneWidget);
          expect(find.byTooltip('Back to novena'), findsOneWidget);

          final delegate = fakePlatform.lastCreatedNavigationDelegate!;
          final controller = fakePlatform.lastCreatedController!;

          // Navigating to an unrelated page must NOT run the initial fragment scroll.
          delegate.onPageFinished!('https://www.praymorenovenas.com/other');
          await tester.pump();
          expect(controller.executedScripts, isEmpty);

          // Loading the matching page runs the fragment scroll script once.
          delegate.onPageFinished!(pmnUrl);
          await tester.pump();
          expect(controller.executedScripts, hasLength(1));
          expect(
            controller.executedScripts.first,
            contains('"divine-mercy-novena-day-3"'),
          );
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  });
}
