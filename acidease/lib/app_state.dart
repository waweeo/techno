import 'package:flutter/foundation.dart';

import 'data/models.dart';
import 'data/repo.dart';
import 'logic/lito.dart';
import 'logic/red_flags.dart';

/// Single source of truth for the UI. Loads from SQLite once, keeps everything in memory, writes through on change.
class AppState extends ChangeNotifier {
  final Repo repo;

  /// Injectable clock (tests / demos).
  final DateTime Function() clock;
  AppState(this.repo, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  List<Entry> entries = [];
  List<ChatMsg> chat = [];
  Settings settings = const Settings();
  LitoState lito = const LitoState();
  bool loaded = false;

  /// Callback used by the reminder service; set in main().
  void Function(Settings s)? onSettingsChanged;

  DateTime get now => clock();

  Future<void> load() async {
    entries = await repo.entries();
    chat = await repo.chat();
    settings = await repo.settings();
    loaded = true;
    notifyListeners();
  }

  Future<void> add(Entry e) async {
    final id = await repo.addEntry(e);
    entries = [...entries, Entry(id: id, kind: e.kind, at: e.at, label: e.label, level: e.level, extra: e.extra)]
      ..sort((a, b) => a.at.compareTo(b.at));
    notifyListeners();
  }

  Future<void> remove(Entry e) async {
    if (e.id != null) await repo.deleteEntry(e.id!);
    entries = entries.where((x) => x.id != e.id).toList();
    notifyListeners();
  }

  Future<void> updateSettings(Settings s) async {
    settings = s;
    await repo.saveSettings(s);
    onSettingsChanged?.call(s);
    notifyListeners();
  }

  Future<void> _addChat(ChatMsg m) async {
    await repo.addChat(m);
    chat = [...chat, m];
  }

  /// Sends a message to Lito. Returns the red flags found (empty when the conversation continues normally).
  Future<List<RedFlagHit>> sendChat(String text) async {
    final t = text.trim();
    if (t.isEmpty) return const [];
    await _addChat(ChatMsg(fromUser: true, text: t, at: now));
    final r = litoRespond(t, lito, entries, now);
    lito = r.next;
    if (r.flagAnswers.isNotEmpty || r.summary != null) {
      var s = settings.copyWith(flagAnswers: {...settings.flagAnswers, ...r.flagAnswers});
      settings = s;
      await repo.saveSettings(s);
    }
    if (r.summary != null) pendingSummary = r.summary;
    if (r.flags.isNotEmpty) {
      await _addChat(
        ChatMsg(
          fromUser: false,
          text:
              "That sounds like a warning sign, so I can't give tips for it. Please see a doctor. "
              '${r.flags.map((f) => f.reason).join(' ')}',
          at: now,
        ),
      );
    } else {
      await _addChat(ChatMsg(fromUser: false, text: r.text ?? '', card: r.card?.toJson(), at: now));
    }
    notifyListeners();
    return r.flags;
  }

  /// The user's last symptom description from chat, used by "Track …".
  String? pendingSummary;

  /// "Track (symptom)": adds it to the symptom list and logs it with the user's own words.
  Future<void> trackSymptom(String symptom) async {
    final name = symptom[0].toUpperCase() + symptom.substring(1);
    if (!settings.customSymptoms.contains(name) && !builtInSymptoms.contains(name)) {
      await updateSettings(settings.copyWith(customSymptoms: [...settings.customSymptoms, name]));
    }
    await add(
      Entry(
        kind: EntryKind.symptom,
        at: now,
        label: name,
        level: 1,
        extra: {'antacid': false, 'ownWords': pendingSummary ?? name},
      ),
    );
  }

  Future<void> wipeAll() async {
    await repo.wipe();
    entries = [];
    chat = [];
    lito = const LitoState();
    pendingSummary = null;
    settings = const Settings();
    onSettingsChanged?.call(settings);
    notifyListeners();
  }
}

const builtInSymptoms = ['Heartburn', 'Sour taste', 'Regurgitation', 'Throat tightness', 'Chest discomfort', 'Cough'];
