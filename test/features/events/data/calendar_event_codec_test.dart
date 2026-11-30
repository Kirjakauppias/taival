import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/events/data/calendar_event_codec.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

void main() {
  group('CalendarEventCodec', () {
    test('preserves all fields of an overnight event', () {
      final original = CalendarEvent(
        id: 'work-001',
        title: 'Yövuoro',
        description: 'Työvuoro yöaikaan',
        start: DateTime(2026, 12, 11, 22),
        end: DateTime(2026, 12, 12, 2),
        category: EventCategory.workShift,
      );

      // Muunnetaan tapahtuma oikeaksi JSON-merkkijonoksi.
      final jsonString = jsonEncode(CalendarEventCodec.toJson(original));

      // Luetaan JSON takaisin Map-rakenteeksi.
      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;

      // Palautetaan tapahtuma CalendarEvent-olioksi.
      final restored = CalendarEventCodec.fromJson(jsonMap);

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.description, original.description);
      expect(restored.start, original.start);
      expect(restored.end, original.end);
      expect(restored.category, original.category);
      expect(restored.isAllDay, original.isAllDay);
    });

    test('preserves a multi-day all-day event', () {
      final original = CalendarEvent(
        id: 'shared-002',
        title: 'Yhteinen matka',
        start: DateTime(2026, 12, 10),
        end: DateTime(2026, 12, 13),
        category: EventCategory.shared,
        isAllDay: true,
      );

      final restored = CalendarEventCodec.fromJson(
        jsonDecode(jsonEncode(CalendarEventCodec.toJson(original)))
            as Map<String, dynamic>,
      );

      expect(restored.start, original.start);
      expect(restored.end, original.end);
      expect(restored.category, EventCategory.shared);
      expect(restored.isAllDay, isTrue);
      expect(restored.description, isNull);
    });

    test('rejects an unknown event category', () {
      final event = CalendarEvent(
        id: 'personal-001',
        title: 'Harrastus',
        start: DateTime(2026, 12, 1, 18),
        end: DateTime(2026, 12, 1, 19),
        category: EventCategory.personalA,
      );

      final json = CalendarEventCodec.toJson(event);
      json['category'] = 'unknownCategory';

      expect(() => CalendarEventCodec.fromJson(json), throwsArgumentError);
    });

    test('rejects an invalid event time range', () {
      final event = CalendarEvent(
        id: 'personal-002',
        title: 'Tapaaminen',
        start: DateTime(2026, 12, 5, 12),
        end: DateTime(2026, 12, 5, 13),
        category: EventCategory.personalB,
      );

      final json = CalendarEventCodec.toJson(event);

      // Virheellinen päättymisaika on sama kuin alkamisaika.
      json['end'] = json['start'];

      expect(() => CalendarEventCodec.fromJson(json), throwsArgumentError);
    });
  });
}
