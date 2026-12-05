// لوحة الخطوات: الربط مع Health Connect، آخر 7 أيام، وإدخال يدوي.
import 'package:flutter/material.dart';

import '../core/steps.dart';
import '../data/db.dart';
import '../logic/dates.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';

Future<void> showStepsSheet(BuildContext context, AppDb db, int target) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _StepsSheet(db: db, target: target),
    );

class _StepsSheet extends StatefulWidget {
  final AppDb db;
  final int target;
  const _StepsSheet({required this.db, required this.target});
  @override
  State<_StepsSheet> createState() => _StepsSheetState();
}

class _StepsSheetState extends State<_StepsSheet> {
  StepsStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final s = await StepsService.status();
    if (mounted) setState(() => _status = s);
    if (s == StepsStatus.ready) await StepsService.sync(widget.db);
  }

  Future<void> _connect() async {
    setState(() => _busy = true);
    if (_status == StepsStatus.needsInstall) {
      await StepsService.installHealthConnect();
    } else {
      await StepsService.connect();
    }
    await _check();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _manual() async {
    final v = await askInt(context, 'خطوات اليوم', suffix: 'خطوة');
    if (v != null) await widget.db.saveSteps(ymd(DateTime.now()), v, 'manual');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final from = ymd(DateTime.now().subtract(const Duration(days: 6)));
    return StreamBuilder<List<DailyStep>>(
      stream: widget.db.watchStepsSince(from),
      builder: (context, snap) {
        final rows = {for (final r in snap.data ?? <DailyStep>[]) r.date: r};
        final today = rows[ymd(DateTime.now())];
        final days = [for (var i = 6; i >= 0; i--) DateTime.now().subtract(Duration(days: i))];
        final maxV = [widget.target, ...rows.values.map((r) => r.steps)].reduce((a, b) => a > b ? a : b).toDouble();
        final (statusText, action) = switch (_status) {
          null => ('نفحص الربط...', null),
          StepsStatus.unsupported => ('هذا الجهاز لا يدعم Health Connect. أدخل الخطوات يدويًا، أو زامن من الجوال.', null),
          StepsStatus.needsInstall => ('Health Connect غير مثبّت أو يحتاج تحديث.', 'ثبّت Health Connect'),
          StepsStatus.needsPermission => ('اسمح لتمريني بقراءة الخطوات. في أندرويد 14 فأحدث يحسبها الجوال نفسه.', 'اربط الخطوات'),
          StepsStatus.ready => ('مربوط مع Health Connect ✓ يتحدث كل ما فتحت التطبيق.', null),
        };
        return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 28), children: [
          Text('خطواتي', style: context.t.headlineSmall),
          const SizedBox(height: 12),
          BigNumber(
            label: 'اليوم${today == null ? '' : ' · ${_src(today.source)}'}',
            value: '${today?.steps ?? 0}',
            unit: 'من ${widget.target}',
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ((today?.steps ?? 0) / widget.target).clamp(0, 1).toDouble(),
              minHeight: 10,
              backgroundColor: c.cardStrong,
              color: c.accent,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 130,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final d in days)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text(_k(rows[ymd(d)]?.steps ?? 0), style: context.t.labelSmall),
                    const SizedBox(height: 4),
                    Container(
                      height: 90 * ((rows[ymd(d)]?.steps ?? 0) / maxV).clamp(0.03, 1),
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: (rows[ymd(d)]?.steps ?? 0) >= widget.target ? c.accent : c.accent.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_short[d.weekday]!, style: context.t.labelSmall),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
            child: Text(statusText),
          ),
          const SizedBox(height: 10),
          if (action != null)
            FilledButton.icon(
              onPressed: _busy ? null : _connect,
              icon: const Icon(Icons.link_rounded),
              label: Text(action),
            ),
          const SizedBox(height: 6),
          OutlinedButton.icon(onPressed: _manual, icon: const Icon(Icons.edit_outlined), label: const Text('أدخل خطوات اليوم يدويًا')),
          const SizedBox(height: 8),
          Text('StepsApp ما يرسل لـHealth Connect، لكن الجوال يحسب نفس الخطوات. الأرقام قد تختلف قليلًا.',
              style: context.t.bodySmall),
        ]);
      },
    );
  }

  static const _short = {7: 'أحد', 1: 'اثنين', 2: 'ثلاث', 3: 'أربع', 4: 'خميس', 5: 'جمعة', 6: 'سبت'};
  String _src(String s) => switch (s) { 'health_connect' => 'Health Connect', 'manual' => 'يدوي', _ => s };
  String _k(int n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';
}
