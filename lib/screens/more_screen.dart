import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/errors.dart';
import '../core/food_ai.dart';
import '../core/reminders.dart';
import '../core/sound.dart';
import '../data/backup.dart';
import '../data/db.dart';
import '../logic/calc.dart';
import '../logic/dates.dart';
import '../sync/lan_sync.dart';
import '../sync/sync_service.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';
import '../widgets/pain_sheet.dart';
import 'food_photo_screen.dart' show KeySetup;
import 'plan_editor_screen.dart';

class MoreScreen extends StatelessWidget {
  final AppDb db;
  const MoreScreen({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserProfileData>(
      stream: db.watchProfile(),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final pr = snap.data!;
        final age = DateTime.now().year - pr.birthYear;
        final b = bmr(weightKg: pr.startWeightKg, heightCm: pr.heightCm, age: age, male: pr.sex == 'male');
        final t = tdee(b, pr.activityFactor);
        final week = planWeek(parseYmd(pr.startDate), DateTime.now());
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const ScreenHeader(kicker: 'بياناتك ومزامنتك ونسختك الاحتياطية', title: 'المزيد'),
            SectionCard(
              title: 'بياناتي وأرقامي',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _kv(context, 'الطول والعمر', '${pr.heightCm.toStringAsFixed(0)} سم · $age سنة'),
                _kv(context, 'وزن البداية', '${pr.startWeightKg.toStringAsFixed(1)} كغ · مؤشر الكتلة ${bmi(pr.startWeightKg, pr.heightCm).toStringAsFixed(1)}'),
                _kv(context, 'الحرق الأساسي / الاحتياج', '~${b.round()} / ~${t.round()} سعرة'),
                _kv(context, 'هدف اليوم', '${pr.goalCalories} سعرة · ${pr.goalProteinG} غ بروتين'),
                _kv(context, 'ميزانية الأسبوع', '${pr.weeklyBudgetKcal} سعرة'),
                _kv(context, 'الحد الأدنى اليومي', '${pr.minDayKcal} سعرة · ${minProteinForWeek(week, pr.minDayProteinG)} غ بروتين'),
                _kv(context, 'بداية الخطة', '${pr.startDate} · الأسبوع $week'),
                const SizedBox(height: 8),
                Text('أرقام تقديرية: الحكم الحقيقي هو اتجاه متوسط وزنك. إن لم يتغير خلال 3 أسابيع فخفّض 150–200 سعرة.',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit),
                  label: const Text('تعديل البيانات والأهداف'),
                  onPressed: () => _editProfile(context, pr),
                ),
              ]),
            ),
            SectionCard(
              title: 'التمرين',
              child: _TrainingPanel(db: db),
            ),
            SectionCard(
              title: 'تصوير الأكل (Gemini)',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                FutureBuilder<String?>(
                  future: FoodAi.apiKey(db),
                  builder: (_, k) => Text(k.data == null
                      ? 'غير مفعّل. يحتاج مفتاحًا مجانيًا من Google مرة وحدة.'
                      : 'مفعّل. المفتاح محفوظ على هذا الجهاز فقط.'),
                ),
                const SizedBox(height: 10),
                BigButton(
                  label: 'إعداد المفتاح',
                  icon: Icons.key_rounded,
                  secondary: true,
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (ctx) => Scaffold(
                      appBar: AppBar(title: const Text('مفتاح Gemini')),
                      body: KeySetup(db: db, onSaved: () => Navigator.pop(ctx)),
                    ),
                  )),
                ),
              ]),
            ),
            SectionCard(
              title: 'التذكيرات',
              child: _RemindersPanel(db: db),
            ),
            SectionCard(
              title: 'ربط الجوال والكمبيوتر',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _LanPanel(db: db),
                FoldCardInline(title: 'متقدم: مزامنة عبر الإنترنت (Supabase)', child: _SyncPanel(db: db)),
              ]),
            ),
            SectionCard(
              title: 'نسخة احتياطية',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('صدّر كل بياناتك في ملف JSON واحد، واسترجعها في أي وقت. الاستيراد يدمج ولا يحذف: يعتمد الأحدث.'),
                const SizedBox(height: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.upload_file),
                  label: const Text('تصدير البيانات (JSON)'),
                  onPressed: () => _export(context),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  icon: const Icon(Icons.download),
                  label: const Text('استيراد نسخة احتياطية'),
                  onPressed: () => _import(context),
                ),
              ]),
            ),
            const FoldCard(
              title: 'تنبيهات السلامة',
              icon: Icons.health_and_safety_outlined,
              tone: Tone.butter,
              child: Text('• هذه الخطة إرشاد عام وليست بديلًا عن الطبيب أو أخصائي التغذية.\n'
                  '• راجع طبيبًا قبل البدء إن كان لديك ضغط أو سكري أو مشكلة قلب أو ربو أو ألم مزمن أو دواء منتظم.\n'
                  '• أوقف التمرين فورًا عند ألم الصدر أو الدوخة الشديدة أو ضيق النفس غير الطبيعي.\n'
                  '• تأكد من تثبيت العقلة قبل كل استخدام، ولا تقفز للنزول.\n'
                  '• لا تجويع ولا حبوب حرق ولا بدل تعرق. نم 7–8 ساعات واشرب 2.5–3 لترات ماء.'),
            ),
            const _ErrorLogCard(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('تمريني · النسخة 0.6.0', textAlign: TextAlign.center, style: context.t.bodySmall),
            ),
          ],
        );
      },
    );
  }

  Widget _kv(BuildContext context, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: Text(k, style: context.t.bodySmall)),
          Expanded(flex: 6, child: Text(v, style: context.t.titleSmall)),
        ]),
      );

  Future<void> _editProfile(BuildContext context, UserProfileData pr) async {
    final f = <String, TextEditingController>{
      'الطول (سم)': TextEditingController(text: pr.heightCm.toStringAsFixed(0)),
      'وزن البداية (كغ)': TextEditingController(text: pr.startWeightKg.toString()),
      'سنة الميلاد': TextEditingController(text: '${pr.birthYear}'),
      'معامل النشاط': TextEditingController(text: '${pr.activityFactor}'),
      'هدف السعرات اليومي': TextEditingController(text: '${pr.goalCalories}'),
      'هدف البروتين (غ)': TextEditingController(text: '${pr.goalProteinG}'),
      'الميزانية الأسبوعية': TextEditingController(text: '${pr.weeklyBudgetKcal}'),
      'الحد الأدنى للسعرات': TextEditingController(text: '${pr.minDayKcal}'),
      'الحد الأدنى للبروتين (غ)': TextEditingController(text: '${pr.minDayProteinG}'),
      'بداية الخطة (YYYY-MM-DD)': TextEditingController(text: pr.startDate),
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('البيانات والأهداف'),
        content: SingleChildScrollView(
          child: Column(
            children: f.entries
                .map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(controller: e.value, decoration: InputDecoration(labelText: e.key)),
                    ))
                .toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) return;
    double? d(String k) => double.tryParse(f[k]!.text.replaceAll(',', '.'));
    int? i(String k) => int.tryParse(f[k]!.text);
    final start = f['بداية الخطة (YYYY-MM-DD)']!.text.trim();
    final validStart = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(start);
    await db.saveProfile(UserProfileCompanion(
      heightCm: Value(d('الطول (سم)') ?? pr.heightCm),
      startWeightKg: Value(d('وزن البداية (كغ)') ?? pr.startWeightKg),
      birthYear: Value(i('سنة الميلاد') ?? pr.birthYear),
      activityFactor: Value(d('معامل النشاط') ?? pr.activityFactor),
      goalCalories: Value(i('هدف السعرات اليومي') ?? pr.goalCalories),
      goalProteinG: Value(i('هدف البروتين (غ)') ?? pr.goalProteinG),
      weeklyBudgetKcal: Value(i('الميزانية الأسبوعية') ?? pr.weeklyBudgetKcal),
      minDayKcal: Value(i('الحد الأدنى للسعرات') ?? pr.minDayKcal),
      minDayProteinG: Value(i('الحد الأدنى للبروتين (غ)') ?? pr.minDayProteinG),
      startDate: Value(validStart ? start : pr.startDate),
    ));
    if (context.mounted) toast(context, 'حُفظت البيانات');
  }

  Future<void> _export(BuildContext context) async {
    final json = await exportJson(db);
    final name = 'gym_backup_${ymd(DateTime.now())}.json';
    if (Platform.isAndroid || Platform.isIOS) {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, name));
      await file.writeAsString(json);
      await Share.shareXFiles([XFile(file.path)], subject: name);
    } else {
      final path = await FilePicker.platform.saveFile(dialogTitle: 'احفظ النسخة الاحتياطية', fileName: name);
      if (path == null) return;
      await File(path).writeAsString(json);
      if (context.mounted) toast(context, 'حُفظ الملف: $path');
    }
  }

  Future<void> _import(BuildContext context) async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (res == null || res.files.isEmpty) return;
    final f = res.files.single;
    final text = f.bytes != null ? utf8.decode(f.bytes!) : await File(f.path!).readAsString();
    try {
      final n = await importJson(db, text);
      if (context.mounted) toast(context, 'تم الاستيراد: $n صف');
    } catch (e) {
      if (context.mounted) toast(context, 'تعذّر الاستيراد: $e');
    }
  }
}

