import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(MaterialApp(
  title: 'SUNETUZ',
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xff67dfff), brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xff081523),
  ),
  home: const SunetuzHome(),
));

class SunetuzHome extends StatefulWidget {
  const SunetuzHome({super.key});

  @override
  State<SunetuzHome> createState() => _SunetuzHomeState();
}

class _SunetuzHomeState extends State<SunetuzHome> with WidgetsBindingObserver {
  static final endpoint = Uri.parse(
    'https://sunetuz-aviator-admin-default-rtdb.asia-southeast1.firebasedatabase.app/aviator.json',
  );
  static final telegram = Uri.parse('https://t.me/+B7nEGQy2FGxhODgy');
  static final apk = Uri.parse('https://bvwdcuyr2ogy.top/2HGX?p=%2Fmobile%2F');
  final remote = ValueNotifier<Map<String, dynamic>>({});
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  Timer? poll;
  bool fetching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    startPolling();
  }

  void startPolling() {
    poll?.cancel();
    refresh();
    poll = Timer.periodic(const Duration(seconds: 10), (_) => refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      startPolling();
    } else {
      poll?.cancel();
    }
  }

  Future<void> refresh() async {
    if (fetching) return;
    fetching = true;
    try {
      final request = await client.getUrl(endpoint);
      final response = await request.close().timeout(const Duration(seconds: 5));
      final body = await response.transform(utf8.decoder).join()
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200 && mounted) {
        remote.value = fields(jsonDecode(body));
      }
    } on Exception {
      // Keep the last successful data during connection failures.
    } finally {
      fetching = false;
    }
  }

  void openGame(String game) => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => SunetuzScreen(game: game)),
  );

  Future<void> openLink(String key, Uri fallback) async {
    final uri = Uri.tryParse(remote.value[key]?.toString() ?? '');
    final allowed = uri != null && uri.host.isNotEmpty &&
        (key == 'telegramLink'
          ? uri.scheme == 'https' && const ['t.me', 'telegram.me', 'www.t.me', 'www.telegram.me'].contains(uri.host)
          : const ['http', 'https'].contains(uri.scheme));
    try {
      if (await launchUrl(allowed ? uri : fallback, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // Show feedback below.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Havolani ochib bo‘lmadi')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('SUNETUZ'),
      actions: [
        IconButton(tooltip: 'Yangiliklar', icon: const Icon(Icons.notifications_none),
          onPressed: () => showDialog<void>(context: context, builder: (_) =>
            ValueListenableBuilder(
              valueListenable: remote,
              builder: (context, data, child) => AlertDialog(
                title: const Text('Yangiliklar'),
                content: SingleChildScrollView(child: Text(
                  fields(data['announcement'])['text']?.toString() ?? 'Hozircha yangilik yo‘q.',
                )),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Yopish'))],
              ),
            ),
          ),
        ),
        IconButton(tooltip: 'Telegram', icon: const Icon(Icons.send_outlined),
          onPressed: () => openLink('telegramLink', telegram)),
      ],
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      Card(
        color: const Color(0xff173653),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          leading: const Icon(Icons.flight_takeoff),
          title: const Text('Aviator', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          subtitle: const Text('Signal va tarix'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => AviatorScreen(remote: remote)),
          ),
        ),
      ),
      const Padding(
        padding: EdgeInsets.only(top: 24, bottom: 10),
        child: Text('O‘yinlar', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ),
      for (final (id, title, icon) in const [
        ('apple', 'Apple', Icons.spa_outlined),
        ('thimbles', 'Thimbles', Icons.casino_outlined),
        ('kamikaze', 'Kamikaze', Icons.airplanemode_active),
        ('swamp', 'Swamp Land', Icons.water_outlined),
      ])
        Card(child: ListTile(
          leading: Icon(icon), title: Text(title),
          trailing: const Icon(Icons.chevron_right), onTap: () => openGame(id),
        )),
      const SizedBox(height: 16),
      OutlinedButton.icon(icon: const Icon(Icons.android), label: const Text('BetWinner APK'),
        onPressed: () => openLink('apkLink', apk)),
      TextButton(onPressed: () => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const SunetuzScreen())),
        child: const Text('Sozlamalar va qoidalar')),
    ])),
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    client.close(force: true);
    remote.dispose();
    super.dispose();
  }
}

Map<String, dynamic> fields(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

num? number(Object? value) => num.tryParse(value?.toString() ?? '');

class AviatorScreen extends StatefulWidget {
  const AviatorScreen({super.key, required this.remote});
  final ValueListenable<Map<String, dynamic>> remote;

  @override
  State<AviatorScreen> createState() => _AviatorScreenState();
}

class _AviatorScreenState extends State<AviatorScreen> {
  static const cycle = 180000;
  static const visible = 60000;
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  double coefficient(int slot) {
    var value = (slot ^ 0x9e3779b9) & 0xffffffff;
    value = (value ^ (value << 13)) & 0xffffffff;
    value ^= value >>> 17;
    value = (value ^ (value << 5)) & 0xffffffff;
    return (120 + value % 101) / 100;
  }

  String clock(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Aviator')),
    body: ValueListenableBuilder(
      valueListenable: widget.remote,
      builder: (context, data, child) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final slot = now ~/ cycle;
        final current = fields(data['current']);
        final published = number(current['publishedAt'])?.toInt() ?? 0;
        final manual = number(current['value'])?.toDouble();
        final live = manual != null && manual.isFinite && manual >= 1 &&
            published <= now && now < published + cycle;
        final started = live ? published : slot * cycle;
        final active = now < started + visible;
        final remaining = (started + cycle - now + 999) ~/ 1000;
        final signal = live ? manual : coefficient(slot);
        final history = <(int, double)>[];
        if (live) {
          for (final item in fields(data['history']).values) {
            final entry = fields(item);
            final time = number(entry['time'] ?? entry['publishedAt'])?.toInt();
            final value = number(entry['value'])?.toDouble();
            if (time != null && value != null && value.isFinite && value >= 1 &&
                (time < published || !active)) {
              history.add((time, value));
            }
          }
          history.sort((a, b) => b.$1.compareTo(a.$1));
        } else {
          final latest = active ? slot - 1 : slot;
          for (var i = 0; i < 5; i++) {
            history.add(((latest - i) * cycle, coefficient(latest - i)));
          }
        }
        return SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
          Card(
            color: const Color(0xff173653),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 16),
              child: Column(children: [
                const Icon(Icons.flight_takeoff, size: 36, color: Color(0xff67dfff)),
                const SizedBox(height: 16),
                Text(active ? '${signal.toStringAsFixed(2)}x' : 'Signal kutilmoqda',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: active ? 56 : 24, fontWeight: FontWeight.bold)),
                if (active) Text(live ? 'Admin signali' : 'Avtomatik signal'),
              ]),
            ),
          ),
          ListTile(
            title: const Text('Keyingi signal'),
            trailing: Text(clock(remaining), style: const TextStyle(fontSize: 24)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Oxirgi 5 signal', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final (time, value) in history.take(5))
            ListTile(
              title: Text('${value.toStringAsFixed(2)}x'),
              trailing: Text(TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(time))
                .format(context)),
            ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Natija kafolatlanmaydi', textAlign: TextAlign.center),
          ),
        ]));
      },
    ),
  );

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }
}

class SunetuzScreen extends StatefulWidget {
  const SunetuzScreen({super.key, this.game});
  final String? game;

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
        onPageFinished: (url) {
          final game = widget.game;
          if (game != null && Uri.tryParse(url)?.host == home.host) {
            controller.runJavaScript('openGame(${jsonEncode(game)})');
          }
        },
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

