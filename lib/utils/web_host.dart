import 'app_config.dart';

/// بتبدّل هوست صفحات الويب من [AppConfig.webviewHostFrom] لـ[AppConfig.webviewHostTo].
///
/// السبب: المنيو بيرجّع لينكات على stage.vantzia.com والمديول (webview-auth) مش
/// مفعّل هناك، بينما نفس التوكن بيفتح على www.vantzia.com.
///
/// التبديل مشروط بحاجتين مع بعض:
///   ١. الهوست الحالي هو بالظبط [AppConfig.webviewHostFrom].
///   ٢. المسار صفحة ويب (تحت `/driver` أو فيه `webview-auth`).
/// فأي هوست تاني — شركة تانية أو دومين مختلف — بيتفتح زي ما هو، وروابط الـAPI
/// اللي على stage مابتتلمسش.
String forceWebviewHost(String url) {
  final from = AppConfig.webviewHostFrom.trim().toLowerCase();
  final to = AppConfig.webviewHostTo.trim();
  if (from.isEmpty || to.isEmpty || url.isEmpty) return url;
  final u = Uri.tryParse(url);
  if (u == null || !u.hasScheme || u.host.isEmpty) return url;
  if (u.host.toLowerCase() != from) return url;
  final isWebPage =
      u.path.startsWith(AppConfig.webBasePath) || u.path.contains('webview-auth');
  if (!isWebPage) return url;
  return u.replace(host: to).toString();
}