class _SyncPanel extends StatefulWidget {
  final AppDb db;
  const _SyncPanel({required this.db});
  @override
  State<_SyncPanel> createState() => _SyncPanelState();
}

class _SyncPanelState extends State<_SyncPanel> {
  late final SyncService _svc = SyncService(widget.db);
  SyncConfig? _cfg;
  String? _last;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final c = await _svc.loadConfig();
    final l = await _svc.lastSyncText();
    if (mounted) setState(() => (_cfg = c, _last = l));
  }

  Future<void> _configure() async {
    final c = _cfg ?? const SyncConfig('', '', '', '');
    final url = TextEditingController(text: c.url);
    final key = TextEditingController(text: c.anonKey);
    final email = TextEditingController(text: c.email);
    final pass = TextEditingController(text: c.password);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعداد Supabase'),
        content: SingleChildScrollView(
          child: Column(children: [
            TextField(
                controller: url,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'Project URL', hintText: 'https://xxxx.supabase.co')),
            const SizedBox(height: 8),
            TextField(
                controller: key,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'anon public key')),
            const SizedBox(height: 8),
            TextField(
                controller: email,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'البريد')),
            const SizedBox(height: 8),
            TextField(
                controller: pass,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'كلمة المرور')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) return;
    await _svc.saveConfig(SyncConfig(url.text, key.text, email.text, pass.text));
    await _reload();
  }

  Future<void> _sync() async {
    setState(() => _busy = true);
    try {
      final r = await _svc.syncNow();
      if (mounted) toast(context, 'تمت المزامنة: رُفع ${r.pushed} وسُحب ${r.pulled}');
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _cfg?.isComplete ?? false;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(enabled ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
            color: enabled ? context.c.accent : context.c.inkMuted),
        const SizedBox(width: 8),
        Text(enabled ? 'مفعّلة' : 'غير مفعّلة', style: context.t.titleSmall),
      ]),
      const SizedBox(height: 6),
      Text(enabled
          ? 'آخر مزامنة: ${_last ?? 'لم تتم بعد'}'
          : ' التطبيق يعمل كاملًا دون إنترنت، وبياناتك محفوظة على هذا الجهاز. لتفعيل المزامنة تحتاج مشروع Supabase مجانيًا (انظر ملف التعليمات).'),
      const SizedBox(height: 8),
      OutlinedButton.icon(icon: const Icon(Icons.key), label: const Text('إعداد الحساب'), onPressed: _configure),
      const SizedBox(height: 6),
      FilledButton.icon(
        icon: _busy
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.sync),
        label: const Text('زامن الآن'),
        onPressed: enabled && !_busy ? _sync : null,
      ),
    ]);
  }
}


