import 'package:material_ui/material_ui.dart';

import 'engine.dart';
import 'game_screen.dart';
import 'info_screens.dart';
import 'stats.dart';

void main() => runApp(const DominoApp());

class DominoApp extends StatelessWidget {
  const DominoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DOMINO KING',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<(Settings, Stats)> _data = _load();

  Future<(Settings, Stats)> _load() async {
    final s = await Settings.load();
    Sfx.enabled = s.sound;
    return (s, await Stats.load());
  }

  void _reload() => setState(() => _data = _load());

  Future<void> _play(Settings s, Stats st) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => GameScreen(settings: s, stats: st)));
    if (mounted) _reload();
  }

  Future<void> _save(Settings s) async {
    Sfx.enabled = s.sound;
    try {
      await s.save();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مقدرتش احفظ الاعدادات')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: WoodBackground()),
        SafeArea(
          child: FutureBuilder<(Settings, Stats)>(
            future: _data,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('حصلت مشكلة في تحميل البيانات'),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _reload, child: const Text('حاول تاني')),
                  ]),
                );
              }
              if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: gold));
              final (s, st) = snap.data!;
              return StatefulBuilder(builder: (context, set) => _body(s, st, set));
            },
          ),
        ),
      ]),
    );
  }

  Widget _body(Settings s, Stats st, StateSetter set) {
    void upd(VoidCallback f) {
      set(f);
      _save(s);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Center(
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: gold, width: 2),
              boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 20, offset: Offset(0, 8))],
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset('assets/logo.png', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 12),
        const Text('DOMINO KING',
            textAlign: TextAlign.center,
            style: TextStyle(color: gold, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 3)),
        const Text('دومينو', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 16)),
        const SizedBox(height: 20),
        _card('نوع اللعب', [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('ضد الكمبيوتر')),
              ButtonSegment(value: true, label: Text('لاعبين على موبايل')),
            ],
            selected: {s.pass},
            onSelectionChanged: (v) => upd(() => s.pass = v.first),
          ),
        ]),
        if (!s.pass) ...[
          _card('عدد الخصوم', [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 1, label: Text('خصم واحد')),
                ButtonSegment(value: 3, label: Text('3 خصوم')),
              ],
              selected: {s.opponents},
              onSelectionChanged: (v) => upd(() => s.opponents = v.first),
            ),
          ]),
          _card('المستوى', [
            SegmentedButton<Level>(
              showSelectedIcon: false,
              segments: [for (final l in Level.values) ButtonSegment(value: l, label: Text(levelNames[l]!))],
              selected: {s.level},
              onSelectionChanged: (v) => upd(() => s.level = v.first),
            ),
          ]),
        ],
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          activeThumbColor: gold,
          title: const Text('الصوت والاهتزاز'),
          value: s.sound,
          onChanged: (v) => upd(() => s.sound = v),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 58,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: woodDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
            onPressed: () => _play(s, st),
            icon: const Icon(Icons.play_arrow_rounded, size: 30),
            label: const Text('العب', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white, side: const BorderSide(color: Color(0x88E9B949))),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsScreen()));
                if (mounted) _reload();
              },
              icon: const Icon(Icons.bar_chart_rounded),
              label: const Text('الاحصائيات'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white, side: const BorderSide(color: Color(0x88E9B949))),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RulesScreen())),
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('القواعد'),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _card(String title, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x991E0F06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x33E9B949)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...children,
        ]),
      );
}
