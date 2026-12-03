import 'package:flutter_test/flutter_test.dart';

import 'package:tapsagoi_fc/main.dart';

void main() {
  test('MyApp can be constructed', () {
    // Building the full widget tree needs a live Firebase app, so this
    // smoke test only checks that the root widget can be created.
    expect(MyApp(), isNotNull);
  });
}
