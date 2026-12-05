// صوّر أكلك: يقدّر الذكاء الاصطناعي الأصناف والسعرات، وتعدّلها قبل الحفظ.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/food_ai.dart';
import '../data/db.dart';
import '../widgets/food_picker.dart' show mealsAr, guessMeal;
import '../ui/theme.dart';
import '../widgets/common.dart';

class FoodPhotoScreen extends StatefulWidget {
  final AppDb db;
  final String date;
  const FoodPhotoScreen({super.key, required this.db, required this.date});
  @override
  State<FoodPhotoScreen> createState() => _FoodPhotoScreenState();
}

class _FoodPhotoScreenState extends State<FoodPhotoScreen> {
  Uint8List? _img;
  bool _busy = false, _hasKey = false, _checked = false;
  String? _error, _note;
  List<FoodGuess> _items = [];
  final Set<int> _off = {};
  String _meal = guessMeal();

  @override
  void initState() {
    super.initState();
    FoodAi.apiKey(widget.db).then((k) {
      if (mounted) {
        setState(() {
          _hasKey = k != null;
          _checked = true;
        });
      }
    });
  }

  Future<void> _pick(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1024, imageQuality: 75);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      setState(() {
        _img = bytes;
        _items = [];
        _off.clear();
        _error = null;
        _note = null;
      });
      await _analyze();
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذّر أخذ الصورة: $e');
    }
  }

  Future<void> _analyze() async {
    if (_img == null) return;
    setState(() => _busy = true);
    try {
      final r = await FoodAi.analyze(widget.db, _img!);
      setState(() {
        _items = r.items;
        _note = r.note;
        if (r.items.isEmpty) _error = r.note.isEmpty ? 'ما لقيت أكل في الصورة.' : r.note;
      });
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    var n = 0;
    for (final (i, f) in _items.indexed) {
      if (_off.contains(i)) continue;
      await widget.db.addFood(widget.date, '${f.name} (${f.portion}) 📷', 1, f.kcal, f.protein, _meal);
      n++;
    }
    if (mounted) {
      toast(context, 'أضفت $n أصناف لسجل اليوم');
      Navigator.pop(context, true);
    }
  }

  Future<void> _edit(int i) async {
    final f = _items[i];
    final name = TextEditingController(text: f.name);
    final kcal = TextEditingController(text: '${f.kcal}');
    final prot = TextEditingController(text: '${f.protein}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('عدّل الصنف'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
          const SizedBox(height: 10),
          TextField(
              controller: kcal,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'السعرات')),
          const SizedBox(height: 10),
          TextField(
              controller: prot,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'البروتين (غ)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        f.name = name.text.trim().isEmpty ? f.name : name.text.trim();
        f.kcal = int.tryParse(kcal.text) ?? f.kcal;
        f.protein = int.tryParse(prot.text) ?? f.protein;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final on = [for (final (i, f) in _items.indexed) if (!_off.contains(i)) f];
    final kcal = on.fold(0, (a, f) => a + f.kcal);
    final prot = on.fold(0, (a, f) => a + f.protein);
    return Scaffold(
      appBar: AppBar(title: const Text('صوّر أكلك')),
      body: !_checked
          ? const Center(child: CircularProgressIndicator())
          : !_hasKey
              ? KeySetup(db: widget.db, onSaved: () => setState(() => _hasKey = true))
              : Constrained(
                  child: ListView(padding: const EdgeInsets.only(bottom: 120), children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: Stack(fit: StackFit.expand, children: [
                            Container(color: c.card),
                            if (_img != null)
                              Image.memory(_img!, fit: BoxFit.cover)
                            else
                              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(Icons.restaurant_rounded, size: 64, color: c.inkMuted.withValues(alpha: 0.5)),
                                const SizedBox(height: 10),
                                Text('صوّر الصحن من فوق وبإضاءة واضحة', style: context.t.bodyMedium),
                              ]),
                            if (_busy)
                              Container(
                                color: Colors.black.withValues(alpha: 0.45),
                                child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  CircularProgressIndicator(color: Colors.white),
                                  SizedBox(height: 12),
                                  Text('أحسب السعرات...',
                                      style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                                ]),
                              ),
                          ]),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: Row(children: [
                        if (Platform.isAndroid || Platform.isIOS) ...[
                          Expanded(
                            child: BigButton(
                              label: 'صوّر',
                              icon: Icons.photo_camera_rounded,
                              onPressed: _busy ? null : () => _pick(ImageSource.camera),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: BigButton(
                            label: 'من الصور',
                            icon: Icons.photo_library_rounded,
                            secondary: true,
                            onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                          ),
                        ),
                      ]),
                    ),
                    if (_error != null)
                      SectionCard(
                        tone: Tone.peach,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text(_error!),
                          if (_img != null)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(onPressed: _busy ? null : _analyze, child: const Text('حاول مرة ثانية')),
                            ),
                        ]),
                      ),
                    if (_items.isNotEmpty) ...[
                      SectionCard(
                        child: Row(children: [
                          Expanded(
                              child: BigNumber(value: '$kcal', unit: 'سعرة', label: 'التقدير الإجمالي', color: c.ringMove)),
                          Expanded(
                              child: BigNumber(
                                  value: '$prot', unit: 'غ', label: 'بروتين', color: Color.lerp(c.ringExercise, c.ink, 0.25))),
                        ]),
                      ),
                      const GroupLabel('الأصناف'),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                        child: Text('اضغط على الصنف لتعديل رقمه، وشِل العلامة عن اللي ما تبيه.',
                            style: context.t.bodySmall),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Material(
                            color: c.card,
                            child: Column(children: [
                              for (final (i, f) in _items.indexed) ...[
                                if (i > 0) Divider(indent: 64, color: c.hairline),
                                ListTile(
                                  onTap: () => _edit(i),
                                  leading: Checkbox(
                                    value: !_off.contains(i),
                                    shape: const CircleBorder(),
                                    onChanged: (v) => setState(() => v == true ? _off.remove(i) : _off.add(i)),
                                  ),
                                  title: Text(f.name, style: context.t.titleSmall),
                                  subtitle: Text(f.portion),
                                  trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text('${f.kcal}', style: context.t.titleMedium),
                                        Text('${f.protein} غ بروتين', style: context.t.labelSmall),
                                      ]),
                                ),
                              ],
                            ]),
                          ),
                        ),
                      ),
                      const GroupLabel('الوجبة'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final m in mealsAr)
                            ChoiceChip(
                                showCheckmark: false,
                                label: Text(m),
                                selected: _meal == m,
                                onSelected: (_) => setState(() => _meal = m)),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Text(
                          'رقم تقديري من الصورة${_note == null || _note!.isEmpty ? '' : ': $_note'}. '
                          'الزيت والسمن المخفي يغيّر الرقم كثير.',
                          style: context.t.bodySmall,
                        ),
                      ),
                    ],
                  ]),
                ),
      bottomNavigationBar: _items.isEmpty || on.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: BigButton(label: 'أضف لسجل اليوم · $kcal سعرة', icon: Icons.check_rounded, onPressed: _save),
              ),
            ),
    );
  }
}

