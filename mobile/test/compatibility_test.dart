import 'package:flutter_test/flutter_test.dart';
import 'package:jobkeep/services/compatibility.dart';

void main() {
  test('habilidades completas recebem pontuação integral no critério', () {
    final score = compatibilityScore(
      {
        'skills': ['React', 'TypeScript'],
      },
      {'requirements': 'React, TypeScript'},
    );

    expect(score, 35);
  });

  test('habilidades parciais reduzem a compatibilidade proporcionalmente', () {
    final score = compatibilityScore(
      {
        'skills': ['React'],
      },
      {'requirements': 'React, TypeScript'},
    );

    expect(score, 18);
  });

  test('habilidades equivalentes reconhecidas pela IA contam no app', () {
    final score = compatibilityScore(
      const {'skills': <String>[]},
      {
        'id': 'job-1',
        'requirements': 'Montagem de computadores',
        'semanticAssessment': {
          'matchedSkills': ['Montagem de computadores'],
        },
      },
    );

    expect(score, 35);
  });

  test('habilidades ignoram acentos e evitam coincidências por substring', () {
    final score = compatibilityScore(
      {
        'skills': ['Analise de Dados', 'TypeScript'],
      },
      {'requirements': 'Análise de Dados, JavaScript'},
    );

    expect(score, 18);
  });

  test('a cobertura só inclui critérios que podem ser avaliados', () {
    final coverage = compatibilityCoverage(
      {
        'skills': ['React'],
      },
      {'requirements': 'React, TypeScript'},
    );

    expect(coverage, 35);
  });

  test('perfil quase vazio nÃ£o recebe compatibilidade perfeita sÃ³ pela modalidade', () {
    final candidate = {'workMode': 'Presencial'};
    final job = {
      'requirements': '',
      'experienceYears': 0,
      'level': 'EstÃ¡gio',
      'education': '',
      'mode': 'Presencial',
      'area': '',
      'location': '',
    };

    expect(compatibilityScore(candidate, job), 10);
    expect(compatibilityCoverage(candidate, job), 10);
  });

  test('perfil atinge o mínimo de interesse pelos dez campos preenchidos', () {
    final completion = profileCompletion({
      'name': 'Ana',
      'title': 'Designer',
      'location': 'São Paulo',
      'phone': '11999999999',
      'bio': 'Designer de produto',
      'skills': ['Figma'],
      'experiences': [
        {'role': 'Designer'},
      ],
      'educationItems': [
        {'course': 'Design'},
      ],
      'workMode': 'Remoto',
      'salaryMin': 5000,
      'salaryMax': 8000,
    });

    expect(completion, 100);
    expect(minimumInterestCompatibilityScore, 50);
  });

  test('perfil empresarial lista pendências e calcula cada item em 10%', () {
    final company = {
      'name': 'James',
      'email': 'james@starwayne.com.br',
      'companyName': 'StarWayne',
      'companyLogoUrl': 'data:image/png;base64,logo',
      'industry': 'Tecnologia',
      'location': 'Americana, SP',
      'bio': 'Empresa de manutenção de computadores',
      'website': 'starwayne.com.br',
      'phone': '19999999999',
      'size': '1-10 colaboradores',
    };

    expect(companyProfileCompletion(company), 100);
    expect(missingCompanyProfileFields(company), isEmpty);

    company.remove('size');
    expect(companyProfileCompletion(company), 90);
    expect(missingCompanyProfileFields(company), ['tamanho da equipe']);
  });

  test(
    'faixa salarial parcialmente sobreposta recebe pontuação proporcional',
    () {
      final score = compatibilityScore(
        {'salaryMin': 4000, 'salaryMax': 6000, 'workMode': 'Indiferente'},
        {'salaryMin': 3000, 'salaryMax': 5000, 'mode': 'Remoto'},
      );

      expect(score, 18);
    },
  );

  test('informações ausentes não entram na nota, como no site', () {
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

    expect(score, 0);
  });

  test('pretensões salariais antigas em texto continuam compatíveis', () {
    final score = compatibilityScore(
      {'salary': 'R\$ 4.000 - 6.000', 'workMode': 'Indiferente'},
      {'salary': 'R\$ 3.000 - 5.000', 'mode': 'Remoto'},
    );

    expect(score, 18);
  });

  test(
    'o app usa os mesmos pesos de compatibilidade previstos no servidor',
    () {
      final score = compatibilityScore(
        {
          'skills': ['React'],
          'experience': '2 anos',
          'education': 'Design',
          'salaryMin': 4000,
          'salaryMax': 6000,
          'workMode': 'Remoto',
          'preferredAreas': ['Design'],
        },
        {
          'requirements': 'React, TypeScript',
          'experienceYears': 4,
          'education': 'Design',
          'salaryMin': 3000,
          'salaryMax': 5000,
          'mode': 'Remoto',
          'area': 'Design',
        },
      );

      expect(score, 63);
    },
  );
  test('detalhamento de compatibilidade retorna peso e nota por critério', () {
    final factors = compatibilityFactors(
      {
        'skills': ['React'],
        'experience': '2 anos',
        'education': 'Design',
        'salaryMin': 4000,
        'salaryMax': 6000,
        'workMode': 'Remoto',
        'preferredAreas': ['Design'],
      },
      {
        'requirements': 'React, TypeScript',
        'experienceYears': 4,
        'education': 'Design',
        'salaryMin': 3000,
        'salaryMax': 5000,
        'mode': 'Remoto',
        'area': 'Design',
      },
    );

    expect(factors.map((factor) => factor.weight).toList(), [
      35,
      25,
      15,
      15,
      10,
    ]);
    expect(factors.every((factor) => factor.score != null), isTrue);
  });
}
