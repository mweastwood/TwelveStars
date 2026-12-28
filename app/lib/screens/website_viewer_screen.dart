import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebsiteViewerScreen extends StatefulWidget {
  final String title;
  final String url;
  final String? scrollToParagraph;
  final WebViewController? controller;
  final Widget? bottomBar;
  final String? backTooltip;

  const WebsiteViewerScreen({
    super.key,
    required this.title,
    required this.url,
    this.scrollToParagraph,
    this.controller,
    this.bottomBar,
    this.backTooltip,
  });

  /// Normalizes a paragraph identifier by stripping whitespace and any leading
  /// section symbol (`§`) so deep links like `paragraph=§ 552` and `552` render
  /// and scroll identically.
  @visibleForTesting
  static String normalizeParagraphTarget(String? paragraph) {
    if (paragraph == null) return '';
    return paragraph.trim().replaceFirst(RegExp(r'^§+\s*'), '').trim();
  }

  /// Builds a safe, self-contained JS snippet that locates paragraph [paragraph]
  /// on official Vatican.va / magisterial HTML pages, scrolls it into view, and
  /// applies a subtle warm highlight.
  ///
  /// Uses `getElementById` / `getElementsByName` (never interpolating [paragraph]
  /// into a CSS selector) and prefers `<p>`/`<li>` or leaf `<div>` elements so
  /// outer container wrappers like `<div class="documento">` are never matched.
  @visibleForTesting
  static String buildScrollToParagraphJs(String paragraph) {
    final normalized = normalizeParagraphTarget(paragraph);
    final encoded = jsonEncode(normalized);
    return '''
(function() {
  try {
    var target = $encoded;
    if (!target) return false;
    var node = document.getElementById(target);
    if (!node) {
      var byName = document.getElementsByName(target);
      if (byName && byName.length > 0) {
        node = byName[0];
      }
    }
    if (!node) {
      var escaped = target.replace(/[.*+?^\${}()|[\\]\\\\]/g, '\\\\\$&');
      var exactRe = new RegExp('^\\\\s*(?:§\\\\s*)?' + escaped + '(?:\\\\.|\\\\s|\\\\b)');
      var blocks = document.querySelectorAll('p, li');
      for (var i = 0; i < blocks.length; i++) {
        var txt = (blocks[i].textContent || '').replace(/\\u00a0/g, ' ').trim();
        if (exactRe.test(txt) && txt.length > target.length + 2) {
          node = blocks[i];
          break;
        }
      }
      if (!node) {
        var divs = document.querySelectorAll('div');
        for (var j = 0; j < divs.length; j++) {
          if (divs[j].querySelector('p, div, li')) continue;
          var dtxt = (divs[j].textContent || '').replace(/\\u00a0/g, ' ').trim();
          if (exactRe.test(dtxt) && dtxt.length > target.length + 2) {
            node = divs[j];
            break;
          }
        }
      }
    }
    if (node) {
      node.scrollIntoView({ behavior: 'smooth', block: 'center' });
      node.style.backgroundColor = 'rgba(218, 179, 92, 0.24)';
      node.style.borderLeft = '3px solid #B8860B';
      node.style.paddingLeft = '8px';
      node.style.borderRadius = '4px';
      return true;
    }
  } catch (e) {}
  return false;
})();
''';
  }

  /// Returns true when [currentUrl] still points to the same host and path as
  /// [initialUrl] (ignoring `#fragment` and trailing slashes), preventing
  /// fragment auto-scroll from firing after the user navigates to another page.
  @visibleForTesting
  static bool isSamePageTarget(String currentUrl, String initialUrl) {
    final cur = Uri.tryParse(currentUrl);
    final init = Uri.tryParse(initialUrl);
    if (cur == null || init == null) return false;
    String normPath(String p) =>
        p.length > 1 && p.endsWith('/') ? p.substring(0, p.length - 1) : p;
    return cur.host.toLowerCase() == init.host.toLowerCase() &&
        normPath(cur.path) == normPath(init.path);
  }

  /// Builds safe DOM-lookup JavaScript to scroll to a URL `#fragment` anchor,
  /// decoding percent-encoded characters safely without selector interpolation.
  @visibleForTesting
  static String? buildScrollToFragmentJs(String rawFragment) {
    final trimmed = rawFragment.trim();
    if (trimmed.isEmpty) return null;
    String decoded;
    try {
      decoded = Uri.decodeComponent(trimmed);
    } catch (_) {
      decoded = trimmed;
    }
    final encoded = jsonEncode(decoded);
    return '''
(function() {
  try {
    var id = $encoded;
    var el = document.getElementById(id) || document.getElementsByName(id)[0];
    if (el) {
      el.scrollIntoView({ behavior: 'smooth', block: 'start' });
      return true;
    }
  } catch (e) {}
  return false;
})();
''';
  }

  @override
  State<WebsiteViewerScreen> createState() => _WebsiteViewerScreenState();
}

