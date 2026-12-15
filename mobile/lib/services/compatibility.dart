import 'dart:convert';

import '../models.dart';

class CompatibilityFactorScore {
  const CompatibilityFactorScore(this.label, this.score, this.weight);

  final String label;
  final int? score;
  final int weight;
}

List<CompatibilityFactorScore> compatibilityFactors(
  JsonMap candidate,
  JsonMap job,
) {
  final assessment = job['semanticAssessment'] is Map
      ? Map<String, dynamic>.from(job['semanticAssessment'] as Map)
      : (candidate['semanticAssessments'] is Map &&
                (candidate['semanticAssessments'] as Map)[job['id']] is Map
            ? Map<String, dynamic>.from(
                (candidate['semanticAssessments'] as Map)[job['id']] as Map,
              )
            : <String, dynamic>{});
  final semanticSkills = (assessment['matchedSkills'] is List
      ? (assessment['matchedSkills'] as List).whereType<String>().toSet()
      : <String>{});
  final requiredSkills = _stringList(job['requirements']);
  final candidateSkills = _stringList(candidate['skills']);
  final skillScore = requiredSkills.isEmpty
      ? 100
      : candidateSkills.isEmpty && semanticSkills.isEmpty
      ? null
      : (requiredSkills
                    .where(
                      (required) =>
                          candidateSkills.any(
                            (skill) => _skillMatches(required, skill),
                          ) ||
                          semanticSkills.contains(required),
                    )
                    .length *
                100 /
                requiredSkills.length)
            .round();

  final levelYears = <String, double>{
    'estágio': 0,
    'estagio': 0,
    'júnior': 1,
    'junior': 1,
    'pleno': 3,
    'sênior': 5,
    'senior': 5,
    'especialista': 7,
  };
  final targetYears =
      _number(job['experienceYears']) ??
      levelYears[stringValue(job['level']).toLowerCase()] ??
      0;
  final candidateYears = _experienceYears(candidate);
  final durationScore = targetYears == 0
      ? 100
      : candidateYears == null
      ? null
      : (candidateYears / targetYears * 100).round().clamp(0, 100);
  final relevance = intValue(assessment['experienceRelevance']);
  final experienceScore =
      durationScore == null || relevance == null || targetYears == 0
      ? durationScore
      : (durationScore * .7 + relevance * .3).round();

  final educationRequirement = stringValue(
    job['education'],
  ).trim().toLowerCase();
  final educationText = [
    stringValue(candidate['education']),
    ..._objectList(candidate['educationItems']).map(
      (item) => '${stringValue(item['course'])} ${stringValue(item['level'])}',
    ),
  ].join(' ').toLowerCase();
  final educationScore = educationRequirement.isEmpty
      ? 100
      : educationText.trim().isEmpty
      ? null
      : educationRequirement
            .split(RegExp(r'[,/ ]+'))
            .where((word) => word.length > 3)
            .any(educationText.contains)
      ? 100
      : 0;

  final salaryScore = _salaryScore(candidate, job);
  final preferenceScores = <int>[];
  final preferredMode = stringValue(candidate['workMode']).toLowerCase();
  if (preferredMode.isNotEmpty) {
    preferenceScores.add(
      preferredMode == 'indiferente' ||
              preferredMode == stringValue(job['mode']).toLowerCase()
          ? 100
          : 0,
    );
  }
  final preferredAreas = _stringList(candidate['preferredAreas']);
  if (preferredAreas.isNotEmpty) {
    final area = stringValue(job['area']).toLowerCase();
    preferenceScores.add(
      preferredAreas.any((value) {
            final preferred = value.toLowerCase();
            return area.contains(preferred) || preferred.contains(area);
          })
          ? 100
          : 0,
    );
  }
  final candidateLocation = stringValue(candidate['location']).toLowerCase();
  final jobLocation = stringValue(job['location']).toLowerCase();
  final isRemote = stringValue(job['mode']).toLowerCase() == 'remoto';
  if (candidateLocation.isNotEmpty && jobLocation.isNotEmpty && !isRemote) {
    preferenceScores.add(
      candidateLocation.contains(jobLocation) ||
              jobLocation.contains(candidateLocation)
          ? 100
          : 0,
    );
  }
  final preferenceScore = preferenceScores.isEmpty
      ? null
      : (preferenceScores.reduce((a, b) => a + b) / preferenceScores.length)
            .round();

  return [
    CompatibilityFactorScore('Habilidades e competências', skillScore, 35),
    CompatibilityFactorScore('Experiência profissional', experienceScore, 25),
    CompatibilityFactorScore('Formação acadêmica', educationScore, 15),
    CompatibilityFactorScore('Compatibilidade salarial', salaryScore, 15),
    CompatibilityFactorScore('Preferências de trabalho', preferenceScore, 10),
  ];
}

int compatibilityScore(JsonMap candidate, JsonMap job) {
  final factors = compatibilityFactors(candidate, job);
  final coverage = factors
      .where((factor) => factor.score != null)
      .fold<int>(0, (sum, factor) => sum + factor.weight);
  if (coverage == 0) return 0;
  return (factors.fold<double>(
            0,
            (sum, factor) => sum + (factor.score ?? 0) * factor.weight / 100,
          ) /
          (coverage / 100))
      .round();
}

