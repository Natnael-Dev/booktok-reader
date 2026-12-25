import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_ai/omni_ai.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../core/settings.dart';
import '../core/search_box.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../services/ai.dart';
import '../services/speech.dart';

/// Voice setup for read-aloud. With [play], leads with a "Start listening"
/// button and returns true when the reader should begin.
Future<bool> showListenSheet(BuildContext context, {bool play = true}) async {
  await Ai.ready;
  if (!context.mounted) return false;
  final go = await showSheet<bool>(context, builder: (ctx) => Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), child: ListenPanel(play: play)));
  await Speech.stop(); // silence any preview still playing
  return go ?? false;
}

const _languageNames = <String, String>{
  'en': 'English',
  'am': 'Amharic',
  'om': 'Afaan Oromo',
  'ti': 'Tigrinya',
  'ar': 'Arabic',
  'de': 'German',
  'es': 'Spanish',
  'fr': 'French',
  'hi': 'Hindi',
  'id': 'Indonesian',
  'it': 'Italian',
  'ja': 'Japanese',
  'ko': 'Korean',
  'nl': 'Dutch',
  'pl': 'Polish',
  'pt': 'Portuguese',
  'ru': 'Russian',
  'sw': 'Swahili',
  'tr': 'Turkish',
  'zh': 'Chinese',
};

const _regionNames = <String, String>{
  'AU': 'Australia',
  'CA': 'Canada',
  'ET': 'Ethiopia',
  'GB': 'UK',
  'IE': 'Ireland',
  'IN': 'India',
  'KE': 'Kenya',
  'NG': 'Nigeria',
  'NZ': 'New Zealand',
  'US': 'US',
  'ZA': 'South Africa',
};

/// Readable group name for a voice locale: "en-US" becomes "English (US)".
/// Unknown codes stay readable in upper case, and an empty locale is "Other".
String voiceLanguageLabel(String? locale) {
  final parts = (locale ?? '').trim().split(RegExp('[-_]'));
  final lang = parts.first.toLowerCase();
  if (lang.isEmpty) return 'Other';
  final name = _languageNames[lang] ?? lang.toUpperCase();
  final region = parts.length > 1 ? parts.last.toUpperCase() : '';
  final shown = _regionNames[region] ?? (region.length == 2 ? region : '');
  return shown.isEmpty ? name : '$name ($shown)';
}

class ListenPanel extends StatefulWidget {
  const ListenPanel({super.key, this.play = false});
  final bool play;

  @override
  State<ListenPanel> createState() => _ListenPanelState();
}

class _ListenPanelState extends State<ListenPanel> {
  static const _info = {
    'device': ('Built into your phone · free · offline', ''),
    'addis': ('Amharic, Afaan Oromo & Tigrinya voices', 'https://platform.addisassistant.com'),
    'elevenlabs': ('Lifelike voices in 30+ languages', 'https://elevenlabs.io/app/settings/api-keys'),
  };

  /// Voice lists survive closing the sheet; they are slow to fetch.
  static final Map<String, Future<List<Voice>>> _voices = {};

  final _key = TextEditingController();
  final _search = TextEditingController();
  String? _status;
  String? _previewing;

  String get _engine => Settings.i.ttsEngine;

  Future<List<Voice>> _list(String engine) => _voices[engine] ??= Ai.omni.listVoices(engine).then((v) => v, onError: (Object e) {
        _voices.remove(engine);
        throw e;
      });

  @override
  void dispose() {
    _key.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    final id = _engine;
    final key = _key.text.trim();
    if (key.isEmpty) return;
    setState(() => _status = 'Checking…');
    final problem = await Ai.omni.verifyKey(id, key: key);
    if (problem == null) {
      await Ai.omni.setApiKey(id, key);
      _key.clear();
      _voices.remove(id);
    }
    if (mounted) setState(() => _status = problem == null ? 'Connected' : 'Error: $problem');
  }

  String _sample(Voice v) {
    final lang = (v.language ?? '').split(RegExp('[-_]')).first.toLowerCase();
    return VoicePicker.samples[lang] ?? 'Hello. This is how I will sound reading your book.';
  }

