import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences_platform_interface/'
    'in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/'
    'shared_preferences_async_platform_interface.dart';

import 'package:taival/features/events/data/'
    'local_event_repository.dart';
import 'package:taival/features/events/data/'
    'shared_preferences_event_storage.dart';
import 'package:taival/features/events/models/'
    'calendar_event.dart';
import 'package:taival/features/events/models/'
    'event_category.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Jokainen testi saa tyhjän ja erillisen
    // muistissa toimivan preferences-tallennuksen.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('SharedPreferencesEventStorage', () {
    test('returns null when no data exists', () async {
      final storage = SharedPreferencesEventStorage();

      expect(await storage.read(), isNull);
    });

    test('writes and reads JSON data', () async {
      final storage = SharedPreferencesEventStorage();

      const json = '{"events":[]}';

      await storage.write(json);

      expect(await storage.read(), json);
    });

    test('persists events between repository instances', () async {
      final firstRepository = LocalEventRepository(
        storage: SharedPreferencesEventStorage(),
      );

      final original = CalendarEvent(
        id: 'shared-test-001',
        title: 'Yhteinen tapaaminen',
        description: 'Tallennustesti',
        start: DateTime(2026, 12, 15, 17),
        end: DateTime(2026, 12, 15, 19),
        category: EventCategory.shared,
      );

      await firstRepository.addEvent(original);

      // Luodaan sekä adapteri että repository uudelleen.
      final secondRepository = LocalEventRepository(
        storage: SharedPreferencesEventStorage(),
      );

      final restored = await secondRepository.getEventById(original.id);

      expect(restored, isNotNull);
      expect(restored!.title, original.title);
      expect(restored.description, original.description);
      expect(restored.start, original.start);
      expect(restored.end, original.end);
      expect(restored.category, original.category);
    });
  });
}