/// إعدادات التمرين: الصوت، تعديل الخطة، الألم.
class _TrainingPanel extends StatefulWidget {
  final AppDb db;
  const _TrainingPanel({required this.db});
  @override
  State<_TrainingPanel> createState() => _TrainingPanelState();
}

class _TrainingPanelState extends State<_TrainingPanel> {
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('أصوات المؤقت'),
        subtitle: const Text('نغمات هادئة عند العد والبداية والنهاية'),
        value: Sound.enabled,
        onChanged: (v) async {
          setState(() => Sound.enabled = v);
          await widget.db.setSetting('sound', v ? 'on' : 'off');
          if (v) Sound.play(Sfx.done);
        },
      ),
      const SizedBox(height: 4),
      OutlinedButton.icon(
        icon: const Icon(Icons.edit_calendar_outlined),
        label: const Text('تعديل خطة التمرين'),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlanEditorScreen(db: widget.db))),
      ),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        icon: const Icon(Icons.healing_outlined),
        label: const Text('عندي ألم: بدّل الحركات مؤقتًا'),
        onPressed: () => showPainSheet(context, widget.db),
      ),
    ]);
  }
}

/// سجل الأخطاء: لتشخيص أي شاشة لا تظهر بشكل صحيح.
class _ErrorLogCard extends StatefulWidget {
  const _ErrorLogCard();
  @override
  State<_ErrorLogCard> createState() => _ErrorLogCardState();
}

