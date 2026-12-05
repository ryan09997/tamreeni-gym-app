import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';

import '../data/db.dart';
import '../logic/calc.dart';
import '../logic/dates.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';
import '../widgets/progress_card.dart';

class WeightScreen extends StatefulWidget {
  final AppDb db;
  const WeightScreen({super.key, required this.db});
  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  final _w = TextEditingController();
  final _waist = TextEditingController();
  final _belly = TextEditingController();
  final _chest = TextEditingController();
  final _hip = TextEditingController();
  final _arm = TextEditingController();
  String? _photo;
  bool _more = false;
  DateTime _date = DateTime.now();

  double? _d(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.'));

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(
          source: Platform.isAndroid ? ImageSource.camera : ImageSource.gallery, maxWidth: 1080, imageQuality: 80);
      if (x == null) return;
      final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'progress_photos'));
      await dir.create(recursive: true);
      final dest = p.join(dir.path, '${ymd(_date)}_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await File(x.path).copy(dest);
      setState(() => _photo = dest);
    } catch (e) {
      if (mounted) toast(context, 'تعذّر أخذ الصورة: $e');
    }
  }

  Future<void> _add() async {
    final w = double.tryParse(_w.text.replaceAll(',', '.'));
    if (w == null || w < 30 || w > 300) return toast(context, 'أدخل وزنًا صحيحًا بالكيلو');
    await widget.db.addMeasurementFull(ymd(_date),
        weight: w, waist: _d(_waist), belly: _d(_belly), chest: _d(_chest), hip: _d(_hip), arm: _d(_arm), photo: _photo);
    for (final c in [_w, _waist, _belly, _chest, _hip, _arm]) {
      c.clear();
    }
    _photo = null;
    if (mounted) {
      FocusScope.of(context).unfocus();
      toast(context, 'حُفظت القراءة');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BodyMeasurement>>(
      stream: widget.db.watchMeasurements(),
      builder: (context, snap) {
        final rows = snap.data ?? [];
        final pts = rows.map((r) => (parseYmd(r.date), r.weightKg)).toList();
        final avg = movingAverage7(pts);
        final c = context.c;
        final diff = avg.isEmpty ? 0.0 : avg.last.$2 - pts.first.$2;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const ScreenHeader(kicker: 'وزنك وقياساتك وتقدّمك', title: 'جسمي'),
            ProgressCard(db: widget.db, measurements: rows),
            SectionCard(
              tone: Tone.accent,
              child: avg.isEmpty
                  ? const Text('سجّل وزنك ومحيط خصرك اليوم كاختبار بداية، وسيظهر هنا متوسط 7 أيام ورسم الاتجاه.')
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Expanded(
                          child: BigNumber(
                              label: 'متوسط آخر 7 أيام', value: avg.last.$2.toStringAsFixed(1), unit: 'كغ'),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: c.canvas, borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            '${diff <= 0 ? '↓' : '↑'} ${diff.abs().toStringAsFixed(1)} كغ منذ البداية',
                            style: context.t.labelMedium?.copyWith(color: diff <= 0 ? c.accent : c.peachInk),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      SizedBox(height: 200, child: _chart(context, pts, avg)),
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.circle, size: 9, color: c.inkMuted.withValues(alpha: 0.5)),
                        Text('  القراءة اليومية     ', style: context.t.bodySmall),
                        Icon(Icons.circle, size: 9, color: c.accent),
                        Text('  متوسط 7 أيام', style: context.t.bodySmall),
                      ]),
                    ]),
            ),
            SectionCard(
              title: 'قراءة جديدة',
              trailing: TextButton.icon(
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(ymd(_date) == ymd(DateTime.now()) ? 'اليوم' : dayMonthAr(_date)),
                onPressed: () async {
                  final d = await showDatePicker(
                      context: context, initialDate: _date, firstDate: DateTime(2024), lastDate: DateTime.now());
                  if (d != null) setState(() => _date = d);
                },
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _w,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'الوزن', suffixText: 'كغ'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _waist,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'الخصر (اختياري)', suffixText: 'سم'),
                    ),
                  ),
                ]),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _more = !_more),
                    icon: Icon(_more ? Icons.expand_less : Icons.expand_more),
                    label: const Text('قياسات أكثر وصورة تقدّم'),
                  ),
                ),
                if (_more) ...[
                  Row(children: [
                    Expanded(child: _field(_belly, 'البطن')),
                    const SizedBox(width: 10),
                    Expanded(child: _field(_chest, 'الصدر')),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: _field(_hip, 'الورك')),
                    const SizedBox(width: 10),
                    Expanded(child: _field(_arm, 'الذراع')),
                  ]),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _pickPhoto,
                    icon: Icon(_photo == null ? Icons.photo_camera_outlined : Icons.check_circle, color: c.accent),
                    label: Text(_photo == null ? 'صورة تقدّم (تبقى في جهازك فقط)' : 'أُرفقت الصورة'),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(onPressed: _add, child: const Text('حفظ')),
                const SizedBox(height: 8),
                Text('تَوزَّن صباحًا بعد الحمام وقبل الأكل. والخصر عند السرة.', style: context.t.bodySmall),
              ]),
            ),
            if (rows.where((r) => r.photoRef != null && File(r.photoRef!).existsSync()).length >= 1)
              _photosCard(context, rows.where((r) => r.photoRef != null && File(r.photoRef!).existsSync()).toList()),
            if (rows.isNotEmpty)
              SectionCard(
                title: 'كل القراءات',
                child: Column(
                  children: rows.reversed
                      .map((r) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(children: [
                              Expanded(
                                child: Text('${weekdayNamesAr[parseYmd(r.date).weekday]} ${dayMonthAr(parseYmd(r.date))}', style: context.t.bodySmall),
                              ),
                              Text('${r.weightKg.toStringAsFixed(1)} كغ', style: context.t.titleSmall),
                              if (r.waistCm != null)
                                Text('  ·  خصر ${r.waistCm!.toStringAsFixed(0)}', style: context.t.bodySmall),
                              if (r.bellyCm != null)
                                Text('  ·  بطن ${r.bellyCm!.toStringAsFixed(0)}', style: context.t.bodySmall),
                              if (r.photoRef != null) Icon(Icons.photo_outlined, size: 16, color: c.inkMuted),
                              IconButton(
                                icon: Icon(Icons.delete_outline, size: 20, color: c.inkMuted),
                                onPressed: () => widget.db.softDeleteMeasurement(r.id),
                              ),
                            ]),
                          ))
                      .toList(),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _field(TextEditingController c, String label) => TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, suffixText: 'سم'),
      );

  Widget _photosCard(BuildContext context, List<BodyMeasurement> withPhotos) {
    final first = withPhotos.first, last = withPhotos.last;
    Widget pic(BodyMeasurement m, String label) => Expanded(
          child: Column(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(aspectRatio: 3 / 4, child: Image.file(File(m.photoRef!), fit: BoxFit.cover)),
            ),
            const SizedBox(height: 4),
            Text('$label · ${dayMonthAr(parseYmd(m.date))} · ${m.weightKg.toStringAsFixed(1)} كغ',
                style: context.t.bodySmall, textAlign: TextAlign.center),
          ]),
        );
    return SectionCard(
      title: 'قبل وبعد',
      child: Row(children: [
        pic(first, 'البداية'),
        if (withPhotos.length > 1) ...[const SizedBox(width: 10), pic(last, 'الآن')],
      ]),
    );
  }

  Widget _chart(BuildContext context, List<(DateTime, double)> pts, List<(DateTime, double)> avg) {
    final c = context.c;
    final t0 = pts.first.$1;
    double x(DateTime d) => d.difference(t0).inDays.toDouble();
    final all = pts.map((p) => p.$2);
    final minY = all.reduce((a, b) => a < b ? a : b) - 1;
    final maxY = all.reduce((a, b) => a > b ? a : b) + 1;
    return Directionality(
      textDirection: TextDirection.ltr, // الزمن من اليسار لليمين في الرسم
      child: LineChart(LineChartData(
        minY: minY.floorToDouble(),
        maxY: maxY.ceilToDouble(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: c.hairline, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
              sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 34,
                  getTitlesWidget: (v, m) => Text(v.toStringAsFixed(0), style: TextStyle(fontSize: 10, color: c.inkMuted)))),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (v, meta) {
                final d = t0.add(Duration(days: v.round()));
                return Text('${d.day}/${d.month}', style: TextStyle(fontSize: 10, color: c.inkMuted));
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: pts.map((p) => FlSpot(x(p.$1), p.$2)).toList(),
            color: Colors.transparent,
            barWidth: 0,
            dotData: FlDotData(
              show: true,
              getDotPainter: (s, p, b, i) =>
                  FlDotCirclePainter(radius: 3, color: c.inkMuted.withValues(alpha: 0.45), strokeWidth: 0),
            ),
          ),
          LineChartBarData(
            spots: avg.map((p) => FlSpot(x(p.$1), double.parse(p.$2.toStringAsFixed(2)))).toList(),
            color: c.accent,
            barWidth: 3,
            belowBarData: BarAreaData(show: true, color: c.accent.withValues(alpha: 0.08)),
            isCurved: true,
            dotData: const FlDotData(show: false),
          ),
        ],
      )),
    );
  }
}