class _WebsiteViewerScreenState extends State<WebsiteViewerScreen> {
  WebViewController? _controller;
  bool _isSupported = false;
  int _loadingProgress = 0;
  bool _hasError = false;
  String? _errorMessage;
  String _currentUrl = '';
  bool _canGoBack = false;
  bool _canGoForward = false;
  bool _didScrollToParagraph = false;

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.url;
    _initController();
  }

  @override
  void didUpdateWidget(covariant WebsiteViewerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final urlChanged = widget.url != oldWidget.url;
    final paraChanged = widget.scrollToParagraph != oldWidget.scrollToParagraph;
    if (!urlChanged && !paraChanged) return;

    _didScrollToParagraph = false;
    if (urlChanged) {
      setState(() {
        _currentUrl = widget.url;
        _hasError = false;
        _errorMessage = null;
        _loadingProgress = 0;
      });
      final parsed = Uri.tryParse(widget.url);
      if (_controller != null && parsed != null) {
        _controller!.loadRequest(parsed);
      }
    } else if (paraChanged && !_hasError && _loadingProgress == 100) {
      _maybeScrollToParagraph();
    }
  }

  bool _isScrollingToParagraph = false;

  Future<void> _maybeScrollToParagraph() async {
    if (_hasError ||
        _didScrollToParagraph ||
        _isScrollingToParagraph ||
        _controller == null) {
      return;
    }
    if (!WebsiteViewerScreen.isSamePageTarget(_currentUrl, widget.url)) {
      return;
    }
    final para = WebsiteViewerScreen.normalizeParagraphTarget(
      widget.scrollToParagraph,
    );
    String? js;
    if (para.isNotEmpty) {
      js = WebsiteViewerScreen.buildScrollToParagraphJs(para);
    } else {
      final rawFragment = Uri.tryParse(widget.url)?.fragment.trim() ?? '';
      js = WebsiteViewerScreen.buildScrollToFragmentJs(rawFragment);
    }
    if (js == null) return;

    _isScrollingToParagraph = true;
    try {
      final result = await _controller!.runJavaScriptReturningResult(js);
      if (result == true || result == 'true' || result == 1) {
        _didScrollToParagraph = true;
      }
    } catch (_) {
      // Fallback for controllers/platforms that do not implement returning result.
      try {
        await _controller!.runJavaScript(js);
        _didScrollToParagraph = true;
      } catch (_) {}
    } finally {
      _isScrollingToParagraph = false;
    }
  }

  void _initController() {
    if (widget.controller != null) {
      _controller = widget.controller;
      _isSupported = true;
      _updateNavState();
      return;
    }

    if (_checkPlatformSupported()) {
      try {
        final controller = WebViewController();
        controller.setJavaScriptMode(JavaScriptMode.unrestricted);
        controller.setNavigationDelegate(
          NavigationDelegate(
            onProgress: (int progress) {
              if (mounted) {
                setState(() {
                  _loadingProgress = progress;
                });
              }
            },
            onPageStarted: (String url) {
              if (mounted) {
                setState(() {
                  _currentUrl = url;
                  _hasError = false;
                  _errorMessage = null;
                });
                _updateNavState();
              }
            },
            onPageFinished: (String url) {
              if (mounted) {
                setState(() {
                  _currentUrl = url;
                  _loadingProgress = 100;
                });
                _updateNavState();
                _maybeScrollToParagraph();
              }
            },
            onWebResourceError: (WebResourceError error) {
              if (error.errorCode == -999) return;
              if (!(error.isForMainFrame ?? true)) return;
              if (mounted) {
                setState(() {
                  _hasError = true;
                  _errorMessage = error.description;
                });
              }
            },
            onNavigationRequest: (NavigationRequest request) {
              return NavigationDecision.navigate;
            },
          ),
        );
        controller.loadRequest(Uri.parse(widget.url));
        _controller = controller;
        _isSupported = true;
      } catch (_) {
        _isSupported = false;
        _controller = null;
      }
    } else {
      _isSupported = false;
      _controller = null;
    }
  }

  bool _checkPlatformSupported() {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<void> _updateNavState() async {
    if (_controller == null) return;
    try {
      final canGoBack = await _controller!.canGoBack();
      final canGoForward = await _controller!.canGoForward();
      if (mounted) {
        setState(() {
          _canGoBack = canGoBack;
          _canGoForward = canGoForward;
        });
      }
    } catch (_) {}
  }

  String get _domain {
    try {
      final uri = Uri.parse(_currentUrl.isNotEmpty ? _currentUrl : widget.url);
      final host = uri.host;
      if (host.startsWith('www.')) {
        return host.substring(4);
      }
      return host.isNotEmpty ? host : widget.url;
    } catch (_) {
      return widget.url;
    }
  }

  Future<void> _openInExternalBrowser() async {
    bool launched = false;
    try {
      final activeUrl = _currentUrl.isNotEmpty ? _currentUrl : widget.url;
      final uri = Uri.tryParse(activeUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      launched = false;
    }

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open external browser'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _copyUrl() async {
    final activeUrl = _currentUrl.isNotEmpty ? _currentUrl : widget.url;
    await Clipboard.setData(ClipboardData(text: activeUrl));
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('URL copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final hasParentRoute = Navigator.of(context).canPop();
    final hasRouter = GoRouter.maybeOf(context) != null;

    return PopScope(
      canPop: !_canGoBack && (hasParentRoute || !hasRouter),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_controller != null && await _controller!.canGoBack()) {
          await _controller!.goBack();
          _updateNavState();
        } else if (context.mounted) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else if (GoRouter.maybeOf(context) != null) {
            context.go(AppRoutes.library);
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: widget.backTooltip ?? 'Back to library',
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else if (GoRouter.maybeOf(context) != null) {
                context.go(AppRoutes.library);
              } else {
                Navigator.of(context).pop();
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                WebsiteViewerScreen.normalizeParagraphTarget(
                      widget.scrollToParagraph,
                    ).isNotEmpty
                    ? '$_domain · § ${WebsiteViewerScreen.normalizeParagraphTarget(widget.scrollToParagraph)}'
                    : _domain,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              tooltip: 'Back',
              onPressed: _canGoBack
                  ? () async {
                      await _controller?.goBack();
                      _updateNavState();
                    }
                  : null,
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
              tooltip: 'Forward',
              onPressed: _canGoForward
                  ? () async {
                      await _controller?.goForward();
                      _updateNavState();
                    }
                  : null,
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh',
              onPressed: _controller != null
                  ? () {
                      setState(() {
                        _hasError = false;
                        _errorMessage = null;
                        _didScrollToParagraph = false;
                      });
                      _controller?.reload();
                    }
                  : null,
            ),
            PopupMenuButton<String>(
              tooltip: 'More options',
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) {
                if (value == 'open_external') {
                  _openInExternalBrowser();
                } else if (value == 'copy_url') {
                  _copyUrl();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'open_external',
                  child: Row(
                    children: [
                      Icon(Icons.open_in_browser_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('Open in External Browser'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'copy_url',
                  child: Row(
                    children: [
                      Icon(Icons.copy_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('Copy URL'),
                    ],
                  ),
                ),
              ],
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3.0),
            child: (_isSupported && _loadingProgress < 100)
                ? LinearProgressIndicator(
                    value: _loadingProgress / 100.0,
                    minHeight: 3.0,
                  )
                : const SizedBox(height: 3.0),
          ),
        ),
        body: _buildBody(context),
        bottomNavigationBar: widget.bottomBar,
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (!_isSupported || _controller == null) {
      return _buildDesktopFallback(context);
    }
    if (_hasError) {
      return _buildErrorView(context);
    }
    return WebViewWidget(controller: _controller!);
  }

  Widget _buildDesktopFallback(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.language_rounded,
                    size: 40,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _domain,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Embedded web browsing is not available on this platform. You can read this work directly in your web browser.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  icon: const Icon(Icons.open_in_browser_rounded),
                  label: const Text('Open in External Browser'),
                  onPressed: _openInExternalBrowser,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy Link'),
                  onPressed: _copyUrl,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: 40,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Unable to Load Page',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessage ??
                      'Please check your internet connection and try again.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                      onPressed: () {
                        setState(() {
                          _hasError = false;
                          _errorMessage = null;
                          _didScrollToParagraph = false;
                        });
                        _controller?.reload();
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_browser_rounded),
                      label: const Text('Open in External Browser'),
                      onPressed: _openInExternalBrowser,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
