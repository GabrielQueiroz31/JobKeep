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

  test(
    'faixa salarial parcialmente sobreposta recebe pontuação proporcional',
    () {
      final score = compatibilityScore(
        {'salaryMin': 4000, 'salaryMax': 6000, 'workMode': 'Indiferente'},
        {'salaryMin': 3000, 'salaryMax': 5000, 'mode': 'Remoto'},
      );

      expect(score, 93);
    },
  );

  test('informações ausentes contam como neutras, como no site', () {
    final score = compatibilityScore(const {}, {
      'requirements': 'React',
      'experienceYears': 3,
      'education': 'Design',
      'salaryMin': 4000,
      'salaryMax': 6000,
      'mode': 'Presencial',
      'area': 'Design',
      'location': 'São Paulo',
    });

    expect(score, 50);
  });

  test('pretensões salariais antigas em texto continuam compatíveis', () {
    final score = compatibilityScore(
      {'salary': 'R\$ 4.000 - 6.000', 'workMode': 'Indiferente'},
      {'salary': 'R\$ 3.000 - 5.000', 'mode': 'Remoto'},
    );

    expect(score, 93);
  });
}