class _ErrorLogCardState extends State<_ErrorLogCard> {
  @override
  Widget build(BuildContext context) {
    final n = ErrorLog.entries.length;
    return FoldCard(
      title: n == 0 ? 'سجل الأخطاء · لا شيء' : 'سجل الأخطاء · $n',
      icon: Icons.bug_report_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(n == 0
            ? 'إذا ظهرت شاشة غريبة أو رسالة خطأ، تُحفظ تفاصيلها هنا لترسلها لنا.'
            : 'آخر خطأ:\n${ErrorLog.entries.last.split('\n').take(4).join('\n')}'),
        if (n > 0) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.share_outlined),
            label: const Text('مشاركة السجل'),
            onPressed: () => Share.share(ErrorLog.entries.join('\n---\n')),
          ),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: () async {
              await ErrorLog.clear();
              setState(() {});
            },
            child: const Text('مسح السجل'),
          ),
        ],
      ]),
    );
  }
}


class _RemindersPanel extends StatefulWidget {
  final AppDb db;
  const _RemindersPanel({required this.db});
  @override
  State<_RemindersPanel> createState() => _RemindersPanelState();
}

class _RemindersPanelState extends State<_RemindersPanel> {
  ReminderSettings? _r;

  @override
  void initState() {
    super.initState();
    Reminders.load(widget.db).then((r) {
      if (mounted) setState(() => _r = r);
    });
  }

  Future<void> _save() async {
    final ok = await Reminders.apply(widget.db, _r!);
    if (!mounted) return;
    if (!Reminders.supported) {
      toast(context, 'التذكيرات تعمل على الجوال فقط. حُفظ اختيارك.');
    } else if (!ok) {
      toast(context, 'تعذّر ضبط التذكيرات. شوف سجل الأخطاء.');
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;
    if (r == null) return const SizedBox(height: 40);
    final time = '${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}';
    return Column(children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('وقت التمرين'),
        subtitle: Text('كل يوم الساعة $time'),
        value: r.workout,
        onChanged: (v) {
          r.workout = v;
          _save();
        },
        secondary: IconButton(
          icon: const Icon(Icons.schedule_rounded),
          tooltip: 'غيّر الوقت',
          onPressed: () async {
            final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: r.hour, minute: r.minute));
            if (t != null) {
              r.hour = t.hour;
              r.minute = t.minute;
              _save();
            }
          },
        ),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('شرب الماء'),
        subtitle: const Text('10، 1، 4، 7'),
        value: r.water,
        onChanged: (v) {
          r.water = v;
          _save();
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('مشي بعد الأكل'),
        subtitle: const Text('2:30 الظهر و 9 الليل'),
        value: r.walk,
        onChanged: (v) {
          r.walk = v;
          _save();
        },
      ),
    ]);
  }
}

