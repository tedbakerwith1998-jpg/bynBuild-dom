import 'package:material_ui/material_ui.dart';

import 'engine.dart';
import 'game_screen.dart';
import 'stats.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  static const _items = <(String, String)>[
    ('المجموعة', 'دومينو دبل سيكس: 28 حجر من (0|0) لحد (6|6).'),
    ('التوزيع', 'لاعبين اتنين: 7 احجار لكل واحد. تلات لاعبين: 7 لكل واحد. اربع لاعبين: 5 احجار لكل واحد. الباقي بيفضل في المخزن.'),
    ('البداية', 'اول جولة بيبدأ صاحب اكبر دبل. بعد كده البداية بتتبدل كل جولة.'),
    ('اللعب', 'تحط حجر رقمه يطابق رقم طرف من اطراف اللعب. الدبل بيتحط واقف.'),
    ('السحب', 'لو معاكش حجر ينفع، بتسحب من المخزن لحد ما يطلعلك حجر ينفع. لو المخزن فضي بتعدّي.'),
    ('قاعدة البلوك', 'لو اخترت بلوك، مفيش سحب خالص: اللي معاه حجر مينفعش يعدّي على طول.'),
    ('انتهاء الجولة', 'اول واحد يخلّص احجاره بياخد نقط احجار الباقيين كلها.'),
    ('الجولة المقفولة', 'لو محدش قادر يلعب، الجولة بتتقفل. صاحب اقل نقط في ايده بيكسب نقط الباقيين. لو التعادل في اقل نقط محدش بياخد حاجة.'),
    ('الشراكة 2 ضد 2', 'انت وشريكك (قاعد قدامك) ضد خصمين. النقط بتتحسب للفريق: لو شريكك خلّص احجاره الفريق كله بياخد النقط، وفي الجولة المقفولة بتتجمع نقط الفريق كله.'),
    ('الفوز باللعبة', 'اول لاعب (او فريق) يوصل هدف المباراة اللي اخترته: 100 او 150 او 200 نقطة.'),
    ('المستويات', 'سهل: بيلعب عشوائي اغلب الوقت. متوسط: بيفرّغ الاحجار التقيلة وبيراعي اطراف اللعب. محترف: كمان بيحسب كل الاحجار اللي نزلت واللي فاضلة، وبيقفل على الخصم، وبيراعي شريكه.'),
    ('التلميح', 'زرار التلميح بيقترحلك احسن حجر متاح بحساب الاحجار الظاهرة.'),
    ('لاعبين على موبايل واحد', 'من 2 لـ 4 لاعبين. كل لاعب بيشوف احجاره بس. بعد كل دور بتظهر شاشة تسليم عشان محدش يشوف احجار التاني.'),
    ('حفظ المباراة', 'لو خرجت من المباراة وهي شغالة بتتحفظ، وتقدر تكملها من الصفحة الرئيسية.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قواعد اللعبة'), backgroundColor: woodDark),
      body: Stack(children: [
        const Positioned.fill(child: WoodBackground()),
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (t, d) in _items)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x991E0F06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x33E9B949)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(d, style: const TextStyle(color: Colors.white, height: 1.5)),
                ]),
              ),
          ],
        ),
      ]),
    );
  }
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late Future<Stats> _f = Stats.load();

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تصفير الاحصائيات؟'),
        content: const Text('كل الارقام هترجع صفر.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لا')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('صفّر')),
        ],
      ),
    );
    if (ok != true) return;
    await Stats.reset();
    if (mounted) setState(() => _f = Stats.load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الاحصائيات'), backgroundColor: woodDark, actions: [
        IconButton(onPressed: _reset, icon: const Icon(Icons.delete_outline_rounded)),
      ]),
      body: Stack(children: [
        const Positioned.fill(child: WoodBackground()),
        FutureBuilder<Stats>(
          future: _f,
          builder: (context, snap) {
            if (snap.hasError) return const Center(child: Text('مقدرتش اقرا الاحصائيات'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: gold));
            final s = snap.data!;
            if (s['played'] == 0 && s['rounds'] == 0) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.bar_chart_rounded, size: 64, color: Colors.white30),
                    SizedBox(height: 12),
                    Text('لسه ملعبتش ضد الكمبيوتر. خلّص لعبة وهتلاقي ارقامك هنا.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 16)),
                  ]),
                ),
              );
            }
            final rate = s['played'] == 0 ? 0 : (s['wins'] * 100 / s['played']).round();
            return ListView(padding: const EdgeInsets.all(16), children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  _tile('العاب لعبتها', '${s['played']}'),
                  _tile('العاب كسبتها', '${s['wins']}'),
                  _tile('نسبة الفوز', '$rate%'),
                  _tile('اعلى نتيجة', '${s['best']}'),
                  _tile('فوز ورا بعض', '${s['streak']}'),
                  _tile('اطول سلسلة فوز', '${s['bestStreak']}'),
                  _tile('جولات كسبتها', '${s['roundsWon']} / ${s['rounds']}'),
                  _tile('جولات اتقفلت', '${s['blocked']}'),
                ],
              ),
              const SizedBox(height: 14),
              for (final l in Level.values)
                _row('مستوى ${levelNames[l]}', '${s['wins_${l.name}']} فوز من ${s['played_${l.name}']}'),
              for (final m in [GameMode.solo, GameMode.teams])
                _row(_modeName(m), '${s['wins_${m.name}']} فوز من ${s['played_${m.name}']}'),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('الاحصائيات بتتحسب للعب ضد الكمبيوتر بس (فردي او شراكة).',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12)),
              ),
            ]);
          },
        ),
      ]),
    );
  }

  String _modeName(GameMode m) => switch (m) {
        GameMode.solo => 'ضد الكمبيوتر',
        GameMode.teams => 'شراكة 2 ضد 2',
        GameMode.local => 'لعب محلي',
      };

  Widget _row(String label, String value) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration:
            BoxDecoration(color: const Color(0x991E0F06), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Expanded(
              child: Text(label, style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
          Text(value, style: const TextStyle(color: Colors.white)),
        ]),
      );

  Widget _tile(String label, String value) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x991E0F06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x33E9B949)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ]),
      );
}
