import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobkeep/models.dart';
import 'package:jobkeep/screens/discover_screen.dart';

void main() {
  const user = <String, dynamic>{
    'id': 'candidate-1',
    'name': 'Pessoa Candidata',
    'role': 'candidate',
    'skills': ['Flutter'],
  };
  const job = JobKeepJob({
    'id': 'job-1',
    'companyId': 'company-1',
    'company': 'Empresa',
    'title': 'Pessoa Desenvolvedora Flutter',
    'area': 'Tecnologia',
    'location': 'Remoto',
    'mode': 'Remoto',
    'level': 'Pleno',
    'description': 'Desenvolvimento de aplicativo mobile.',
    'requirements': 'Flutter',
    'active': true,
  });

  Future<void> pumpDiscovery(
    WidgetTester tester,
    ValueChanged<String> onAction,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwipeDiscoveryTab(
            isCompany: false,
            user: user,
            jobs: [job],
            users: const [],
            interests: const [],
            companyInterests: const [],
            selectedJobId: null,
            onJobSelected: (_) {},
            onRespond: (_, _, action) async {
              onAction(action);
              return null;
            },
            onChat: (_, _, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('botão do card registra o like', (tester) async {
    String? action;
    await pumpDiscovery(tester, (value) => action = value);

    await tester.tap(find.text('Curtir'));
    await tester.pumpAndSettle();

    expect(action, 'like');
  });

  testWidgets('arrastar o card para a esquerda registra o pass', (
    tester,
  ) async {
    String? action;
    await pumpDiscovery(tester, (value) => action = value);

    await tester.drag(
      find.byKey(const ValueKey('discovery-top-card')),
      const Offset(-180, 0),
    );
    await tester.pumpAndSettle();

    expect(action, 'skip');
  });
}
