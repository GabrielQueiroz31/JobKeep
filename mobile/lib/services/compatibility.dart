import 'dart:convert';

import '../models.dart';

int compatibilityScore(JsonMap candidate, JsonMap job) {
  final requiredSkills = _stringList(
    job['requirements'],
  ).map((value) => value.toLowerCase()).toList();
  final candidateSkills = _stringList(
    candidate['skills'],
  ).map((value) => value.toLowerCase()).toList();
  final skillScore = requiredSkills.isEmpty
      ? 100
      : candidateSkills.isEmpty
      ? null
      : (requiredSkills.where((required) {
                  return candidateSkills.any(
                    (skill) =>
                        skill == required ||
                        skill.contains(required) ||
                        required.contains(skill),
                  );
                }).length *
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
  final experienceScore = targetYears == 0
      ? 100
      : candidateYears == null
      ? null
      : (candidateYears / targetYears * 100).round().clamp(0, 100);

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

  return (((skillScore ?? 50) * .35) +
          ((experienceScore ?? 50) * .25) +
          ((educationScore ?? 50) * .15) +
          ((salaryScore ?? 50) * .15) +
          ((preferenceScore ?? 50) * .10))
      .round();
}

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