int compatibilityCoverage(JsonMap candidate, JsonMap job) {
  final hasRequirements = _stringList(job['requirements']).isNotEmpty;
  final hasSkills = _stringList(candidate['skills']).isNotEmpty;
  final hasExperience =
      stringValue(candidate['experience']).trim().isNotEmpty ||
      _objectList(candidate['experiences']).isNotEmpty;
  final hasTargetExperience =
      _number(job['experienceYears']) != null ||
      stringValue(job['level']).trim().isNotEmpty;
  final hasEducationRequirement = stringValue(
    job['education'],
  ).trim().isNotEmpty;
  final hasEducation =
      stringValue(candidate['education']).trim().isNotEmpty ||
      _objectList(candidate['educationItems']).isNotEmpty;
  final hasSalary =
      (_number(candidate['salaryMin']) ??
              _legacySalaryRange(candidate['salary']).min) !=
          null &&
      (_number(candidate['salaryMax']) ??
              _legacySalaryRange(candidate['salary']).max) !=
          null &&
      (_number(job['salaryMin']) ?? _legacySalaryRange(job['salary']).min) !=
          null &&
      (_number(job['salaryMax']) ?? _legacySalaryRange(job['salary']).max) !=
          null;
  final preferencesCount =
      (stringValue(candidate['workMode']).trim().isNotEmpty ? 1 : 0) +
      (_stringList(candidate['preferredAreas']).isNotEmpty ? 1 : 0) +
      (stringValue(candidate['location']).trim().isNotEmpty &&
              stringValue(job['location']).trim().isNotEmpty &&
              stringValue(job['mode']).toLowerCase() != 'remoto'
          ? 1
          : 0);
  var coverage = 0;
  if (!hasRequirements || hasSkills) coverage += 35;
  if (!hasTargetExperience || hasExperience) coverage += 25;
  if (!hasEducationRequirement || hasEducation) coverage += 15;
  if (hasSalary) coverage += 15;
  if (preferencesCount > 0) coverage += 10;
  return coverage;
}

const int minimumInterestCompatibilityScore = 50;

int profileCompletion(JsonMap user) {
  final hasSalary =
      (_number(user['salaryMin']) ?? _legacySalaryRange(user['salary']).min) !=
          null &&
      (_number(user['salaryMax']) ?? _legacySalaryRange(user['salary']).max) !=
          null;
  final checks = <bool>[
    stringValue(user['name']).trim().isNotEmpty,
    stringValue(user['title']).trim().isNotEmpty,
    stringValue(user['location']).trim().isNotEmpty,
    stringValue(user['phone']).trim().isNotEmpty,
    stringValue(user['bio']).trim().isNotEmpty,
    _stringList(user['skills']).isNotEmpty,
    stringValue(user['experience']).trim().isNotEmpty ||
        _objectList(user['experiences']).isNotEmpty,
    stringValue(user['education']).trim().isNotEmpty ||
        _objectList(user['educationItems']).isNotEmpty,
    stringValue(user['workMode']).trim().isNotEmpty,
    hasSalary,
  ];
  return (checks.where((value) => value).length * 10);
}

List<String> missingCompanyProfileFields(JsonMap user) {
  final checks = <String, bool>{
    'nome da empresa':
        stringValue(user['companyName']).trim().isNotEmpty ||
        stringValue(user['name']).trim().isNotEmpty,
    'nome do respons\u00e1vel': stringValue(user['name']).trim().isNotEmpty,
    'e-mail de contato': stringValue(user['email']).trim().isNotEmpty,
    'logo da empresa': stringValue(user['companyLogoUrl']).trim().isNotEmpty,
    'setor de atua\u00e7\u00e3o': stringValue(user['industry']).trim().isNotEmpty,
    'localiza\u00e7\u00e3o': stringValue(user['location']).trim().isNotEmpty,
    'descri\u00e7\u00e3o da empresa': stringValue(user['bio']).trim().isNotEmpty,
    'site': stringValue(user['website']).trim().isNotEmpty,
    'telefone de contato': stringValue(user['phone']).trim().isNotEmpty,
    'tamanho da equipe': stringValue(user['size']).trim().isNotEmpty,
  };
  return checks.entries
      .where((entry) => !entry.value)
      .map((entry) => entry.key)
      .toList();
}

int companyProfileCompletion(JsonMap user) =>
    100 - missingCompanyProfileFields(user).length * 10;

bool _skillMatches(String required, String candidateSkill) {
  final requiredWords = _normalizeText(required).split(RegExp(r'\s+'));
  final candidateWords = _normalizeText(
    candidateSkill,
  ).split(RegExp(r'\s+')).toSet();
  return requiredWords.isNotEmpty &&
      requiredWords.every(candidateWords.contains);
}

