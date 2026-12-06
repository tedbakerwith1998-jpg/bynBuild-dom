import 'package:material_ui/material_ui.dart';

import 'engine.dart';
import 'game_screen.dart';
import 'info_screens.dart';
import 'stats.dart';
import 'storage.dart';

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
        colorScheme: ColorScheme.fromSeed(
          seedColor: gold,
          brightness: Brightness.dark,
        ),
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
  late Future<(Settings, Stats, DEngine?)> _data = _load();

  Future<(Settings, Stats, DEngine?)> _load() async {
    final s = await Settings.load();
    Sfx.enabled = s.sound;
    final st = await Stats.load();
    DEngine? saved;
    try {
      saved = await SavedGame.load();
    } catch (_) {
      saved = null;
    }
    return (s, st, saved);
  }

  void _reload() => setState(() => _data = _load());

  Future<void> _play(Settings s, Stats st, {DEngine? resume}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(settings: s, stats: st, resume: resume),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _save(Settings s) async {
    Sfx.enabled = s.sound;
    try {
      await s.save();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('مقدرتش احفظ الاعدادات')));
      }
    }
  }

  Future<void> _discardSaved() async {
    await SavedGame.clear();
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: WoodBackground()),
          SafeArea(
            child: FutureBuilder<(Settings, Stats, DEngine?)>(
              future: _data,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('حصلت مشكلة في تحميل البيانات'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _reload,
                          child: const Text('حاول تاني'),
                        ),
                      ],
                    ),
                  );
                }
                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: gold),
                  );
                }
                final (s, st, saved) = snap.data!;
                return StatefulBuilder(
                  builder: (context, set) => _body(s, st, saved, set),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(Settings s, Stats st, DEngine? saved, StateSetter set) {
    void upd(VoidCallback f) {
      set(f);
      _save(s);
    }

    final mode = s.mode;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            children: [
              Center(
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: gold, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x88000000),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset('assets/logo.png', fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'DOMINO KING',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: gold,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
              const Text(
                'دومينو',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 16),
              ),
              const SizedBox(height: 16),
              if (saved != null) _resumeCard(saved, st),
              _card('نوع اللعب', [
                SegmentedButton<GameMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: GameMode.solo,
                      label: Text('ضد الكمبيوتر'),
                    ),
                    ButtonSegment(
                      value: GameMode.teams,
                      label: Text('شراكة 2 ضد 2'),
                    ),
                    ButtonSegment(value: GameMode.local, label: Text('محلي')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (v) => upd(() => s.mode = v.first),
                ),
                const SizedBox(height: 8),
                Text(
                  _modeHint(mode),
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ]),
              if (mode == GameMode.solo)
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
              if (mode == GameMode.local)
                _card('عدد اللاعبين', [
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 2, label: Text('2')),
                      ButtonSegment(value: 3, label: Text('3')),
                      ButtonSegment(value: 4, label: Text('4')),
                    ],
                    selected: {s.locals},
                    onSelectionChanged: (v) => upd(() => s.locals = v.first),
                  ),
                ]),
              if (mode != GameMode.local)
                _card('المستوى', [
                  SegmentedButton<Level>(
                    showSelectedIcon: false,
                    segments: [
                      for (final l in Level.values)
                        ButtonSegment(value: l, label: Text(levelNames[l]!)),
                    ],
                    selected: {s.level},
                    onSelectionChanged: (v) => upd(() => s.level = v.first),
                  ),
                ]),
              _card('المباراة', [
                const Text(
                  'هدف المباراة',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 6),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final t in targetChoices)
                      ButtonSegment(value: t, label: Text('$t')),
                  ],
                  selected: {s.target},
                  onSelectionChanged: (v) => upd(() => s.target = v.first),
                ),
                const SizedBox(height: 12),
                const Text(
                  'قاعدة السحب',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 6),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('سحب من المخزن')),
                    ButtonSegment(value: false, label: Text('بلوك')),
                  ],
                  selected: {s.drawFromYard},
                  onSelectionChanged: (v) =>
                      upd(() => s.drawFromYard = v.first),
                ),
              ]),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                activeThumbColor: gold,
                title: const Text('الصوت والاهتزاز'),
                value: s.sound,
                onChanged: (v) => upd(() => s.sound = v),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
          child: Column(
            children: [
              SizedBox(
                height: 58,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: woodDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => _play(s, st),
                  icon: const Icon(Icons.play_arrow_rounded, size: 30),
                  label: const Text(
                    'العب',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x88E9B949)),
                      ),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StatsScreen(),
                          ),
                        );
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
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x88E9B949)),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const RulesScreen()),
                      ),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: const Text('القواعد'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _modeHint(GameMode m) => switch (m) {
    GameMode.solo =>
      'انت لوحدك ضد الكمبيوتر. خصم واحد او تلاتة، وبتختار مستوى الصعوبة.',
    GameMode.teams => 'انت وشريكك (قاعد قدامك والكمبيوتر بيلعب عنه) ضد خصمين. النقط للفريق كله.',
    GameMode.local => 'كل اللاعبين على نفس الموبايل، وشاشة تسليم بين كل دور عشان محدش يشوف احجار التاني.',
  };

  Widget _resumeCard(DEngine g, Stats st) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xCC3A1F0E),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: gold, width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.restore_rounded, color: gold),
            const SizedBox(width: 8),
            const Text(
              'عندك مباراة محفوظة',
              style: TextStyle(
                color: gold,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Text(
              '${g.teamScore(0)} نقطة',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${g.cfg.title} · جولة ${g.round} · ${g.cfg.target} نقطة',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: woodDark,
                ),
                onPressed: () {
                  final s = _settingsFor(g.cfg);
                  _play(s, st, resume: g);
                },
                child: const Text(
                  'كمل المباراة',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white54),
              onPressed: _discardSaved,
              child: const Text('اتركها'),
            ),
          ],
        ),
      ],
    ),
  );

  Settings _settingsFor(GameConfig c) => Settings(
    mode: c.mode,
    opponents: c.opponents,
    locals: c.locals,
    level: c.level,
    target: c.target,
    drawFromYard: c.drawFromYard,
    sound: Sfx.enabled,
  );

  Widget _card(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0x991E0F06),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0x33E9B949)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}