/// إعداد مفتاح Gemini خطوة بخطوة.
class KeySetup extends StatefulWidget {
  final AppDb db;
  final VoidCallback onSaved;
  const KeySetup({super.key, required this.db, required this.onSaved});
  @override
  State<KeySetup> createState() => _KeySetupState();
}

class _KeySetupState extends State<KeySetup> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    FoodAi.apiKey(widget.db).then((k) => _ctrl.text = k ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget step(int n, String t) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
              child: Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(t, style: context.t.bodyLarge)),
          ]),
        );
    return Constrained(
      child: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
        const ScreenHeader(kicker: 'مرة وحدة فقط', title: 'فعّل تصوير الأكل'),
        SectionCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            step(1, 'افتح موقع Google AI Studio وسجّل بحساب Google.'),
            step(2, 'اضغط Create API key وانسخ المفتاح.'),
            step(3, 'الصقه هنا واضغط حفظ.'),
            const SizedBox(height: 6),
            BigButton(
              label: 'افتح موقع المفتاح',
              icon: Icons.open_in_new_rounded,
              secondary: true,
              onPressed: () => launchUrl(Uri.parse('https://aistudio.google.com/apikey'),
                  mode: LaunchMode.externalApplication),
            ),
          ]),
        ),
        SectionCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: _ctrl,
              textDirection: TextDirection.ltr,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'المفتاح (يبدأ عادة بـ AIza)'),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'حفظ',
              icon: Icons.check_rounded,
              onPressed: () async {
                final k = _ctrl.text.trim();
                if (k.length < 20) return toast(context, 'المفتاح قصير. تأكد إنك نسخته كامل.');
                await widget.db.setSetting(FoodAi.keySetting, k);
                if (context.mounted) toast(context, 'تم حفظ المفتاح على جهازك');
                widget.onSaved();
              },
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
          child: Text(
            'المفتاح يبقى على جهازك فقط ولا يدخل في النسخة الاحتياطية. الطبقة المجانية من Google لها حد يومي، '
            'وقد تستخدم Google الصور المرسلة فيها لتحسين خدماتها، فلا تصوّر شيئًا خاصًا.',
            style: context.t.bodySmall,
          ),
        ),
      ]),
    );
  }
}
