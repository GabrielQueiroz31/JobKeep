import 'package:flutter_test/flutter_test.dart';
import 'package:jobkeep/services/compatibility.dart';

void main() {
  test('perfil que atende aos requisitos recebe alta compatibilidade', () {
    final score = compatibilityScore(
      {
        'skills': ['React', 'TypeScript'],
      },
      {'requirements': 'React, TypeScript'},
    );

    expect(score, 88);
  });

  test('habilidades parciais reduzem a compatibilidade proporcionalmente', () {
    final score = compatibilityScore(
      {
        'skills': ['React'],
      },
      {'requirements': 'React, TypeScript'},
    );

    expect(score, 70);
  });
}