  Future<void> _preview(Voice v) async {
    final was = _previewing;
    await Speech.stop();
    if (was == v.id) return setState(() => _previewing = null);
    setState(() => _previewing = v.id);
    try {
      if (v.provider == 'device') {
        await DeviceSpeech.instance.speak(_sample(v), voice: v.id.isEmpty ? null : v.id, rate: Speech.rate, pitch: Settings.i.ttsPitch);
      } else {
        final url = v.previewUrl ?? (v.provider == 'addis' ? await Ai.omni.addis.voicePreviewUrl(v.id) : null);
        if (url != null && url.isNotEmpty) {
          await AiAudio.instance.playUrl(url, toggle: false, wait: true);
        } else {
          final clip = await Ai.omni.generateSpeech(text: _sample(v), model: Speech.model(v.provider), voice: v.id.isEmpty ? null : v.id, language: v.language);
          if (_previewing == v.id) await AiAudio.instance.play(clip, wait: true, speed: Speech.rate);
        }
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted && _previewing == v.id) setState(() => _previewing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        final ready = Speech.configured(_engine);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('Listen', style: TextStyle(color: t.accentText, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Who reads to you', style: TextStyle(color: t.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          if (widget.play) ...[
            PrimaryButton(
              ready ? 'Start listening' : 'Start with device voice',
              icon: LucideIcons.play,
              expand: true,
              onTap: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 14),
          ],
          for (final e in Speech.engines) _engineRow(context, e),
          if (_engine != 'device') ...[
            const SizedBox(height: 4),
            _keyPanel(context),
          ],
          if (_engine == 'elevenlabs' && ready) ...[
            const SizedBox(height: 12),
            Text('Model', style: TextStyle(color: t.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Segmented<String>(
              values: const ['eleven_flash_v2_5', 'eleven_multilingual_v2', 'eleven_v3'],
              labels: const ['Flash', 'Multilingual', 'v3'],
              value: s.elevenModel,
              onChanged: (v) => s.elevenModel = v,
            ),
          ],
          if (ready) ...[
            const SizedBox(height: 16),
            _voicePicker(context),
          ],
          const SizedBox(height: 10),
          SliderRow(label: 'Speed', value: s.ttsRate, min: .2, max: 1, format: (v) => '${(v * 2).toStringAsFixed(2)}×', onChanged: (v) => s.ttsRate = v),
          if (Speech.engine == 'device')
            SliderRow(label: 'Pitch', value: s.ttsPitch, min: .5, max: 2, format: (v) => v.toStringAsFixed(2), onChanged: (v) => s.ttsPitch = v),
        ]);
      },
    );
  }

  Widget _engineRow(BuildContext context, String e) {
    final t = Tokens.of(context);
    final on = _engine == e;
    final configured = Speech.configured(e);
    return Semantics(
      button: true,
      selected: on,
      label: Speech.name(e),
      child: GestureDetector(
        onTap: () {
          haptic();
          Speech.stop();
          setState(() {
            _status = null;
            _previewing = null;
            _search.clear();
          });
          Settings.i.ttsEngine = e;
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: t.raised, borderRadius: t.br, border: on ? Border.all(color: t.accent, width: 2) : null),
          child: Row(children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: configured ? t.success : t.textTertiary)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(Speech.name(e), style: TextStyle(color: t.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(_info[e]!.$1, style: TextStyle(color: t.textSecondary, fontSize: 13)),
              ]),
            ),
            if (e == 'device') Text('Default', style: TextStyle(color: t.textSecondary, fontSize: 12)),
            if (e != 'device' && !configured)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(LucideIcons.lock, size: 14, color: t.textSecondary),
                const SizedBox(width: 4),
                Text('Needs a key', style: TextStyle(color: t.textSecondary, fontSize: 12)),
              ]),
            if (on) Padding(padding: const EdgeInsets.only(left: 8), child: Icon(LucideIcons.check, size: 18, color: t.accentText)),
          ]),
        ),
      ),
    );
  }

  Widget _keyPanel(BuildContext context) {
    final t = Tokens.of(context);
    final id = _engine;
    final has = Speech.configured(id);
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${Speech.name(id)} key', style: TextStyle(color: t.textPrimary, fontSize: 15, fontWeight: FontWeight.w600))),
          GestureDetector(
            onTap: () => launchUrlString(_info[id]!.$2, mode: LaunchMode.externalApplication),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Get key', style: TextStyle(color: t.accentText, fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(width: 4),
              Icon(LucideIcons.externalLink, size: 14, color: t.accentText),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _key,
              obscureText: true,
              decoration: InputDecoration(hintText: has ? '•••••••• saved. Paste to replace' : 'Paste API key'),
              onSubmitted: (_) => _saveKey(),
            ),
          ),
          const SizedBox(width: 8),
          ToolButton(LucideIcons.check, tooltip: 'Save key', active: true, onTap: _saveKey),
          if (has) ...[
            const SizedBox(width: 8),
            ToolButton(LucideIcons.x, tooltip: 'Remove key', onTap: () async {
              await Ai.omni.setApiKey(id, null);
              _voices.remove(id);
              setState(() => _status = 'Removed');
            }),
          ],
        ]),
        if (_status != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_status!, style: TextStyle(color: _status == 'Connected' ? t.success : t.textSecondary, fontSize: 13))),
        if (!has) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Until a key is added, the device voice reads instead.', style: TextStyle(color: t.textSecondary, fontSize: 12.5))),
      ]),
    );
  }

  Widget _voicePicker(BuildContext context) {
    final t = Tokens.of(context);
    final engine = _engine;
    final chosen = Settings.i.ttsVoice(engine);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Text('Voice', style: TextStyle(color: t.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
        const Spacer(),
        Flexible(child: Text(chosen.name.isEmpty ? 'Default' : chosen.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textPrimary, fontSize: 13))),
      ]),
      const SizedBox(height: 8),
      SearchBox(
        historyKey: 'voices',
        controller: _search,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(hintText: 'Search by name, language, accent…', prefixIcon: Icon(LucideIcons.search, size: 18)),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 290,
        child: FutureBuilder<List<Voice>>(
          future: _list(engine),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${snap.error}', textAlign: TextAlign.center, style: TextStyle(color: t.textSecondary, fontSize: 12.5)),
                    const SizedBox(height: 10),
                    ToolButton(LucideIcons.refreshCw, tooltip: 'Retry', size: 44, onTap: () => setState(() => _voices.remove(engine))),
                  ]),
                ),
              );
            }
            if (!snap.hasData) return const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 1.5)));
            final q = _search.text.toLowerCase();
            final matches = snap.data!.where((v) => q.isEmpty || '${v.name} ${v.traits} ${v.language ?? ''}'.toLowerCase().contains(q)).toList();
            // The default voice leads, then voices grouped by language.
            final groups = <String, List<Voice>>{};
            for (final v in matches) {
              groups.putIfAbsent(voiceLanguageLabel(v.language), () => []).add(v);
            }
            final headers = groups.keys.toList()..sort();
            final rows = <Object>[
              if (q.isEmpty) Voice(id: '', name: 'Default', provider: engine, description: engine == 'device' ? 'Your phone\'s chosen voice' : 'The provider\'s standard voice'),
              for (final h in headers) ...[h, ...groups[h]!],
            ];
            if (rows.isEmpty) return const Center(child: Text('No voices match', style: TextStyle(fontSize: 13)));
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final item = rows[i];
                if (item is String) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                    child: Text(item, style: TextStyle(color: t.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
                  );
                }
                return _voiceRow(context, item as Voice, chosen.id, engine);
              },
            );
          },
        ),
      ),
    ]);
  }

  Widget _voiceRow(BuildContext context, Voice v, String chosenId, String engine) {
    final t = Tokens.of(context);
    final on = v.id == chosenId;
    final playing = _previewing == v.id;
    final sub = [v.traits, if (v.traits.isEmpty) v.description ?? ''].where((x) => x.isNotEmpty).join(' · ');
    return Semantics(
      button: true,
      selected: on,
      label: v.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          haptic();
          Settings.i.setTtsVoice(engine, id: v.id, name: v.id.isEmpty ? '' : v.name, lang: v.language ?? '');
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(v.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textPrimary, fontSize: 16, fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
                  if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textSecondary, fontSize: 13)),
                ]),
              ),
            ),
            if (on) Icon(LucideIcons.check, size: 18, color: t.accentText),
            IconButton(
              tooltip: playing ? 'Stop preview' : 'Preview voice',
              onPressed: () => _preview(v),
              icon: Icon(playing ? LucideIcons.x : LucideIcons.play, size: 18, color: playing ? t.accentText : t.textSecondary),
            ),
          ]),
        ),
      ),
    );
  }
}
