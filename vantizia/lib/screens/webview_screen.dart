import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../utils/app_theme.dart';

/// تاب WebView واحد. الهيدر والمنيو بيتحطوا من MainScreen (Native)،
/// فالصفحة دي بتعرض المحتوى بس.
class WebTab extends StatefulWidget {
  final String url;
  const WebTab({super.key, required this.url});
  @override
  State<WebTab> createState() => WebTabState();
}

class WebTabState extends State<WebTab> {
  late final WebViewController controller;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppTheme.darkBg)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() { _loading = true; _failed = false; });
        },
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        },
        onWebResourceError: (e) {
          if ((e.isForMainFrame ?? true) && mounted) setState(() { _failed = true; _loading = false; });
        },
      ));
    _load();
  }

  void _load() {
    if (widget.url.isEmpty) return;
    controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  void didUpdateWidget(covariant WebTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _load();
  }

  /// زرار التحديث في الهيدر
  Future<void> reload() async {
    setState(() => _failed = false);
    await controller.reload();
  }

  /// زرار الرجوع: يرجع صفحة في الويب لو ينفع
  Future<bool> goBackIfPossible() async {
    if (await controller.canGoBack()) {
      await controller.goBack();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    return Stack(
      children: [
        Positioned.fill(child: WebViewWidget(controller: controller)),
        if (_loading)
          const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(color: AppTheme.accent, backgroundColor: Colors.transparent, minHeight: 3)),
        if (_failed || widget.url.isEmpty)
          Positioned.fill(
            child: Container(
              color: AppTheme.darkBg,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 52, color: AppTheme.hint),
                  const SizedBox(height: 16),
                  Text(langProv.t('load_error'), textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () { setState(() => _failed = false); _load(); },
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(langProv.t('retry')),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
