import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../services/debug_log.dart';
import '../utils/app_theme.dart';
import '../widgets/fcm_token_dialog.dart';

/// ديبج مود: كل اللي داخل وطالع من التطبيق في مكان واحد.
///
/// • طلبات الـ API (method + URL + body) وردودها (status + الزمن + body).
/// • كل حاجة بتحصل في الـ WebView: الرابط اللي بيتفتح، كود الرد، ونص الصفحة
///   اللي رجعت (ده اللي بيبيّن رسالة السيرفر زي 403).
/// • فلتر بالنوع + بحث + عرض "نص واحد" في تيكست فيلد تقدر تحدد منه وتنسخ.
class DebugLogScreen extends StatefulWidget {
  /// يبدأ على وضع "النص الواحد" (المعاينة بتستخدمه).
  final bool startInTextMode;

  const DebugLogScreen({super.key, this.startInTextMode = false});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DebugLogScreen()),
    );
  }

  @override
  State<DebugLogScreen> createState() => _DebugLogScreenState();
}

enum _LogFilter { all, requests, responses, web, errors }

class _DebugLogScreenState extends State<DebugLogScreen> {
  static const Color _bg = Color(0xFF0F172A);
  static const Color _barBg = Color(0xFF141B2D);
  static const Color _cardBg = Color(0xFF161E31);
  static const Color _text = Color(0xFFE6E9F2);
  static const Color _muted = Color(0xFF8A93A8);

