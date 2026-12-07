import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img_pkg;
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../glass.dart';
import '../settings.dart';
import '../treatments.dart';
import '../widgets.dart';

/// The whole client flow on one scrollable screen:
/// photo -> analysis -> zones/treatments -> simulate -> compare.
/// On wide screens the photo sits on the right and the controls on the
/// left (same split as the web app); on phones everything stacks with
/// the photo first.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  ApiClient? _api;
  String _baseUrl = Settings.defaultBaseUrl;

  Uint8List? _photoBytes;
  double _photoAspect = 4 / 3;

  Analysis? _analysis;
  bool _analyzing = false;

  Uint8List? _afterBytes;
  bool _simulating = false;

  int? _selectedZoneId;
  final Map<String, TreatmentChoice> _choices = {};
  final Map<String, TextEditingController> _amountControllers = {};

  String? _error;
  bool? _serverOk;
  bool _checkingServer = false;

  @override
  void initState() {
    super.initState();
    for (final t in allTreatments) {
      _choices[t.id] = TreatmentChoice(selected: false);
      _amountControllers[t.id] = TextEditingController();
    }
    _initSettings();
  }

  @override
  void dispose() {
    for (final c in _amountControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _initSettings() async {
    _baseUrl = await Settings.loadBaseUrl();
    _api = ApiClient(_baseUrl);
    setState(() {});
    await _checkServer();
  }

  Future<void> _checkServer() async {
    if (_api == null) return;
    setState(() => _checkingServer = true);
    try {
      final ok = await _api!.checkHealth();
      if (mounted) setState(() => _serverOk = ok);
    } on ApiError {
      if (mounted) setState(() => _serverOk = false);
    } finally {
      if (mounted) setState(() => _checkingServer = false);
    }
  }

  // ---------- photo ----------

  Uint8List _shrink(Uint8List bytes) {
    final decoded = img_pkg.decodeImage(bytes);
    if (decoded == null) return bytes;
    final img_pkg.Image resized;
    if (decoded.width > 1024 || decoded.height > 1024) {
      resized = decoded.width >= decoded.height
          ? img_pkg.copyResize(decoded, width: 1024)
          : img_pkg.copyResize(decoded, height: 1024);
    } else {
      resized = decoded;
    }
    return Uint8List.fromList(img_pkg.encodeJpg(resized, quality: 85));
  }

  void _setPhoto(Uint8List bytes) {
    final decoded = img_pkg.decodeImage(bytes);
    final aspect = decoded == null || decoded.height == 0
        ? 4 / 3
        : decoded.width / decoded.height;
    setState(() {
      _photoBytes = bytes;
      _photoAspect = aspect;
      _analysis = null;
      _afterBytes = null;
      _selectedZoneId = null;
      _error = null;
      for (final c in _choices.values) {
        c.selected = false;
        c.amount = '';
      }
      for (final c in _amountControllers.values) {
        c.clear();
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 92);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      _setPhoto(_shrink(bytes));
    } on PlatformException catch (e) {
      setState(() => _error = 'دسترسی به ${source == ImageSource.camera ? 'دوربین' : 'گالری'} داده نشد (${e.code}). از تنظیمات گوشی اجازه بدهید.');
    } catch (_) {
      setState(() => _error = 'خواندن عکس ناموفق بود — دوباره تلاش کنید.');
    }
  }

  Future<void> _loadSample() async {
    try {
      final data = await rootBundle.load('assets/images/sample.jpg');
      _setPhoto(_shrink(data.buffer.asUint8List()));
    } catch (_) {
      setState(() => _error = 'بارگذاری عکس نمونه ناموفق بود.');
    }
  }

  // ---------- analysis ----------

  Future<void> _analyze() async {
    final photo = _photoBytes;
    final api = _api;
    if (photo == null || api == null) return;
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      final analysis = await api.analyze(photo);
      if (!mounted) return;
      setState(() {
        _analysis = analysis;
        _afterBytes = null;
        _selectedZoneId = analysis.zones.isNotEmpty ? analysis.zones.first.id : null;
        // Pre-check what the analysis suggests, with its intensity.
        for (final c in _choices.values) {
          c.selected = false;
        }
        for (final s in analysis.treatments) {
          final choice = _choices[s.id];
          if (choice != null) {
            choice.selected = true;
            choice.intensity = s.intensity;
          }
        }
      });
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تحلیل ناموفق بود — دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  // ---------- simulate ----------

  Future<void> _simulate() async {
    final photo = _photoBytes;
    final api = _api;
    if (photo == null || api == null) return;
    final selected = _choices.entries
        .where((e) => e.value.selected)
        .map((e) => e.value.toJson(e.key))
        .toList();
    if (selected.isEmpty) {
      setState(() => _error = 'حداقل یک درمان را انتخاب کنید.');
      return;
    }
    setState(() {
      _simulating = true;
      _error = null;
    });
    try {
      final after = await api.simulate(photo, selected);
      if (!mounted) return;
      setState(() => _afterBytes = after);
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'ساخت عکس «بعد» ناموفق بود — دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _simulating = false);
    }
  }

  // ---------- settings ----------

  Future<void> _openSettings() async {
    final controller = TextEditingController(text: _baseUrl);
    var testResult = '';
    var testing = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'تنظیمات سرور',
                  style: TextStyle(color: ClinicColors.text, fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                const Text(
                  'برنامه‌ی روی کامپیوتر (run.bat) آدرس خودش را دارد. گوشی نمی‌تواند به localhost کامپیوتر وصل شود؛ پس آدرس شبکه‌ی کامپیوتر را اینجا بنویسید و برنامه را با run-lan.bat روی کامپیوتر اجرا کنید.\n\nآی‌پی کامپیوتر را این‌طور پیدا کنید: در کامپیوتر کلید Windows + R را بزنید، بنویسید cmd، بعد بنویسید ipconfig — جلوی IPv4 Address همان عدد است.',
                  style: TextStyle(color: ClinicColors.muted, fontSize: 13, height: 1.8),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  style: const TextStyle(color: ClinicColors.text),
                  decoration: InputDecoration(
                    labelText: 'آدرس سرور',
                    hintText: 'http://192.168.1.5:8000',
                    labelStyle: const TextStyle(color: ClinicColors.muted),
                    hintStyle: const TextStyle(color: ClinicColors.muted),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.06),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: ClinicColors.lavender, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (testResult.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      testResult,
                      style: TextStyle(
                        color: testResult.startsWith('✓') ? Colors.greenAccent : const Color(0xFFFF9D94),
                        fontSize: 13,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: GlassPrimaryButton(
                        label: testing ? 'در حال تست…' : 'تست اتصال',
                        busy: testing,
                        onPressed: testing
                            ? null
                            : () async {
                                setSheet(() {
                                  testing = true;
                                  testResult = '';
                                });
                                final probe = ApiClient(controller.text.trim());
                                try {
                                  final ok = await probe.checkHealth();
                                  setSheet(() {
                                    testResult = ok
                                        ? '✓ وصل شد — سرور جواب می‌دهد.'
                                        : '✗ سرور جواب نداد — آدرس یا اجرای برنامه را چک کنید.';
                                  });
                                } on ApiError catch (e) {
                                  setSheet(() => testResult = '✗ ${e.message}');
                                } finally {
                                  setSheet(() => testing = false);
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlassPrimaryButton(
                        label: 'ذخیره',
                        icon: Icons.check,
                        onPressed: () async {
                          final url = controller.text.trim();
                          await Settings.saveBaseUrl(url);
                          setState(() {
                            _baseUrl = url;
                            _api = ApiClient(url);
                            _serverOk = null;
                          });
                          if (context.mounted) Navigator.of(context).pop();
                          await _checkServer();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    controller.dispose();
  }

  // ---------- layout ----------

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final wide = width > 760;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'تشخیص چهره',
          style: TextStyle(color: ClinicColors.text, fontWeight: FontWeight.w700),
        ),
        actions: [
          _serverBadge(),
          IconButton(
            icon: const Icon(Icons.settings, color: ClinicColors.lavender),
            tooltip: 'تنظیمات سرور',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: GlassBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: wide ? _wideLayout() : _narrowLayout(),
          ),
        ),
      ),
    );
  }

  Widget _serverBadge() {
    final Color dot;
    final String label;
    if (_checkingServer) {
      dot = ClinicColors.muted;
      label = 'در حال بررسی…';
    } else if (_serverOk == true) {
      dot = Colors.greenAccent;
      label = 'متصل';
    } else if (_serverOk == false) {
      dot = const Color(0xFFFF9D94);
      label = 'قطع';
    } else {
      dot = ClinicColors.muted;
      label = 'نامشخص';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dot,
                boxShadow: [
                  BoxShadow(color: dot.withValues(alpha: 0.8), blurRadius: 6),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(color: ClinicColors.text, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wideLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: _photoColumn()),
        const SizedBox(width: 16),
        Expanded(flex: 6, child: _contentColumn()),
      ],
    );
  }

  Widget _narrowLayout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _photoColumn(),
        const SizedBox(height: 16),
        _contentColumn(),
      ],
    );
  }

  Widget _photoColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'عکس را بفرستید؛ کیفیت پوست و پیشنهاد درمان را ببینید. تصمیم نهایی با پزشک است.',
          style: TextStyle(color: ClinicColors.muted, fontSize: 13.5, height: 1.8),
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(12),
          child: _photoBytes == null ? _photoPicker() : _photoWithControls(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          GlassErrorBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
        ],
      ],
    );
  }

  Widget _photoPicker() {
    return Column(
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: const Center(
            child: Icon(Icons.face_retouching_natural, size: 72, color: ClinicColors.lavender),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: GlassOutlineButton(
                label: 'دوربین',
                icon: Icons.camera_alt,
                onPressed: () => _pickImage(ImageSource.camera),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassOutlineButton(
                label: 'گالری',
                icon: Icons.photo_library,
                onPressed: () => _pickImage(ImageSource.gallery),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassOutlineButton(
                label: 'عکس نمونه',
                icon: Icons.person,
                onPressed: _loadSample,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _photoWithControls() {
    final analysis = _analysis;
    return Column(
      children: [
        PhotoWithMarkers(
          imageBytes: _photoBytes!,
          aspectRatio: _photoAspect,
          zones: analysis?.zones ?? const [],
          selectedZoneId: _selectedZoneId,
          onZoneTap: analysis == null ? null : (id) => setState(() => _selectedZoneId = id),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GlassOutlineButton(
                label: 'عکس دیگر',
                icon: Icons.refresh,
                onPressed: () => _pickImage(ImageSource.gallery),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: GlassPrimaryButton(
                label: _analyzing ? 'در حال تحلیل…' : 'شروع تحلیل',
                icon: Icons.analytics_outlined,
                busy: _analyzing,
                onPressed: _analyzing ? null : _analyze,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _contentColumn() {
    final analysis = _analysis;
    if (analysis == null) {
      return const GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle('راهنما'),
            SizedBox(height: 10),
            Text(
              '۱. عکس چهره را از دوربین یا گالری انتخاب کنید (یا عکس نمونه).\n'
              '۲. «شروع تحلیل» را بزنید — ۱۰ ناحیه‌ی صورت، امتیاز Glow و معیارهای پوست می‌آید.\n'
              '۳. درمان‌ها را با شدت و مقدار پزشک انتخاب کنید.\n'
              '۴. «ساخت عکس واقعی بعد» را بزنید و قبل/بعد را مقایسه کنید.',
              style: TextStyle(color: ClinicColors.muted, fontSize: 13.5, height: 2),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _glowCard(analysis),
        const SizedBox(height: 16),
        _metricsCard(analysis),
        const SizedBox(height: 16),
        _zonesCard(analysis),
        if (analysis.doNotTouch.isNotEmpty) ...[
          const SizedBox(height: 16),
          _doNotTouchCard(analysis),
        ],
        const SizedBox(height: 16),
        _treatmentsCard(),
        const SizedBox(height: 16),
        GlassPrimaryButton(
          label: _simulating ? 'در حال ساخت عکس بعد…' : 'ساخت عکس واقعی بعد',
          icon: Icons.auto_fix_high,
          busy: _simulating,
          onPressed: _simulating ? null : _simulate,
        ),
        if (_afterBytes != null) ...[
          const SizedBox(height: 16),
          _compareCard(),
        ],
        const SizedBox(height: 16),
        Text(
          analysis.disclaimer.isNotEmpty
              ? analysis.disclaimer
              : 'پیش‌نمایش تصویری است، نه تضمین نتیجه؛ تصمیم نهایی با پزشک است.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: ClinicColors.muted, fontSize: 12.5, height: 1.8),
        ),
      ],
    );
  }

  Widget _glowCard(Analysis analysis) {
    return GlassCard(
      child: Row(
        children: [
          GlowRing(score: analysis.glowScore),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'امتیاز درخشش پوست',
                      style: TextStyle(color: ClinicColors.text, fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 8),
                    GlassPill(
                      label: analysis.demo ? 'داده‌ی نمایشی' : 'تحلیل واقعی',
                      selected: !analysis.demo,
                      selectedColor: analysis.demo ? null : Colors.greenAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  analysis.overallImpression,
                  style: const TextStyle(color: ClinicColors.muted, fontSize: 13.5, height: 1.8),
                ),
                if (analysis.photoQualityNote != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'کیفیت عکس: ${analysis.photoQualityNote}',
                    style: const TextStyle(color: ClinicColors.muted, fontSize: 12, height: 1.6),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricsCard(Analysis analysis) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('معیارهای پوست'),
          const SizedBox(height: 8),
          for (final m in analysis.metrics) MetricBar(metric: m),
        ],
      ),
    );
  }

  Widget _zonesCard(Analysis analysis) {
    final selected = _selectedZoneId == null
        ? null
        : analysis.zones.where((z) => z.id == _selectedZoneId).firstOrNull;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('ناحیه‌های صورت'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final z in analysis.zones)
                GlassPill(
                  label: '${z.name}  ${z.value}٪',
                  selected: z.id == _selectedZoneId,
                  onTap: () => setState(() => _selectedZoneId = z.id),
                ),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ClinicColors.lavender.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ClinicColors.lavender.withValues(alpha: 0.25)),
              ),
              child: Text(
                '${selected.name}: ${selected.note}',
                style: const TextStyle(color: ClinicColors.text, fontSize: 13.5, height: 1.7),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _doNotTouchCard(Analysis analysis) {
    return GlassCard(
      borderColor: const Color(0xFFFF9D94).withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('دست نزنید'),
          const SizedBox(height: 8),
          for (final line in analysis.doNotTouch)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  ', style: TextStyle(color: Color(0xFFFF9D94), fontSize: 13.5)),
                  Expanded(
                    child: Text(
                      line,
                      style: const TextStyle(color: ClinicColors.text, fontSize: 13.5, height: 1.7),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _treatmentsCard() {
    final analysis = _analysis!;
    final suggestedIds = analysis.treatments.map((t) => t.id).toSet();
    final ordered = [
      ...allTreatments.where((t) => suggestedIds.contains(t.id)),
      ...allTreatments.where((t) => !suggestedIds.contains(t.id)),
    ];
    final selectedCount = _choices.values.where((c) => c.selected).length;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            'درمان‌های پیشنهادی',
            trailing: Text(
              '$selectedCount انتخاب شده',
              style: const TextStyle(color: ClinicColors.lavender, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'مقدار را پزشک وارد می‌کند (سی‌سی برای فیلر، یونیت برای بوتاکس) — هوش مصنوعی مقدار تعیین نمی‌کند.',
            style: TextStyle(color: ClinicColors.muted, fontSize: 12.5, height: 1.7),
          ),
          const SizedBox(height: 8),
          for (final def in ordered) _treatmentRow(def, suggestedIds.contains(def.id)),
        ],
      ),
    );
  }

  Widget _treatmentRow(TreatmentDef def, bool suggested) {
    final choice = _choices[def.id]!;
    final controller = _amountControllers[def.id]!;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: choice.selected
            ? ClinicColors.lavender.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: choice.selected
              ? ClinicColors.lavender.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: choice.selected,
                  activeColor: ClinicColors.lavender,
                  checkColor: ClinicColors.onLavender,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                  onChanged: (v) => setState(() => choice.selected = v ?? false),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  def.name,
                  style: const TextStyle(color: ClinicColors.text, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              if (suggested)
                const GlassPill(label: 'پیشنهاد تحلیل', selected: false),
            ],
          ),
          if (choice.selected) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                for (final level in intensities) ...[
                  GlassPill(
                    label: level,
                    selected: choice.intensity == level,
                    onTap: () => setState(() => choice.intensity = level),
                  ),
                  if (level != intensities.last) const SizedBox(width: 6),
                ],
                const Spacer(),
                if (def.unit.isNotEmpty)
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: controller,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: ClinicColors.text, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'مقدار',
                        suffixText: def.unitFa,
                        labelStyle: const TextStyle(color: ClinicColors.muted, fontSize: 12),
                        suffixStyle: const TextStyle(color: ClinicColors.muted, fontSize: 12),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: ClinicColors.lavender),
                        ),
                      ),
                      onChanged: (v) => choice.amount = v,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _compareCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('قبل / بعد'),
          const SizedBox(height: 12),
          CompareSlider(
            beforeBytes: _photoBytes!,
            afterBytes: _afterBytes!,
            aspectRatio: _photoAspect,
          ),
          const SizedBox(height: 10),
          const Text(
            'پیش‌نمایش تصویری است، نه تضمین نتیجه؛ تصمیم نهایی با پزشک است.',
            textAlign: TextAlign.center,
            style: TextStyle(color: ClinicColors.muted, fontSize: 12.5, height: 1.7),
          ),
        ],
      ),
    );
  }
}