String _normalizeText(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[áàâãä]'), 'a')
    .replaceAll(RegExp(r'[éèêë]'), 'e')
    .replaceAll(RegExp(r'[íìîï]'), 'i')
    .replaceAll(RegExp(r'[óòôõö]'), 'o')
    .replaceAll(RegExp(r'[úùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll(RegExp(r'[^a-z0-9+#.]+'), ' ')
    .trim();

int? _salaryScore(JsonMap candidate, JsonMap job) {
  final legacyCandidate = _legacySalaryRange(candidate['salary']);
  final legacyJob = _legacySalaryRange(job['salary']);
  final candidateMin = _number(candidate['salaryMin']) ?? legacyCandidate.min;
  final candidateMax = _number(candidate['salaryMax']) ?? legacyCandidate.max;
  final offerMin = _number(job['salaryMin']) ?? legacyJob.min;
  final offerMax = _number(job['salaryMax']) ?? legacyJob.max;

  if (candidateMin == null ||
      candidateMax == null ||
      offerMin == null ||
      offerMax == null) {
    return null;
  }
  final overlapMin = candidateMin > offerMin ? candidateMin : offerMin;
  final overlapMax = candidateMax < offerMax ? candidateMax : offerMax;
  if (overlapMin > overlapMax) return 0;

  final offeredWidth = offerMax - offerMin;
  final offerInsideExpectation =
      offerMin >= candidateMin && offerMax <= candidateMax;
  final expectationIsPoint = candidateMin == candidateMax;
  final pointIsInsideOffer =
      expectationIsPoint &&
      candidateMin >= offerMin &&
      candidateMin <= offerMax;
  if (offerInsideExpectation || pointIsInsideOffer || offeredWidth == 0) {
    return 100;
  }
  final overlapWidth = overlapMax - overlapMin;
  return (overlapWidth / offeredWidth * 100).round().clamp(1, 100);
}

({double? min, double? max}) _legacySalaryRange(dynamic value) {
  if (value is! String || value.trim().isEmpty) {
    return (min: null, max: null);
  }
  final amounts = RegExp(r'\d[\d.\s]*')
      .allMatches(value)
      .map(
        (match) =>
            double.tryParse(match.group(0)!.replaceAll(RegExp(r'[.\s]'), '')),
      )
      .whereType<double>()
      .toList();
  if (amounts.isEmpty) return (min: null, max: null);
  return (
    min: amounts.first,
    max: amounts.length > 1 ? amounts[1] : amounts.first,
  );
}

double? _experienceYears(JsonMap candidate) {
  final text = stringValue(candidate['experience']);
  final match = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*anos?',
    caseSensitive: false,
  ).firstMatch(text);
  final plainNumber = RegExp(r'^\s*\d+(?:[.,]\d+)?\s*$').hasMatch(text)
      ? text.trim()
      : null;
  final textYears = double.tryParse(
    (match?.group(1) ?? plainNumber ?? '').replaceAll(',', '.'),
  );
  final entries = _objectList(candidate['experiences']);
  if (entries.isEmpty) return textYears;

  final ranges = <List<DateTime>>[];
  for (final entry in entries) {
    final start = _monthDate(entry['startDate']);
    final end = _monthDate(entry['endDate']) ?? DateTime.now();
    if (start != null && !end.isBefore(start)) ranges.add([start, end]);
  }
  ranges.sort((a, b) => a.first.compareTo(b.first));
  var totalDays = 0;
  DateTime? rangeStart;
  DateTime? rangeEnd;
  for (final range in ranges) {
    if (rangeStart == null || rangeEnd == null) {
      rangeStart = range.first;
      rangeEnd = range.last;
    } else if (!range.first.isAfter(rangeEnd)) {
      if (range.last.isAfter(rangeEnd)) rangeEnd = range.last;
    } else {
      totalDays += rangeEnd.difference(rangeStart).inDays;
      rangeStart = range.first;
      rangeEnd = range.last;
    }
  }
  if (rangeStart != null && rangeEnd != null) {
    totalDays += rangeEnd.difference(rangeStart).inDays;
  }
  final entriesYears = totalDays / 365.25;
  return textYears == null
      ? entriesYears
      : (textYears > entriesYears ? textYears : entriesYears);
}

DateTime? _monthDate(dynamic value) {
  final text = stringValue(value);
  if (text.isEmpty) return null;
  return DateTime.tryParse(text.length == 7 ? '$text-01' : text);
}

double? _number(dynamic value) {
  if (value == null || value == '') return null;
  final parsed = value is num ? value.toDouble() : double.tryParse('$value');
  return parsed != null && parsed >= 0 ? parsed : null;
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  if (value is! String || value.trim().isEmpty) return const [];
  try {
    final parsed = jsonDecode(value);
    if (parsed is List) {
      return parsed
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
  } on FormatException {
    // Legacy records can still contain comma-separated text.
  }
  return value
      .split(RegExp(r'[,;\n]'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

List<JsonMap> _objectList(dynamic value) {
  if (value is List) return mapList(value);
  if (value is! String || value.trim().isEmpty) return const [];
  try {
    final parsed = jsonDecode(value);
    return parsed is List ? mapList(parsed) : const [];
  } on FormatException {
    return const [];
  }
}
