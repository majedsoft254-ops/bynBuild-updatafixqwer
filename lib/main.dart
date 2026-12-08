import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const QuranApp());

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'القرآن الكريم - ماجد برهوت',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D5C4A)),
          useMaterial3: true,
        ),
        home: const QuranHome(),
      );
}

class QuranHome extends StatefulWidget {
  const QuranHome({super.key});
  @override
  State<QuranHome> createState() => _QuranHomeState();
}

class _QuranHomeState extends State<QuranHome> {
  late final WebViewController controller;
  bool loading = true;
  int progress = 0;
  bool _showingExitDialog = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF07172B))
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          final uri = Uri.tryParse(request.url);
          if (uri == null) return NavigationDecision.prevent;
          final scheme = uri.scheme.toLowerCase();
          final host = uri.host.toLowerCase();
          final external = scheme == 'whatsapp' || scheme == 'tg' ||
              scheme == 'tel' || scheme == 'mailto' ||
              host == 'wa.me' || host.endsWith('.whatsapp.com') ||
              host == 't.me' || host == 'telegram.me';
          if (external) {
            _openExternal(uri);
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
        onProgress: (value) => setState(() => progress = value),
        onPageFinished: (_) => setState(() => loading = false),
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) {
            setState(() => loading = false);
          }
        },
      ))
      ..loadFlutterAsset('assets/index.html');
  }

  Future<void> _openExternal(Uri uri) async {
    Uri? fallback;
    if (uri.scheme.toLowerCase() == 'whatsapp') {
      final phone = uri.queryParameters['phone'];
      final message = uri.queryParameters['text'];
      if (phone != null && phone.isNotEmpty) {
        fallback = Uri.https(
          'wa.me',
          '/${phone.replaceAll(RegExp(r'[^0-9+]'), '')}',
          message == null ? null : {'text': message},
        );
      } else {
        fallback = Uri.https('api.whatsapp.com', '/send', uri.queryParameters);
      }
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && fallback != null) {
        await launchUrl(fallback, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (fallback != null) {
        try {
          await launchUrl(fallback, mode: LaunchMode.externalApplication);
        } catch (_) {}
      }
    }
  }

  Future<void> _confirmExit() async {
    if (_showingExitDialog || !mounted) return;
    _showingExitDialog = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('الخروج من التطبيق؟', textAlign: TextAlign.center),
        content: const Text('هل تريد بالفعل إغلاق تطبيق القرآن الكريم؟', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('لا، متابعة القراءة'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('نعم، خروج'),
          ),
        ],
      ),
    );
    _showingExitDialog = false;
    if (shouldExit == true && mounted) {
      await SystemNavigator.pop();
    }
  }


  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _confirmExit();
        },
        child: Scaffold(
          body: SafeArea(
            child: Stack(children: [
              WebViewWidget(controller: controller),
              if (loading)
                Positioned.fill(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset('assets/support_background.jpg', fit: BoxFit.cover),
                      ColoredBox(color: const Color(0xCC06152A)),
                      Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const CircularProgressIndicator(color: Color(0xFFD4AF37)),
                          const SizedBox(height: 14),
                          const Text('القرآن الكريم', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('جارٍ تجهيز التطبيق... $progress%', style: const TextStyle(color: Colors.white70)),
                        ]),
                      ),
                    ],
                  ),
                ),
            ]),
          ),
        ),
      );
}
