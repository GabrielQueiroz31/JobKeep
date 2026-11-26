import '../models.dart';

int compatibilityScore(JsonMap candidate, JsonMap job) {
  final requiredSkills = _strings(job['requirements']);
  final skills = _strings(
    candidate['skills'],
  ).map((value) => value.toLowerCase()).toList();
  final skillScore = requiredSkills.isEmpty
      ? 100
      : skills.isEmpty
      ? 50
      : (requiredSkills
                    .where(
                      (required) => skills.any((skill) {
                        final a = skill.toLowerCase();
                        final b = required.toLowerCase();
                        return a == b || a.contains(b) || b.contains(a);
                      }),
                    )
                    .length *
                100 /
                requiredSkills.length)
            .round();

  final neededYears = intValue(job['experienceYears']) ?? 0;
  final textYears = RegExp(r'(\d+(?:[.,]\d+)?)\s*anos?', caseSensitive: false)
      .firstMatch(stringValue(candidate['experience']))
      ?.group(1)
      ?.replaceAll(',', '.');
  final years =
      double.tryParse(textYears ?? '') ??
      _yearsFromEntries(candidate['experiences']);
  final experienceScore = neededYears == 0
      ? 100
      : years == null
      ? 50
      : (years / neededYears * 100).round().clamp(0, 100);

  final educationRequirement = stringValue(
    job['education'],
  ).trim().toLowerCase();
  final educationText = [
    stringValue(candidate['education']),
    ...mapList(
      candidate['educationItems'],
    ).map((item) => stringValue(item['course'])),
  ].join(' ').toLowerCase();
  final educationScore = educationRequirement.isEmpty
      ? 100
      : educationText.trim().isEmpty
      ? 50
      : educationText.contains(educationRequirement)
      ? 100
      : 0;

  final salaryMin = intValue(candidate['salaryMin']);
  final salaryMax = intValue(candidate['salaryMax']);
  final offerMin = intValue(job['salaryMin']);
  final offerMax = intValue(job['salaryMax']);
  final salaryScore =
      salaryMin == null ||
          salaryMax == null ||
          offerMin == null ||
          offerMax == null
      ? 50
      : offerMax < salaryMin || offerMin > salaryMax
      ? 0
      : 100;

  final mode = stringValue(candidate['workMode']).toLowerCase();
  final preferredAreas = _strings(candidate['preferredAreas']);
  final preferences = <int>[];
  if (mode.isNotEmpty) {
    preferences.add(
      mode == 'indiferente' || mode == stringValue(job['mode']).toLowerCase()
          ? 100
          : 0,
    );
  }
  if (preferredAreas.isNotEmpty) {
    final area = stringValue(job['area']).toLowerCase();
    preferences.add(
      preferredAreas.any(
            (item) =>
                area.contains(item.toLowerCase()) ||
                item.toLowerCase().contains(area),
          )
          ? 100
          : 0,
    );
  }
  final preferenceScore = preferences.isEmpty
      ? 50
      : (preferences.reduce((a, b) => a + b) / preferences.length).round();

  return (skillScore * .35 +
          experienceScore * .25 +
          educationScore * .15 +
          salaryScore * .15 +
          preferenceScore * .10)
      .round();
}

List<String> _strings(dynamic value) {
  if (value is List) {
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  if (value is String) {
    return value
        .split(RegExp(r'[,;\n]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return const [];
}

double? _yearsFromEntries(dynamic value) {
  final entries = mapList(value);
  if (entries.isEmpty) return null;
  var months = 0;
  for (final entry in entries) {
    final start = _monthDate(entry['startDate']);
    final end = _monthDate(entry['endDate']) ?? DateTime.now();
    if (start == null || end.isBefore(start)) continue;
    months += (end.year - start.year) * 12 + end.month - start.month;
  }
  return months / 12;
}

DateTime? _monthDate(dynamic value) {
  final text = stringValue(value);
  if (text.isEmpty) return null;
  return DateTime.tryParse(text.length == 7 ? '$text-01' : text);
}
