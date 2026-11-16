import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/microsoft/ms_event_id.dart';

void main() {
  test('format adds the ms: prefix', () {
    expect(MsEventId.format('AAMk=='), 'ms:AAMk==');
  });

  test('tryParse returns the raw id', () {
    expect(MsEventId.tryParse('ms:AAMk/x+y='), 'AAMk/x+y=');
  });

  test('tryParse rejects other prefixes, no prefix and an empty raw id', () {
    expect(MsEventId.tryParse('google:cal:ev'), isNull);
    expect(MsEventId.tryParse('apple:ev'), isNull);
    expect(MsEventId.tryParse('AAMk=='), isNull);
    expect(MsEventId.tryParse('ms:'), isNull);
    expect(MsEventId.tryParse(''), isNull);
  });

  test('pathSegment encodes / + = so an id stays one segment', () {
    final segment = MsEventId.pathSegment('AA/bb+cc=');
    expect(segment, 'AA%2Fbb%2Bcc%3D');
    expect(Uri.parse('https://x.test/me/events/$segment').pathSegments, [
      'me',
      'events',
      'AA/bb+cc=',
    ]);
  });
}
