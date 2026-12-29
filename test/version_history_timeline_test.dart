import 'package:design_maker/screens/editor/version_history_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatVersionRelativeTime handles singular and plural units', () {
    final now = DateTime(2026, 12, 29, 9, 30);

    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(seconds: 20)),
        now: now,
      ),
      'Just now',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(minutes: 1)),
        now: now,
      ),
      '1 minute ago',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(minutes: 12)),
        now: now,
      ),
      '12 minutes ago',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(hours: 1)),
        now: now,
      ),
      '1 hour ago',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(hours: 5)),
        now: now,
      ),
      '5 hours ago',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(days: 1)),
        now: now,
      ),
      'Yesterday',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(days: 4)),
        now: now,
      ),
      '4 days ago',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(days: 7)),
        now: now,
      ),
      '1 week ago',
    );
    expect(
      formatVersionRelativeTime(
        now.subtract(const Duration(days: 21)),
        now: now,
      ),
      '3 weeks ago',
    );
  });
}