/// الربط السهل: رمز قصير على نفس الواي فاي.
class _LanPanel extends StatelessWidget {
  final AppDb db;
  const _LanPanel({required this.db});

  Future<void> _host(BuildContext context) async {
    final host = LanHost(db);
    try {
      await host.start();
    } catch (e) {
      if (context.mounted) toast(context, e is LanSyncException ? e.message : 'تعذّر فتح الربط: $e');
      return;
    }
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      isDismissible: true,
      builder: (ctx) => _HostSheet(host: host),
    );
    await host.stop();
  }

  Future<void> _join(BuildContext context) async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اكتب رمز الجهاز الثاني'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.phone,
          style: ctx.t.headlineSmall,
          decoration: const InputDecoration(hintText: '105-4821'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('اربط')),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty || !context.mounted) return;
    toast(context, 'أربط الحين…');
    try {
      final n = await lanJoin(db, code);
      if (context.mounted) toast(context, 'تم الربط ✓ وصلني $n تحديث، والجهاز الثاني أخذ بياناتي.');
    } catch (e) {
      if (context.mounted) toast(context, e is LanSyncException ? e.message : 'تعذّر الربط: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('خلّ الجوال والكمبيوتر على نفس الواي فاي. افتح "اعرض الرمز" في جهاز، واكتب الرمز في الثاني. '
            'كل البيانات تنتقل بالاتجاهين والأحدث يفوز. بدون حسابات ولا إنترنت.'),
        const SizedBox(height: 12),
        BigButton(label: 'اعرض رمز الربط', icon: Icons.qr_code_rounded, onPressed: () => _host(context)),
        const SizedBox(height: 10),
        BigButton(
            label: 'اكتب رمز الجهاز الثاني', icon: Icons.keyboard_rounded, secondary: true, onPressed: () => _join(context)),
        const SizedBox(height: 6),
        Text('نصيحة: اعرض الرمز من الجوال واكتبه في الكمبيوتر. لو ويندوز سألك عن الجدار الناري اختر "سماح".',
            style: context.t.bodySmall),
      ]);
}

class _HostSheet extends StatefulWidget {
  final LanHost host;
  const _HostSheet({required this.host});
  @override
  State<_HostSheet> createState() => _HostSheetState();
}

class _HostSheetState extends State<_HostSheet> {
  int? _got;
  StreamSubscription<int>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.host.onSynced.listen((n) {
      if (mounted) setState(() => _got = n);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_got == null ? 'اكتب هذا الرمز في الجهاز الثاني' : 'تم الربط ✓', style: context.t.titleLarge),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 22),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(24)),
            child: Text(
              _got == null ? widget.host.code : 'وصلني $_got تحديث',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: context.t.displayMedium?.copyWith(color: _got == null ? c.accent : c.ringExercise),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _got == null
                ? 'خلّ هذي الشاشة مفتوحة. عنوان الجهاز: ${widget.host.ip}'
                : 'البيانات صارت نفسها في الجهازين.',
            textAlign: TextAlign.center,
            style: context.t.bodySmall,
          ),
          const SizedBox(height: 16),
          BigButton(label: _got == null ? 'إلغاء' : 'تمام', secondary: _got == null, onPressed: () => Navigator.pop(context)),
        ]),
      ),
    );
  }
}
