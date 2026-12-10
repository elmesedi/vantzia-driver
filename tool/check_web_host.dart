import '../lib/utils/web_host.dart';

void main() {
  final cases = <String, String>{
    // stage + صفحة ويب → www
    'https://stage.vantzia.com/driver/webview-auth?token=abc.def.ghi&lang=ar&page=home':
        'https://www.vantzia.com/driver/webview-auth?token=abc.def.ghi&lang=ar&page=home',
    'https://stage.vantzia.com/driver/trips?lang=ar':
        'https://www.vantzia.com/driver/trips?lang=ar',
    // www أصلاً → زي ما هو
    'https://www.vantzia.com/driver/webview-auth?token=abc&lang=ar':
        'https://www.vantzia.com/driver/webview-auth?token=abc&lang=ar',
    // شركة تانية خالص → زي ما هو
    'https://fleet.othercompany.com/driver/webview-auth?token=xyz&lang=ar':
        'https://fleet.othercompany.com/driver/webview-auth?token=xyz&lang=ar',
    // دومين تالت بأي شكل → زي ما هو
    'https://app.example.org/user/profile?lang=ar':
        'https://app.example.org/user/profile?lang=ar',
    // API على stage → زي ما هو
    'https://stage.vantzia.com/api/v1/driver/menu?lang=ar':
        'https://stage.vantzia.com/api/v1/driver/menu?lang=ar',
    'https://stage.vantzia.com/api/v1/driver/login':
        'https://stage.vantzia.com/api/v1/driver/login',
    '': '',
  };
  var fail = 0;
  cases.forEach((input, want) {
    final got = forceWebviewHost(input);
    final ok = got == want;
    if (!ok) fail++;
    print('${ok ? "PASS" : "FAIL"}  ${input.isEmpty ? "(فاضي)" : input}');
    if (!ok) {
      print('      got      $got');
      print('      expected $want');
    }
  });
  print(fail == 0 ? 'ALL ${cases.length} PASS' : '$fail FAILED');
}
