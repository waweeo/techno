import 'package:acidease/data/models.dart';
import 'package:acidease/data/repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Repo repo;
  setUp(() async => repo = await Repo.open(path: inMemoryDatabasePath));

  test('addEntry round-trips every field', () async {
    final at = DateTime(2026, 11, 30, 19, 30);
    final id = await repo.addEntry(
      Entry(
        kind: EntryKind.meal,
        at: at,
        label: 'Fried chicken, Rice',
        level: 2,
        extra: {
          'mealType': 'Dinner',
          'portion': 1,
          'foods': ['Fried chicken', 'Rice'],
        },
      ),
    );
    final list = await repo.entries();
    expect(list, hasLength(1));
    final e = list.single;
    expect(e.id, id);
    expect(e.kind, EntryKind.meal);
    expect(e.at, at);
    expect(e.label, 'Fried chicken, Rice');
    expect(e.level, 2);
    expect(e.extra['foods'], ['Fried chicken', 'Rice']);
    expect(e.extra['portion'], 1);
  });

  test('chat and settings round-trip', () async {
    await repo.addChat(ChatMsg(fromUser: true, text: 'hi', at: DateTime(2026, 12, 1, 10)));
    final s = await repo.settings();
    expect(s.onboarded, isFalse);
    expect(s.bedtimeMinutes, 23 * 60);
    await repo.saveSettings(s.copyWith(name: 'Ana', onboarded: true, customFoods: ['Lugaw']));
    final s2 = await repo.settings();
    expect(s2.name, 'Ana');
    expect(s2.onboarded, isTrue);
    expect(s2.customFoods, ['Lugaw']);
    expect((await repo.chat()).single.text, 'hi');
  });

  test('wipe clears entries, chat and resets settings', () async {
    await repo.addEntry(Entry(kind: EntryKind.stress, at: DateTime(2026, 12, 1), label: 'Stress', level: 3));
    await repo.addChat(ChatMsg(fromUser: false, text: 'x', at: DateTime(2026, 12, 1)));
    await repo.saveSettings((await repo.settings()).copyWith(name: 'Ana', onboarded: true));
    await repo.wipe();
    expect(await repo.entries(), isEmpty);
    expect(await repo.chat(), isEmpty);
    expect((await repo.settings()).onboarded, isFalse);
    expect((await repo.settings()).name, '');
  });

  test('deleteEntry removes one entry', () async {
    final id = await repo.addEntry(
      Entry(kind: EntryKind.sleep, at: DateTime(2026, 12, 1), label: 'Sleep', extra: {'hours': 5.5}),
    );
    await repo.deleteEntry(id);
    expect(await repo.entries(), isEmpty);
  });
}
