import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobkeep/data/api_client.dart';
import 'package:jobkeep/screens/auth_screen.dart';
import 'package:jobkeep/screens/notifications_screen.dart';

void main() {
  testWidgets('a tela de acesso alterna para cadastro de candidato', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(api: ApiClient(), onAuthenticated: (_) async {}),
      ),
    );

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    await tester.tap(find.text('Ainda não tem conta? Cadastre-se'));
    await tester.pumpAndSettle();

    expect(find.text('Crie sua conta'), findsOneWidget);
    expect(find.text('Nome'), findsOneWidget);
    expect(find.text('Tipo de conta'), findsOneWidget);
  });

  testWidgets('o cadastro de empresa pede o nome da organização', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(api: ApiClient(), onAuthenticated: (_) async {}),
      ),
    );

    await tester.tap(find.text('Ainda não tem conta? Cadastre-se'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empresa').last);
    await tester.pumpAndSettle();

    expect(find.text('Nome da empresa'), findsOneWidget);
  });

  testWidgets('a tela de notificações apresenta o estado vazio', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          api: ApiClient(),
          initialNotifications: const [],
          onChanged: () async {},
          onOpenMatch: (_) {},
        ),
      ),
    );

    expect(find.text('Notificações'), findsOneWidget);
    expect(find.text('Você está em dia.'), findsOneWidget);
  });
}