  static const TextStyle _mono = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: <String>['Roboto Mono', 'Courier New', 'Courier'],
    fontSize: 11.5,
    height: 1.4,
    color: _text,
  );

  final DebugLog _log = DebugLog.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _textCtrl = TextEditingController();

  _LogFilter _filter = _LogFilter.all;
  bool _textMode = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _textMode = widget.startInTextMode;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  bool _match(LogEntry e) {
    switch (_filter) {
      case _LogFilter.all:
        break;
      case _LogFilter.requests:
        if (e.kind != LogKind.request) return false;
        break;
      case _LogFilter.responses:
        if (e.kind != LogKind.response) return false;
        break;
      case _LogFilter.web:
        if (e.kind != LogKind.web) return false;
        break;
      case _LogFilter.errors:
        if (e.kind != LogKind.error) return false;
        break;
    }
    if (_query.trim().isEmpty) return true;
    return e.text.toLowerCase().contains(_query.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _barBg,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('ديبج مود', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
            Text('اللي داخل واللي طالع', style: TextStyle(fontSize: 10.5, color: _muted, fontWeight: FontWeight.w500)),
          ],
        ),
        actions: [
          IconButton(tooltip: 'FCM token', icon: const Icon(Icons.vpn_key_rounded), onPressed: () => showFcmTokenDialog(context)),
          IconButton(tooltip: 'نسخ الكل', icon: const Icon(Icons.copy_all_rounded), onPressed: () => _copyAll()),
          IconButton(tooltip: 'مسح', icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _clear(context)),
          IconButton(tooltip: 'مشاركة', icon: const Icon(Icons.share_rounded), onPressed: () => _share(context)),
          const SizedBox(width: 4),
        ],
      ),
      body: AnimatedBuilder(
        animation: _log,
        builder: (context, _) {
          final entries = _log.entries.where(_match).toList(growable: false).reversed.toList(growable: false);
          final text = _buildText(entries);
          if (_textMode) _syncText(text);

          return Column(
            children: [
              _statusBar(),
              _filterBar(),
              _searchField(),
              _viewToggle(entries.length),
              Expanded(
                child: entries.isEmpty
                    ? _emptyState()
                    : _textMode
                        ? _textView(text)
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
                            itemCount: entries.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 6),
                            itemBuilder: (context, i) => _entryTile(entries[i]),
                          ),
              ),
              _actionBar(),
            ],
          );
        },
      ),
    );
  }

  // ───────────────────────── النص الواحد ─────────────────────────

  String _buildText(List<LogEntry> entries) {
    final b = StringBuffer()
      ..writeln('===== Vantzia · ديبج مود =====')
      ..writeln('${_log.count} سطر · الوضع: ${_log.levelLabel} · الفلتر: ${_filter.name}')
      ..writeln('------------------------------');
    for (final e in entries.reversed) {
      b.writeln(e.fullLine);
    }
    return b.toString();
  }

  void _syncText(String text) {
    if (_textCtrl.text == text) return;
    // تعديل الكنترولر جوه build ممنوع، فبنأجّله لآخر الفريم.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_textCtrl.text != text) {
        _textCtrl.text = text;
        _textCtrl.selection = TextSelection.collapsed(offset: text.length);
      }
    });
  }

  Widget _textView(String text) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2A3550)),
      ),
      child: TextField(
        controller: _textCtrl,
        readOnly: true,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        textDirection: TextDirection.ltr,
        style: _mono,
        cursorColor: AppTheme.accent,
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(10),
          hintText: 'مفيش حاجة متسجلة',
          hintStyle: TextStyle(color: _muted, fontSize: 12),
        ),
      ),
    );
  }

  // ───────────────────────── الأجزاء ─────────────────────────

  Widget _statusBar() {
    final path = _log.filePath ?? 'ملف اللوج مش متاح';
    return Container(
      width: double.infinity,
      color: _barBg,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_log.count} سطر من $kMaxLogEntries · الوضع ${_log.levelLabel}',
            style: const TextStyle(color: Color(0xFF9AA3B8), fontSize: 11.5),
          ),
          Text(
            _log.verbose ? 'الجسم: كامل' : 'الجسم: أول $kBodyLimit حرف',
            style: const TextStyle(color: Color(0xFF7E889E), fontSize: 10.5),
          ),
          const SizedBox(height: 2),
          GestureDetector(
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: path));
              _toast('تم نسخ مسار الملف');
            },
            child: Text(
              'الملف: $path',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: Color(0xFF6E7891), fontSize: 10.5, fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    int countOf(_LogFilter f) {
      switch (f) {
        case _LogFilter.all:
          return _log.count;
        case _LogFilter.requests:
          return _log.entries.where((e) => e.kind == LogKind.request).length;
        case _LogFilter.responses:
          return _log.entries.where((e) => e.kind == LogKind.response).length;
        case _LogFilter.web:
          return _log.entries.where((e) => e.kind == LogKind.web).length;
        case _LogFilter.errors:
          return _log.entries.where((e) => e.kind == LogKind.error).length;
      }
    }

    const labels = <_LogFilter, String>{
      _LogFilter.all: 'الكل',
      _LogFilter.requests: 'طلبات',
      _LogFilter.responses: 'ردود',
      _LogFilter.web: 'ويب',
      _LogFilter.errors: 'أخطاء',
    };

    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        children: [
          for (final f in _LogFilter.values) ...[
            _chip(
              label: '${labels[f]} ${countOf(f)}',
              selected: _filter == f,
              color: _colorForFilter(f),
              onTap: () => setState(() => _filter = f),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  Widget _chip({required String label, required bool selected, required Color color, required VoidCallback onTap}) {
    return Material(
      color: selected ? color.withOpacity(0.22) : const Color(0xFF1B2438),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: selected ? color : const Color(0xFF2A3550)),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: selected ? Colors.white : _muted),
          ),
        ),
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _query = v),
        style: const TextStyle(color: _text, fontSize: 12.5),
        cursorColor: AppTheme.accent,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'دوّر في اللوج: رابط، كود، كلمة',
          hintStyle: const TextStyle(color: _muted, fontSize: 12),
          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: _muted),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'مسح البحث',
                  icon: const Icon(Icons.close_rounded, size: 16, color: _muted),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                ),
          filled: true,
          fillColor: const Color(0xFF1B2438),
          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2A3550))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2A3550))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppTheme.accent)),
        ),
      ),
    );
  }

  Widget _viewToggle(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: Row(
        children: [
          _segButton(icon: Icons.view_list_rounded, label: 'قايمة', selected: !_textMode, onTap: () => setState(() => _textMode = false)),
          const SizedBox(width: 6),
          _segButton(icon: Icons.subject_rounded, label: 'نص واحد', selected: _textMode, onTap: () => setState(() => _textMode = true)),
          const Spacer(),
          Text('$count سطر', style: const TextStyle(color: _muted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _segButton({required IconData icon, required String label, required bool selected, required VoidCallback onTap}) {
    return Material(
      color: selected ? AppTheme.primaryColor : const Color(0xFF1B2438),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: selected ? Colors.white : _muted),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: selected ? Colors.white : _muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.terminal_rounded, size: 44, color: Color(0xFF3B4A6B)),
            const SizedBox(height: 14),
            Text(
              _log.isEmpty ? 'مفيش حاجة متسجلة لحد الآن' : 'مفيش سطور مطابقة للفلتر',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'سجّل دخول أو افتح تاب ويب، وكل طلب خارج وكل رد داخل هيظهر هنا.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF5E6A85), fontSize: 12, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entryTile(LogEntry entry) {
    final color = _colorFor(entry.kind);
    return Container(
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: color.withOpacity(0.18), borderRadius: BorderRadius.circular(5)),
                      child: Text(_kindLabel(entry.kind), style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: color)),
                    ),
                    const SizedBox(width: 6),
                    Text(entry.stamp, style: _mono.copyWith(color: const Color(0xFF7D879E), fontSize: 10)),
                  ],
                ),
                const SizedBox(height: 3),
                SelectableText(entry.text, textDirection: TextDirection.ltr, style: _mono),
              ],
            ),
          ),
          IconButton(
            tooltip: 'نسخ السطر',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: const Icon(Icons.copy_rounded, size: 15, color: _muted),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: entry.fullLine));
              _toast('تم نسخ السطر');
            },
          ),
        ],
      ),
    );
  }

  Widget _actionBar() {
    return Container(
      color: _barBg,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(child: _barButton(Icons.copy_all_rounded, 'نسخ الكل', _copyAll)),
            const SizedBox(width: 8),
            Expanded(child: _barButton(Icons.delete_outline_rounded, 'مسح', () => _clear(context))),
            const SizedBox(width: 8),
            Expanded(child: _barButton(Icons.share_rounded, 'مشاركة', () => _share(context))),
          ],
        ),
      ),
    );
  }

  Widget _barButton(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: AppTheme.primaryColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _kindLabel(LogKind kind) {
    switch (kind) {
      case LogKind.request:
        return 'REQ';
      case LogKind.response:
        return 'RES';
      case LogKind.web:
        return 'WEB';
      case LogKind.error:
        return 'ERR';
      case LogKind.info:
        return 'INFO';
    }
  }

  Color _colorFor(LogKind kind) {
    switch (kind) {
      case LogKind.request:
        return const Color(0xFF3B82F6);
      case LogKind.response:
        return const Color(0xFF10B981);
      case LogKind.web:
        return const Color(0xFF22D3EE);
      case LogKind.error:
        return const Color(0xFFEF4444);
      case LogKind.info:
        return const Color(0xFFF59E0B);
    }
  }

  Color _colorForFilter(_LogFilter f) {
    switch (f) {
      case _LogFilter.all:
        return const Color(0xFF94A3B8);
      case _LogFilter.requests:
        return const Color(0xFF3B82F6);
      case _LogFilter.responses:
        return const Color(0xFF10B981);
      case _LogFilter.web:
        return const Color(0xFF22D3EE);
      case _LogFilter.errors:
        return const Color(0xFFEF4444);
    }
  }

  // ───────────────────────── الأزرار ─────────────────────────

  Future<void> _copyAll() async {
    final text = _log.exportText();
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _toast('تم نسخ ${_log.count} سطر');
  }

  Future<void> _clear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardBg,
        title: const Text('مسح السجل؟', style: TextStyle(color: _text)),
        content: const Text(
          'هيتم مسح السطور من الشاشة (الملف على الجهاز بيفضل زي ما هو).',
          style: TextStyle(color: _muted, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: _muted))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('مسح', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (ok == true) {
      _log.clear();
      if (context.mounted) _toast('تم مسح السجل');
    }
  }

  Future<void> _share(BuildContext context) async {
    final text = _log.exportText();
    try {
      await Share.share(text, subject: 'Vantzia Driver - ديبج مود');
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) _toast('المشاركة مش متاحة، تم نسخ اللوج بدلها');
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF1F2A44),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
