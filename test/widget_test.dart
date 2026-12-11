import 'package:flutter_test/flutter_test.dart';
import 'package:homelife/l10n/app_strings.dart';

void main() {
  test('Brand strings resolve', () {
    expect(S.tr('welcome_title'), 'Welcome');
  });
}