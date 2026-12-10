import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../services/debug_log.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import 'debug_log_screen.dart';

/// تاب WebView واحد. الهيدر والمنيو بيتحطوا من MainScreen (Native)،
/// فالصفحة دي بتعرض المحتوى بس.
///
/// كل حاجة بتحصل هنا بتتسجل في DebugLog (شاشة "ديبج مود"):
/// الرابط اللي بيتفتح، أخطاء التحميل، كود رد السيرفر، ونص الصفحة اللي رجعت.
/// ده اللي بيوضّح مثلاً ليه صفحة الويب بترجع 403 جوه التطبيق.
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
  bool _probeRunning = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppTheme.darkBg)
      // قناة صغيرة عشان الصفحة تقدر تبلّغ عن كود الرد (HTTP status).
      ..addJavaScriptChannel(
        'VantziaDebug',
        onMessageReceived: (m) => DebugLog.instance.web('status ${m.message}'),
      )
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (url) {
          DebugLog.instance.web('open $url');
          if (mounted) setState(() { _loading = true; _failed = false; });
        },
        onPageFinished: (url) {
          DebugLog.instance.web('loaded $url');
          if (mounted) setState(() => _loading = false);
          _probePage(url);
        },
        onWebResourceError: (e) {
          DebugLog.instance.web(
            'ERROR code=${e.errorCode} ${e.description}'
            '${(e.isForMainFrame ?? true) ? ' (main frame)' : ' (sub resource)'}',
          );
          if ((e.isForMainFrame ?? true) && mounted) setState(() { _failed = true; _loading = false; });
        },
      ));
    _load();
  }

  void _load() {
    if (widget.url.isEmpty) {
      DebugLog.instance.web('open skipped: URL فاضي');
      return;
    }
    controller.loadRequest(Uri.parse(widget.url));
  }

  /// بعد ما الصفحة تحمّل: نسجّل عنوانها ونصها (أول 700 حرف)،
  /// وبنسأل الصفحة نفسها عن كود الرد اللي السيرفر رجّعه.
  Future<void> _probePage(String url) async {
    if (_probeRunning) return;
    _probeRunning = true;
    try {
      final raw = await controller.runJavaScriptReturningResult(
        "(function(){try{return JSON.stringify({"
        "href:location.href,"
        "title:document.title||'',"
        "text:(document.body?document.body.innerText:'').replace(/\\s+/g,' ').slice(0,700)"
        "});}catch(e){return JSON.stringify({href:location.href,error:String(e)});}})()",
      );
      DebugLog.instance.web('page ${_decodeJs(raw)}');

      await controller.runJavaScriptReturningResult(
        "(function(){try{fetch(location.href,{cache:'no-store'})"
        ".then(function(r){window.VantziaDebug&&window.VantziaDebug.postMessage('HTTP '+r.status+'  '+location.href);})"
        ".catch(function(e){window.VantziaDebug&&window.VantziaDebug.postMessage('HTTP fetch failed: '+e);});}catch(e){}})()",
      );
    } catch (e) {
      DebugLog.instance.web('probe failed: $e');
    } finally {
      _probeRunning = false;
    }
  }

  /// الرد بيرجع String على iOS، وممكن يرجع JSON-encoded على أندرويد.
  String _decodeJs(Object? raw) {
    var s = raw?.toString() ?? '';
    if (s.length >= 2 && s.startsWith('"') && s.endsWith('"')) {
      try {
        s = jsonDecode(s).toString();
      } catch (_) {}
    }
    return s;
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
                  // لما الصفحة تفشل، الطريق الأسرع لمعرفة السبب: الديبج مود.
                  if (AppConfig.showDebugTools) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () => DebugLogScreen.open(context),
                      icon: const Icon(Icons.terminal_rounded, size: 18, color: AppTheme.primaryColor),
                      label: Text(
                        langProv.t('debug_mode'),
                        style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
