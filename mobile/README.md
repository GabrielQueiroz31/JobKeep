# JobKeep Mobile

Aplicativo Flutter para candidatos, empresas e administradores. O app compartilha a API Express e o banco PostgreSQL do projeto raiz.

## Requisitos

- Flutter SDK com Dart 3.8 ou superior.
- API JobKeep configurada e em execução; consulte o README da raiz para configurar PostgreSQL, `.env`, migrações e dados de demonstração.
- Android Studio/Android SDK para Android; macOS e Xcode para iOS.

## Executar

Na raiz, inicie a API:

```bash
npm run dev:api
```

Em outro terminal:

```bash
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3001/api/
```

`10.0.2.2` é o host da máquina visto pelo emulador Android padrão. Para dispositivo físico ou outro emulador, use o IP local da máquina. No simulador iOS, use `http://127.0.0.1:3001/api/`.

## Validar e compilar

```bash
flutter analyze
flutter test
flutter build apk --dart-define=API_BASE_URL=https://SUA-API/api/
```

## Funcionalidades

Login e cadastro de candidatos/empresas, vagas e compatibilidade, interesses e recusas, candidaturas, matches e chat, perfis, currículo PDF com análise opcional via Gemini, notificações, exportação do perfil JSON para a área de transferência, exclusão da conta e painel administrativo. O app não inclui notificações push; a tela consulta notificações persistidas na API.
