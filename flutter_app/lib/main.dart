import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  bool online = false;
  final preferences = SharedPreferencesAsync();

  Future<void> restoreStatus() async {
    final active = await preferences.getBool('online') ?? false;
    if (mounted) setState(() => online = active);
  }

  Future<void> editId() async {
    final active = await showDialog<bool>(
      context: context, builder: (_) => const IdDialog(),
    );
    if (active == null || !mounted) return;
    await preferences.setBool('online', active);
    if (mounted) setState(() => online = active);
  }

  void showRules() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Foydalanish qoidalari'),
      content: const Text(
        'Sozlamalarda 17, 18 yoki 19 bilan boshlanadigan 10 xonali ID kiriting. '
        'Online belgisi ID formatiga bog‘liq. O‘yinlardagi SCAN natijalari '
        'ilovada tasodifiy tanlanadi. Natija kafolatlanmaydi.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Yopish')),
      ],
    ),
  );


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    startPolling();
    restoreStatus();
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

  void openGame(String game, String title, IconData icon) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => GameScreen(game: game, title: title, icon: icon)),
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
        IconButton(tooltip: 'Sozlamalar', icon: const Icon(Icons.settings_outlined), onPressed: editId),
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
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Chip(
            avatar: Icon(Icons.circle, size: 12,
              color: online ? Colors.lightGreenAccent : Colors.grey),
            label: Text(online ? 'Online' : 'Offline'),
          ),
        ),
      ),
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
          trailing: const Icon(Icons.chevron_right), onTap: () => openGame(id, title, icon),
        )),
      const SizedBox(height: 16),
      OutlinedButton.icon(icon: const Icon(Icons.android), label: const Text('BetWinner APK'),
        onPressed: () => openLink('apkLink', apk)),
      TextButton(onPressed: showRules, child: const Text('Qoidalar')),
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


class IdDialog extends StatefulWidget {
  const IdDialog({super.key});

  @override
  State<IdDialog> createState() => _IdDialogState();
}

class _IdDialogState extends State<IdDialog> {
  String id = '';
  String? error;

  void save() {
    if (!RegExp(r'^1[789][0-9]{8}$').hasMatch(id)) {
      setState(() => error = '17, 18 yoki 19 bilan boshlanadigan 10 ta raqam kiriting.');
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('BetWinner ID'),
    content: TextField(
      keyboardType: TextInputType.number,
      maxLength: 10,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: '10 xonali ID', errorText: error),
      onChanged: (value) => setState(() {
        id = value;
        error = null;
      }),
      onSubmitted: (_) => save(),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Offline')),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Yopish')),
      FilledButton(onPressed: save, child: const Text('Saqlash')),
    ],
  );
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.game, required this.title, required this.icon});
  final String game;
  final String title;
  final IconData icon;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final random = Random();
  Timer? scan;
  int? selected;
  bool scanning = false;

  int get count => widget.game == 'thimbles' ? 3 : 5;

  void start() {
    setState(() {
      selected = null;
      scanning = true;
    });
    scan = Timer(const Duration(milliseconds: 700), () => setState(() {
      selected = random.nextInt(count) + 1;
      scanning = false;
    }));
  }

  void reset() {
    scan?.cancel();
    setState(() {
      selected = null;
      scanning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final result = selected;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final thimbles = widget.game == 'thimbles';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(tooltip: 'Qayta boshlash', onPressed: reset, icon: const Icon(Icons.restart_alt)),
        ],
      ),
      body: SafeArea(child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 32, 12, 24),
            child: Column(children: [
              if (!thimbles)
                Text('${result ?? 0}', style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold)),
              Row(children: [
                for (var index = 1; index <= count; index++)
                  Expanded(child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: AnimatedContainer(
                      duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: result == index ? colors.primaryContainer : colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: result == index ? colors.primary : colors.outlineVariant),
                      ),
                      child: Column(children: [Icon(widget.icon, size: 20), Text('$index')]),
                    ),
                  )),
              ]),
              const SizedBox(height: 20),
              Semantics(liveRegion: true, child: Text(
                scanning ? 'Natija tayyorlanmoqda…' : result == null ? 'Natija uchun SCAN tugmasini bosing.'
                    : thimbles ? '$result-variant tanlandi' : '$result-qator tanlandi',
                textAlign: TextAlign.center,
              )),
            ]),
          )),
          const SizedBox(height: 20),
          FilledButton(onPressed: scanning ? null : start, child: const Text('SCAN')),
          const SizedBox(height: 16),
          const Text('Tasodifiy demo natijasi', textAlign: TextAlign.center),
        ],
      )),
    );
  }

  @override
  void dispose() {
    scan?.cancel();
    super.dispose();
  }
}
