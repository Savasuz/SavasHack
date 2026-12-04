import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(MaterialApp(
  title: 'SUNETUZ',
  debugShowCheckedModeBanner: false,
  theme: ThemeData.dark(useMaterial3: true),
  home: const SunetuzScreen(),
));

class SunetuzScreen extends StatefulWidget {
  const SunetuzScreen({super.key});

  @override
  State<SunetuzScreen> createState() => _SunetuzScreenState();
}

class _SunetuzScreenState extends State<SunetuzScreen> {
  static final home = Uri.parse('https://savasuz.github.io/SavasHack/');
  static const background = Color(0xff081523);

  late final WebViewController controller;
  int progress = 0;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setBackgroundColor(background)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => update(() {
          progress = 0;
          failed = false;
        }),
        onProgress: (value) => update(() => progress = value),
        onWebResourceError: (error) {
          if (error.isForMainFrame == true) update(() => failed = true);
        },
        onNavigationRequest: navigate,
      ))
      ..loadRequest(home);
  }

  void update(VoidCallback change) {
    if (mounted) setState(change);
  }

  Future<NavigationDecision> navigate(NavigationRequest request) async {
    final uri = Uri.tryParse(request.url);
    if (!request.isMainFrame ||
        (uri?.scheme == home.scheme && uri?.host == home.host && uri?.port == home.port && uri?.path == home.path)) {
      return NavigationDecision.navigate;
    }
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Havolani ochib bo‘lmadi')),
        );
      }
    }
    return NavigationDecision.prevent;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: background,
    body: SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          WebViewWidget(controller: controller),
          if (!failed && progress < 100)
            Align(
              alignment: Alignment.topCenter,
              child: LinearProgressIndicator(
                value: progress == 0 ? null : progress / 100,
              ),
            ),
          if (failed)
            ColoredBox(
              color: background,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('SUNETUZ ochilmadi'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => controller.loadRequest(home),
                      child: const Text('Qayta urinish'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
