import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/core/utils/text_utils.dart';

void main() {
  test('normalize retire accents et casse', () {
    expect(TextUtils.normalize('Développé'), 'developpe');
    expect(TextUtils.normalize('  ÉLÉVATIONS '), 'elevations');
    expect(TextUtils.normalize('Œuf'), 'oeuf');
  });
}
