typedef JsonMap = Map<String, dynamic>;

String stringValue(dynamic value, [String fallback = '']) {
  return value == null ? fallback : value.toString();
}

int? intValue(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

List<JsonMap> mapList(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

class JobKeepUser {
  const JobKeepUser(this.data);

  final JsonMap data;

  String get id => stringValue(data['id']);
  String get name => stringValue(data['name'], 'Usuário JobKeep');
  String get email => stringValue(data['email']);
  String get role => stringValue(data['role']);
  bool get isCompany => role == 'company';
  String get companyName => stringValue(data['companyName'], name);
  String get title => stringValue(data['title']);
  String get location => stringValue(data['location']);
  String get bio => stringValue(data['bio']);
  String get profilePhotoUrl => stringValue(data['profilePhotoUrl']);
  List<String> get skills => _stringList(data['skills']);
  List<String> get preferredAreas => _stringList(data['preferredAreas']);
  List<JsonMap> get experiences => mapList(data['experiences']);
  List<JsonMap> get educationItems => mapList(data['educationItems']);
}

class JobKeepJob {
  const JobKeepJob(this.data);

  final JsonMap data;

  String get id => stringValue(data['id']);
  String get companyId => stringValue(data['companyId']);
  String get company => stringValue(data['company'], 'Empresa');
  String get title => stringValue(data['title'], 'Vaga');
  String get area => stringValue(data['area']);
  String get location => stringValue(data['location']);
  String get mode => stringValue(data['mode']);
  String get level => stringValue(data['level']);
  String get description => stringValue(data['description']);
  String get requirements => stringValue(data['requirements']);
  String get logoUrl => stringValue(data['logoUrl']);
  String get bannerUrl => stringValue(data['bannerUrl']);
  String get bannerColor => stringValue(data['bannerColor'], '#4F46E5');
  String get companyFontFamily => stringValue(data['companyFontFamily']);
  String get education => stringValue(data['education']);
  int? get salaryMin => intValue(data['salaryMin']);
  int? get salaryMax => intValue(data['salaryMax']);
  bool get salaryConfidential => data['salaryConfidential'] == true;
  bool get active => data['active'] != false;

  String get salaryLabel {
    if (salaryConfidential) return 'Salário confidencial';
    if (salaryMin == null || salaryMax == null) return 'Salário a combinar';
    return 'R\$ ${_money(salaryMin!)} – R\$ ${_money(salaryMax!)}';
  }
}

class JobKeepMatch {
  const JobKeepMatch(this.data);

  final JsonMap data;

  String get id => stringValue(data['id']);
  String get candidateId => stringValue(data['candidateId']);
  String get companyId => stringValue(data['companyId']);
  String get jobId => stringValue(data['jobId']);
}

String _money(int value) {
  final digits = value.toString();
  final output = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) output.write('.');
    output.write(digits[index]);
  }
  return output.toString();
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value.map((item) => item.toString()).toList();
  }
  if (value is String && value.trim().isNotEmpty) {
    return value
        .split(RegExp(r'[,;\n]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return const [];
}
