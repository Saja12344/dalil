import 'package:flutter_test/flutter_test.dart';
import 'package:nazlah/data/models.dart';
import 'package:nazlah/design/tokens.dart';

void main() {
  test('line ids map to official colours', () {
    expect(LineColor.fromId('yellow').number, 4);
    expect(LineColor.fromId('unknown'), LineColor.blue);
  });

  test('walk minutes use 80 m per minute with a 1-minute floor', () {
    expect(Walk.minutes(10), 1);
    expect(Walk.minutes(800), 10);
  });
}
