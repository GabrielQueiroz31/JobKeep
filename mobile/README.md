# JobKeep Mobile

Aplicativo Flutter para candidatos e empresas, conectado à API do JobKeep.

## Executar

Com a API em execução na porta `3001`, abra um terminal nesta pasta e rode:

```bash
flutter pub get
flutter run
```

O endereço padrão da API é `http://10.0.2.2:3001/api/`, usado pelo emulador Android padrão. No simulador iOS, informe:

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3001/api/
```

Para um dispositivo físico, use o endereço IP local do computador onde a API está rodando:

```bash
flutter run --dart-define=API_BASE_URL=http://SEU_IP_LOCAL:3001/api/
```

## Descoberta por swipe

Após entrar, abra a aba **Swipe**. Candidatos avaliam vagas ativas; empresas escolhem uma vaga para avaliar candidatos que demonstraram interesse nela. Arraste um card para a direita para curtir ou para a esquerda para passar. Os botões **Curtir** e **Passar** são alternativas acessíveis. O match e a conversa continuam sujeitos às regras da API: interesse mútuo na mesma vaga e compatibilidade mínima de 50%.

## Verificações

```bash
flutter analyze
flutter test
```
