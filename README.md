# JobKeep - Plataforma de Recrutamento e Conexão entre Talentos e Empresas

O **JobKeep** é uma plataforma com frontend web em **React** e **TypeScript**, aplicativo mobile em **Flutter** e API em **Node.js/Express**. Ela aproxima profissionais e empresas por meio de oportunidades alinhadas a habilidades, experiência e preferências de trabalho.

A plataforma permite realizar as operações essenciais de um processo seletivo: cadastro e perfil de candidatos e empresas, publicação e gerenciamento de vagas, recomendação de oportunidades por uma estimativa de compatibilidade, demonstração de interesse, criação de **match** quando o interesse é mútuo, chat entre as partes, acompanhamento de candidaturas e notificações. Os dados são persistidos em um banco **PostgreSQL**, acessado por uma API **Express** protegida por autenticação **JWT**.

---

## Deploy (Vercel + Render)

O repositório inclui `render.yaml` para criar a API Express e o PostgreSQL no Render. O frontend fica na Vercel e encaminha `/api/*` à API. Para conectar suas contas:

1. Envie este projeto para um repositório GitHub privado ou público. Não inclua `.env`; ele já está ignorado pelo Git.
2. No Render, escolha **New → Blueprint**, conecte o GitHub e selecione este repositório. O Blueprint usa `render.yaml` para criar `jobkeep-api` e `jobkeep-db`. Selecione o plano desejado; o arquivo está como `free` para facilitar a primeira publicação.
3. No serviço `jobkeep-api`, defina `WEB_ORIGIN` com a URL final da Vercel, sem barra no final. Se usar o Gemini, cadastre `GEMINI_API_KEY` como segredo no painel do Render. A API cria/atualiza as tabelas ao iniciar.
4. Na Vercel, escolha **Add New → Project**, conecte o mesmo GitHub e importe o repositório. Mantenha **Root Directory** como `.`. Configure **Build Command** `npm run build` e **Output Directory** `frontend/dist`.
5. O arquivo `vercel.json` encaminha `/api/*` para `https://jobkeep-api.onrender.com`. Depois de criar o serviço Render, substitua `jobkeep-api` nesse arquivo se o nome/URL do serviço for diferente. Faça commit e push para disparar novo deploy.
6. No painel da Vercel, adicione `VITE_API_BASE_URL=/api` para Production, Preview e Development; então redeploy. O valor padrão já é `/api`, então isso é opcional.
7. Copie a URL final do site Vercel (ex.: `https://jobkeep.vercel.app`) para `WEB_ORIGIN` no Render e salve. Se a URL `*.vercel.app` mudar, atualize `WEB_ORIGIN` e o destino do rewrite.
8. Teste `https://SUA-API.onrender.com/api/health` (deve retornar `status: ok` e `database: connected`), depois faça login e teste o site.

### Carregar vagas e empresas de demonstração no Render

Depois de enviar o código atualizado ao GitHub e aguardar o deploy do Render, rode na raiz do projeto:

```powershell
.\scripts\seed-render.ps1
```

Cole a External Database URL do PostgreSQL do Render quando solicitado; a digitação fica oculta. O script adiciona empresas e vagas sem apagar os registros existentes. Todas as contas demonstrativas usam a senha `JobKeep123!`.

Para primeira publicação, suba o repositório ao GitHub pelo terminal (`git add .`, `git commit -m "Prepare production deployment"`, `git push`) ou pelo GitHub Desktop. No Render, autorize o acesso do GitHub à conta e dê acesso ao repositório JobKeep; repita na Vercel. As duas plataformas fazem deploy automático dos próximos pushes na branch principal.

**Mobile:** gere o app usando a URL HTTPS pública da API:

```bash
cd mobile
flutter build apk --dart-define=API_BASE_URL=https://SUA-API.onrender.com/api/
```

O Free do Render pode suspender serviços sem tráfego e o banco gratuito expira; para manter o app disponível e preservar dados, escolha instâncias pagas e configure backups. Não use as contas/dados de demonstração em produção. O login de recuperação é demonstrativo e não comprova a titularidade do e-mail.

## Como Executar o Projeto Localmente

Para rodar o projeto web e a API, instale **Node.js** (com npm) e **PostgreSQL**. O aplicativo Flutter também pode ser executado no Android ou iOS com o Flutter SDK instalado.

### Pré-Requisitos 
* **Node.js** (v20.19 ou superior, ou v22.12 ou superior) e **npm**.
* **PostgreSQL** (v13 ou superior, pois o esquema utiliza `gen_random_uuid()`) instalado e em execução na porta `5432` (padrão).
* **Git** instalado na máquina.
* Para o app: **Flutter SDK** (Dart 3.8+) e Android Studio/Android SDK; para iOS, macOS com Xcode.

### Passo 1: Clonar o Repositório

Abra o terminal e execute:
```bash
# Clone este repositório
git clone https://github.com/GabrielQueiroz31/JobKeep.git

# Acesse a pasta do projeto
cd JobKeep
```

### Passo 2: Criar o Banco de Dados

Diferente de um projeto com dump, o JobKeep cria a estrutura das tabelas por **migração** (`server/schema.sql`, executada pelo script `npm run db:migrate`). Nesta etapa só é necessário criar o banco vazio no PostgreSQL:

* 1 - Abra o terminal (Prompt de Comando, PowerShell ou Terminal).

* 2 - Conecte-se ao PostgreSQL usando o seu usuário (geralmente `postgres`):
```bash
psql -U postgres
```
* 3 - Crie o banco de dados. Se ele já existir de testes anteriores e você quiser recomeçar do zero, apague-o antes (**atenção: isso remove todos os dados**). Dentro do terminal interativo do `psql`, digite:
```
DROP DATABASE IF EXISTS jobkeep;
CREATE DATABASE jobkeep;
\q
```

### Passo 3: Configurar as Variáveis de Ambiente e Instalar as Dependências

* 1 - Na raiz do projeto, crie o ficheiro `.env` a partir do exemplo:
```bash
# Linux / macOS
cp .env.example .env
```
```powershell
# Windows (PowerShell)
Copy-Item .env.example .env
```

* 2 - Abra o `.env` e ajuste os valores para corresponderem ao seu ambiente local:

| Variável | Obrigatória | Padrão | Descrição |
| :--- | :--- | :--- | :--- |
| `PGHOST` | Não | `127.0.0.1` | Endereço do servidor PostgreSQL. |
| `PGPORT` | Não | `5432` | Porta do PostgreSQL. |
| `PGDATABASE` | Não | `jobkeep` | O mesmo nome que criou no Passo 2. |
| `PGUSER` | Não | `postgres` | O seu usuário do PostgreSQL. |
| `PGPASSWORD` | **Sim** | — | A senha do usuário PostgreSQL configurado em `PGUSER`. |
| `JWT_SECRET` | **Sim** | — | Chave aleatória usada para assinar sessões. A API **não inicia** sem ela. |
| `API_PORT` | Não | `3001` | Porta da API local. |
| `API_PROXY_TARGET` | Não | `http://localhost:3001` | Endereço da API usado pelo frontend local. Para usar o Render, defina `https://jobkeep-api.onrender.com` (as alterações afetam os dados online). |
| `WEB_ORIGIN` | Não | `http://localhost:5173` | Origem do frontend permitida pelo CORS. |
| `GEMINI_API_KEY` | Para importar PDF | -- | Chave privada da API usada no backend para analisar currículos. Nunca coloque esta chave no frontend. |
| `GEMINI_MODEL` | Não | `gemini-3.5-flash-lite` | Modelo usado na extração do PDF. |
| `PGSSL` | Não | `false` | Defina como `true` para conectar ao PostgreSQL com SSL. |

* 3 - Preencha `PGPASSWORD` com a senha do PostgreSQL e gere uma chave aleatória para `JWT_SECRET`. No Windows PowerShell, use:
```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```
Copie o resultado para `JWT_SECRET` no `.env`. O `.env` é local e ignorado pelo Git; não compartilhe senhas nem chaves secretas.

* 4 - Instale as dependências:
```bash
npm install
```

### Passo 4: Criar as Tabelas e Carregar os Dados de Demonstração

Com o `.env` configurado, execute a migração para criar (ou atualizar) as tabelas:
```bash
npm run db:migrate
```
O terminal deve exibir `Esquema JobKeep criado/atualizado com sucesso.` Em seguida, carregue as contas e vagas fictícias de demonstração (opcional, mas recomendado):
```bash
npm run db:seed
```

### Passo 5: Iniciar a API e o site

Para desenvolver com banco local, mantenha o PostgreSQL local ativo e abra **dois terminais** na raiz do projeto.

No primeiro, inicie a API:
```bash
npm run dev:api
```
No segundo, inicie o frontend:
```bash
npm run dev
```
Com os dois processos ativos, abra no navegador:
```
http://localhost:5173
```
A API fica em `http://localhost:3001`. Para conferir se ela está conectada ao banco, acesse `http://localhost:3001/api/health`, que deve responder `{"status":"ok","database":"connected"}`. Se a resposta indicar falha, confira o `PGPASSWORD` no `.env` e reinicie a API.

Se você não tiver um PostgreSQL local e quiser abrir o site usando o banco do Render, defina `API_PROXY_TARGET=https://jobkeep-api.onrender.com` no `.env` e execute **somente** `npm run dev`. Isso usa as contas e vagas online; ações feitas no site local alteram os dados do Render.

Para validar a compilação de produção do frontend:
```bash
npm run build
```

### Executar o aplicativo mobile

O app está em `mobile/` e usa a mesma API e o mesmo PostgreSQL. Mantenha a API (`npm run dev:api`) rodando e abra outro terminal na raiz do projeto. Para um emulador Android:

```bash
cd mobile
flutter pub get
flutter run -v
```

`10.0.2.2` é o endereço do computador visto pelo emulador padrão do Android Studio (AVD). Em emuladores de terceiros (como **BlueStacks**, Nox ou LDPlayer) ou em um celular físico Android/iOS na mesma rede, `10.0.2.2` pode não alcançar a API; nesse caso, descubra o IPv4 da sua máquina (`ipconfig` no Windows) e passe na inicialização:

```bash
flutter run --dart-define=API_BASE_URL=http://SEU_IP_LOCAL:3001/api/
```

Para o simulador iOS, use `http://127.0.0.1:3001/api/`. Em produção, configure uma URL HTTPS. Os tokens mobile ficam no armazenamento seguro do dispositivo.

No simulador iOS, rode dentro de `mobile/`:

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3001/api/
```

Comandos para conferir o app:

```bash
cd mobile
flutter analyze
flutter test
flutter build apk --dart-define=API_BASE_URL=https://SUA-API/api/
```

### Passo 6: Logins de demonstração
Após executar `npm run db:seed`, estas contas estarão disponíveis. Todas usam a senha `JobKeep123!`.

| Perfil | Conta | E-mail de login |
| :--- | :--- | :--- |
| Candidato | Mariana Costa | `mariana@demo.jobkeep.local` |
| Candidato | Rafael Almeida | `rafael@demo.jobkeep.local` |
| Empresa | Nubank (Ana Oliveira) | `ana@demo.jobkeep.local` |
| Empresa | Nexo Tecnologia (Marcos Lima) | `marcos@demo.jobkeep.local` |
| Empresa | Viva Saúde (Carla Mendes) | `carla@demo.jobkeep.local` |
| Empresa | VerdeLog (Diego Santos) | `diego@demo.jobkeep.local` |
| Empresa | Atlas Legal (Beatriz Rocha) | `beatriz@demo.jobkeep.local` |
| Empresa | Gente & Gestão (Paula Ferreira) | `paula@demo.jobkeep.local` |
| Administrador | Admin JobKeep | `admin@demo.jobkeep.local` |

**Senha para todas as contas:** `JobKeep123!`

> **Roteiro rápido para testar o match:** entre como **Ana (Empresa)**, acesse *Candidatos*, selecione a vaga **UX Researcher Pleno** e demonstre interesse em **Rafael**. Como ele já havia demonstrado interesse na vaga, o match é criado e o chat é liberado para as duas contas. O match entre Mariana e Ana já existe nos dados de demonstração.

### Compatibilidade, salário e confirmação de Match

O percentual usa pesos de **35% para habilidades**, **25% para experiência**, **15% para formação**, **15% para salário** e **10% para preferências**. A nota final usa sempre o total de pesos: critérios sem dados no perfil ficam como N/D, não somam pontos, e reduzem a nota possível até que o candidato preencha as informações. A cobertura mostra separadamente quanto do peso total pôde ser comparado. Por exemplo, se apenas habilidades forem avaliáveis e metade dos requisitos coincidir, a nota é 18% (50% de 35%) e a cobertura é 35%.

Candidatos e empresas podem informar faixas salariais mínima e máxima. A pontuação salarial compara a interseção das faixas: oferta contida na pretensão vale 100%, sobreposição parcial é proporcional e ausência de interseção vale 0%. A empresa pode marcar a faixa da vaga como confidencial; nesse caso, o valor não é exibido ao candidato.

O candidato só pode demonstrar interesse em uma vaga quando a compatibilidade específica com ela for de pelo menos **50%**. A tela informa a pontuação atual e esse requisito quando o candidato tenta demonstrar interesse abaixo do limite; a API também valida a regra. O Match continua exigindo interesse mútuo e pelo menos **50%** de compatibilidade. Um Match novo abre uma confirmação animada, com acesso direto ao chat. Os limites estão em `server/compatibility.js`; os pesos estão em `frontend/src/services/compatibility.ts` e `server/compatibility.js`.

Para validar o projeto, execute `npm test` e `npm run build` na raiz. Para análise estática e testes do app, execute `flutter analyze` e `flutter test` dentro de `mobile/`.

---
## Especificação de Requisitos de Software
Especificação de Requisitos de Software (ERS)  
Estrutura Baseada na ISO/IEC/IEEE 29148:2018

## 1. Introdução

#### 1.1 Escopo do Sistema
Este documento define os requisitos para a aplicação **JobKeep**, que intermedeia processos de recrutamento por meio de interfaces web e mobile. A plataforma cadastra contas e perfis, publica vagas, recomenda oportunidades por compatibilidade e registra o interesse entre as partes.

O sistema também permitirá a criação de matches (quando há interesse mútuo entre candidato e empresa para uma mesma vaga), a troca de mensagens entre as partes, o acompanhamento das candidaturas por status e o envio de notificações sobre os eventos do processo. Há ainda um painel administrativo para gerenciamento de contas e vagas.  

A aplicação web utiliza **React**, **TypeScript**, **Vite** e **Tailwind CSS**; o aplicativo mobile utiliza **Flutter**. Ambos consomem a mesma API **Node.js/Express** e o mesmo banco **PostgreSQL**.

#### 1.2 Propósito
O projeto JobKeep tem como propósito desenvolver uma aplicação web capaz de tornar o recrutamento mais prático, transparente e orientado à compatibilidade entre as habilidades, a experiência e as preferências do profissional e os requisitos da vaga.  

Além disso, o sistema busca aplicar na prática conceitos de desenvolvimento web full stack, autenticação com JWT, modelagem relacional e integração entre uma interface React, uma API REST e um banco PostgreSQL.

---

## 2. Descrição Global

#### 2.1 Prototipagem Google Stitch

[Prototipagem Google Stitch](https://stitch.withgoogle.com/projects/6388832986023546831)

#### 2.2 Funções do Sistema
O sistema deve realizar as seguintes funções principais:
* Cadastrar candidatos (profissionais) e empresas.
* Realizar o login e o logout, diferenciando candidatos, empresas e administradores.
* Simular a recuperação de senha (sem envio de e-mail).
* Visualizar e editar o perfil do candidato (habilidades, experiências, formação, currículo em PDF, pretensão salarial e preferências).
* Visualizar e editar o perfil da empresa.
* Criar, consultar, editar e excluir vagas (com requisitos, localização, modalidade e salário).
* Buscar e filtrar vagas por localização, área, modalidade e faixa salarial.
* Recomendar vagas ordenadas por compatibilidade, exibindo a contribuição de cada critério.
* Demonstrar interesse ou recusar uma vaga; o interesse cria uma candidatura.
* Salvar vagas para consulta posterior.
* Consultar os candidatos interessados nas vagas da própria empresa e responder com interesse ou recusa.
* Criar um match automaticamente quando candidato e empresa demonstram interesse mútuo em uma mesma vaga.
* Trocar mensagens e consultar o histórico de conversa após o match.
* Acompanhar as candidaturas por status (a empresa atualiza a etapa e o candidato acompanha).
* Registrar e apresentar notificações de interesses, matches, mensagens e candidaturas.
* Exportar os dados do perfil (JSON) e excluir a própria conta.
* Consultar o painel administrativo para ativar/desativar e excluir contas, excluir vagas e restaurar os dados de demonstração (exclusivo para Administradores).

#### 2.3 Características dos Usuários
| Usuário | Descrição |
| :--- | :--- | 
| **Candidato (Profissional)** | Usuário que busca uma oportunidade. Mantém o próprio perfil e currículo, explora e filtra vagas, demonstra interesse ou recusa, salva vagas, acompanha o status das candidaturas, conversa com empresas após o match e gerencia a própria conta. Não acessa as áreas de empresa nem de administração. |
| **Empresa** | Usuário que busca talentos. Mantém o perfil institucional, publica e gerencia as próprias vagas, consulta os candidatos que demonstraram interesse nelas, responde com interesse ou recusa, atualiza a etapa das candidaturas e conversa com candidatos após o match. Só acessa os dados das suas próprias vagas. |
| **Administrador (Adm)** | Usuário com acesso ao painel administrativo. Visualiza todas as contas e vagas, pode ativar, desativar e excluir contas (exceto a própria), excluir vagas e restaurar os dados de demonstração. Não é criado pelo cadastro público. |

---

## 3. Requisitos do Sistema 

### 3.1 Requisitos Funcionais

#### Módulo de Acesso e Contas
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF01** | Cadastro de Candidatos | O sistema deve permitir o cadastro público de candidatos por meio de um fluxo de dois passos: escolha do tipo de conta e preenchimento de nome, e-mail e senha. Após o cadastro, o candidato é autenticado e direcionado ao seu perfil para completar os dados pessoais e profissionais. | Alta |
| **RF02** | Cadastro de Empresas | O sistema deve permitir o cadastro de empresas informando nome do responsável, nome da empresa, e-mail e senha, com o posterior preenchimento das informações institucionais (setor, porte, site, localização e descrição). | Alta |
| **RF03** | Login e Logout | O sistema deve possuir uma tela de login que valide as credenciais e identifique se a conta é de "Candidato", "Empresa" ou "Administrador", direcionando cada perfil à sua área, e permitir o encerramento da sessão (logout). Contas desativadas não podem autenticar. | Alta |
| **RF04** | Recuperação de Senha (Simulada) | O sistema deve disponibilizar uma tela em que o usuário informa o e-mail e uma nova senha. A funcionalidade é uma **simulação local**: não envia e-mail e não realiza verificação externa da titularidade da conta. | Média |
---
#### Módulo de Perfis
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF05** | Visualização e Edição do Perfil do Candidato | O sistema deve permitir que o candidato visualize e edite o seu perfil (nome, cargo, localização, telefone e resumo profissional), exibindo um indicador de completude do perfil. | Alta |
| **RF06** | Dados Profissionais do Candidato | O sistema deve permitir cadastrar, editar e remover experiências, habilidades e formações, anexar um currículo em PDF (limitado a 1,5 MB), importar automaticamente dados profissionais de um currículo PDF com análise de IA, além de informar a pretensão salarial, modalidade e áreas de interesse. | Alta |
| **RF07** | Perfil Empresarial | O sistema deve permitir que a empresa visualize e edite o seu perfil institucional (nome da empresa, setor, porte, site, localização e descrição). | Alta |
---
#### Módulo de Vagas e Recomendação
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF08** | Gerenciamento de Vagas | O sistema deve permitir que a empresa crie, visualize, edite e exclua as suas vagas, informando título, área, localização, modalidade (Remoto, Híbrido ou Presencial), nível (Estágio, Júnior, Pleno, Sênior ou Especialista), faixa salarial (texto e valores mínimo e máximo), formação desejada, anos de experiência, descrição e requisitos. A exclusão exige confirmação. | Alta |
| **RF09** | Recomendação por Compatibilidade | O sistema deve recomendar vagas ordenadas por uma estimativa de compatibilidade entre o perfil do candidato e os requisitos da vaga, exibindo a contribuição de cada critério (habilidades, experiência, formação, pretensão salarial e preferências), conforme a RN22. A pontuação é simulada, e não um modelo de seleção de produção. | Alta |
---
#### Módulo de Interesse, Match e Comunicação
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF10** | Interesse e Recusa de Vagas | O sistema deve permitir que o candidato demonstre interesse ("Tenho interesse") ou recuse ("Não tenho interesse") uma vaga. O interesse cria uma candidatura e notifica a empresa. O candidato também pode salvar vagas para consulta posterior. | Alta |
| **RF11** | Consulta de Candidatos Interessados | O sistema deve permitir que a empresa selecione uma de suas vagas, visualize os candidatos interessados (com perfil completo e download do currículo) e responda a cada um com interesse ou recusa. | Alta |
| **RF12** | Match por Interesse Mútuo | O sistema deve criar um match somente quando candidato e empresa demonstrarem interesse mútuo em uma mesma vaga, notificando as duas partes. | Alta |
| **RF13** | Mensagens após o Match | O sistema deve permitir a troca de mensagens e a consulta do histórico de conversa entre as partes de um match. O chat permanece bloqueado antes do match. | Alta |
| **RF14** | Acompanhamento de Candidaturas | O sistema deve permitir o acompanhamento das candidaturas por status ("Enviada", "Em análise", "Em andamento", "Aprovada" e "Rejeitada"): a empresa atualiza a etapa e o candidato acompanha a evolução. | Alta |
---
#### Módulo de Busca, Notificações e Conta
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF15** | Busca e Filtros de Vagas | O sistema deve permitir a busca textual (cargo, empresa, área ou localização) e o filtro de vagas por localização, área, modalidade e faixa salarial (salário máximo), separando as vagas ainda não respondidas das já respondidas. | Média |
| **RF16** | Notificações | O sistema deve apresentar notificações de novos interesses, matches, mensagens e atualizações de candidatura, persistidas no PostgreSQL, permitindo marcá-las como lidas individualmente ou todas de uma vez. | Média |
| **RF17** | Preferências e Exclusão de Conta | O sistema deve permitir que o usuário exporte os dados do seu perfil em um arquivo JSON e exclua a própria conta, mediante confirmação, removendo também os dados relacionados (RN08). | Média |
---
#### Módulo de Administração
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF18** | Painel Administrativo | O sistema deve fornecer um painel exclusivo para o "Administrador" que liste usuários e vagas, apresente os totais de usuários, vagas e matches, permita ativar, desativar e excluir contas, excluir vagas e restaurar os dados de demonstração. | Média |
---

### 3.2 Requisitos Não Funcionais

#### Módulo de Usabilidade e Compatibilidade
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF01** | Interface Intuitiva | A interface deve ser simples, limpa e padronizada (menu lateral por perfil, formulários guiados e estados vazios explicativos), permitindo que candidatos e empresas operem o sistema com o mínimo de treinamento. É uma diretriz de UX que deve continuar sendo avaliada com usuários. | Média |
| **RNF02** | Responsividade | A interface web deve se adaptar a diferentes larguras; o app mobile deve oferecer navegação nativa adequada a Android e iOS. | Média |
| **RNF03** | Compatibilidade com Navegadores | A aplicação deve ser acessível em navegadores modernos (Google Chrome, Firefox, Edge) sem instalação de software adicional. A compilação de produção é verificada com `npm run build`; ainda faltam testes sistemáticos em cada navegador. | Alta |
| **RNF04** | Aplicativo Mobile | O aplicativo Flutter deve oferecer acesso mobile às principais funções para candidatos e empresas em Android e iOS, consumindo a API compartilhada. | Alta |
---
#### Módulo de Segurança e Privacidade
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF05** | Criptografia de Senhas | As senhas dos usuários nunca devem ser salvas em texto limpo. O sistema utiliza hash **bcrypt** (custo 12, pacote `bcrypt`) antes de gravá-las no banco. A autenticação ainda requer revisão antes de ir para produção. | Alta |
| **RNF06** | Comunicação Segura | A comunicação entre cliente e servidor deve ser segura. Em desenvolvimento a API local usa HTTP; em produção deverá usar HTTPS. O CORS da API é restrito à origem configurada em `WEB_ORIGIN`. | Alta |
| **RNF07** | Proteção de Dados e LGPD | O sistema deve respeitar os princípios da LGPD. Há exclusão de conta com remoção em cascata, exportação dos dados do perfil e controle de acesso por perfil (RN05 e RN07); uma avaliação de privacidade é necessária antes de produção. | Alta |
---
#### Módulo de Desempenho e Arquitetura
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF08** | Tempo de Resposta | As operações comuns devem responder em menos de dois segundos. É uma meta que ainda precisa ser medida sob uma carga definida. | Média |
| **RNF09** | Arquitetura Modular | O sistema deve ser estruturado de forma modular para facilitar a manutenção, separando o frontend (páginas, componentes, estado global e serviços), a API (rotas e regras de negócio) e o esquema do banco de dados. | Alta |
| **RNF10** | Escalabilidade e Integrações Futuras | A estrutura deve estar preparada para crescer e integrar serviços futuros (por exemplo, envio real de e-mail). A base é modular, mas a escala real ainda não foi medida. | Média |
---
#### Módulo de Qualidade e Continuidade
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF11** | Validação de Entradas | O sistema deve validar entradas e operações no frontend (campos obrigatórios, tamanho mínimo de senha, tipo e tamanho do currículo, limite de caracteres da mensagem) e na API (campos obrigatórios, tipo de conta, status e ações permitidas, tamanho de mensagem). Deve ser ampliado a cada novo fluxo. | Alta |
| **RNF12** | Backup e Recuperação | O sistema deve prever o backup e a recuperação dos dados. Atualmente há a exportação dos dados do perfil; o backup automatizado do PostgreSQL **não está configurado**. | Média |
---
#### Módulo de Ambiente, Proteção e Identidade Visual
| ID | Título | Descrição | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF13** | Tecnologias Base | O web usa **React**, **TypeScript**, **Vite**, **Tailwind CSS** e **React Router**; o mobile usa **Flutter**; a API usa **Node.js/Express** e os dados ficam em **PostgreSQL** via `pg`. | Alta |
| **RNF14** | Proteção de Banco de Dados | Todas as consultas SQL devem usar parâmetros (`$1`, `$2`, ...) em vez de concatenar valores, evitando ataques de injeção de SQL (SQL Injection). Nas atualizações dinâmicas de perfil e de vaga, apenas colunas de uma lista permitida podem ser alteradas. | Alta |
| **RNF15** | Gestão de Sessões e Autorização | A sessão deve ser controlada por **JWT** assinado com o `JWT_SECRET` e com validade de 7 dias, enviado no cabeçalho `Authorization: Bearer`. A cada requisição a API confirma que a conta existe, está ativa e possui o perfil exigido pela rota. | Alta |
| **RNF16** | Identidade Visual | A interface deve seguir uma identidade visual consistente, com as fontes **DM Sans** e **Manrope** e a paleta de marca em azul (`#2563EB`) e roxo (`#7C3AED`), definidas em variáveis CSS e no Tailwind. | Média |
| **RNF17** | Feedback do Sistema | O sistema deve fornecer mensagens claras e objetivas em caso de erro, sucesso ou validação negada (ex: "E-mail ou senha incorretos." e "Você não tem permissão para esta ação."). Falhas de renderização são tratadas por uma tela de erro dedicada. | Média |
---

### 3.3 Regras de Negócio

#### Módulo de Contas, Acesso e Privacidade
| ID | Título | Regra / Condição de Execução |
| :--- | :--- | :--- | 
| **RN01** | Perfis de Cadastro Público | Apenas os perfis "Candidato" e "Empresa" podem ser criados pela tela de cadastro. Contas "Administrador" não são criadas por esse fluxo (são carregadas pelo seed ou diretamente no banco). | 
| **RN02** | Unicidade de E-mail | O e-mail identifica a conta e deve ser único, sendo normalizado em minúsculas. Uma tentativa de cadastro com e-mail existente é bloqueada com o aviso "Este e-mail já possui uma conta." | 
| **RN03** | Política de Senha | A senha deve ter no mínimo 6 caracteres, tanto no cadastro quanto na recuperação, e é armazenada apenas como hash bcrypt (RNF05). | 
| **RN04** | Bloqueio de Conta Desativada | Uma conta desativada (`active = false`) não pode fazer login nem acessar a API, mesmo que possua um token emitido antes da desativação, pois o status é verificado a cada requisição. | 
| **RN05** | Exclusividade de Privilégios por Perfil | Cada rota e ação é restrita ao seu perfil. Se um usuário tentar acessar uma rota de outro perfil, o front-end o redireciona para o início e a API responde com "Você não tem permissão para esta ação." | 
| **RN06** | Proteção de Auto-Bloqueio | O Administrador não pode desativar nem excluir a própria conta pelo painel administrativo. | 
| **RN07** | Visibilidade Restrita de Dados | A empresa só visualiza os perfis (e currículos) de candidatos que demonstraram interesse em alguma de suas vagas; o candidato só visualiza as empresas das vagas que respondeu; o Administrador visualiza todas as contas. | 
| **RN08** | Exclusão de Conta em Cascata | Ao excluir uma conta (pelo próprio usuário ou pelo Administrador), todos os dados relacionados são removidos (`ON DELETE CASCADE`): vagas, interesses, candidaturas, matches, mensagens e notificações. A exclusão de uma empresa remove também as suas vagas. | 
| **RN09** | Resposta Genérica na Recuperação | A recuperação de senha sempre retorna a mesma mensagem ("Se a conta existir, a senha de demonstração foi redefinida."), sem revelar se o e-mail está cadastrado. | 
---
#### Módulo de Vagas, Interesses e Candidaturas
| ID | Título | Regra / Condição de Execução |
| :--- | :--- | :--- | 
| **RN10** | Propriedade da Vaga | Somente a empresa dona da vaga pode editá-la, excluí-la, listar os seus interessados, responder a candidatos ou atualizar o status das candidaturas. Caso contrário, a API responde que a vaga ou a candidatura não foi encontrada. | 
| **RN11** | Campos Obrigatórios da Vaga | Título, área, localização, modalidade, nível, descrição e requisitos são obrigatórios. A modalidade deve ser "Remoto", "Híbrido" ou "Presencial". | 
| **RN12** | Vaga Inativa Indisponível | Apenas vagas ativas (`active = true`) são listadas para os candidatos e podem receber interesse. Vagas inativas continuam visíveis para a empresa dona e para o Administrador. | 
| **RN13** | Resposta Única por Vaga | Existe um único registro de resposta por candidato e vaga (chave primária composta). Uma nova resposta ("like" ou "skip") substitui a anterior e atualiza a data. O mesmo vale para a resposta da empresa a cada candidato por vaga. | 
| **RN14** | Interesse Gera Candidatura | Ao demonstrar interesse, o sistema cria a candidatura com o status "Enviada" (única por candidato e vaga) e notifica a empresa. Um novo interesse em uma vaga já respondida reinicia o status para "Enviada". A recusa não cria candidatura. | 
| **RN15** | Status Controlados de Candidatura | A candidatura só aceita os status "Enviada", "Em análise", "Em andamento", "Aprovada" e "Rejeitada". Apenas a empresa dona da vaga pode alterá-lo, e o candidato é notificado a cada mudança. | 
| **RN16** | Filtro de Salário Máximo | O filtro salarial exibe as vagas cujo teto (`salary_max`) é menor ou igual ao valor informado. Vagas sem teto salarial informado permanecem visíveis. | 
---
#### Módulo de Match, Comunicação e Compatibilidade
| ID | Título | Regra / Condição de Execução |
| :--- | :--- | :--- | 
| **RN17** | Match Exige Interesse Mútuo | O match só é criado quando existe "like" do candidato **e** "like" da empresa para a mesma vaga, em qualquer ordem. Existe no máximo um match por candidato e vaga, e ambos são notificados ("Novo match!"). | 
| **RN18** | Operação Atômica | O registro de interesse, a candidatura, as notificações e a criação do match ocorrem em uma única transação (`BEGIN`/`COMMIT`), com `ROLLBACK` em caso de erro, garantindo que não fiquem registros parciais. | 
| **RN19** | Chat Restrito ao Match | Somente os dois participantes de um match podem enviar e ler mensagens. Sem match, a conversa não existe ("Conversa não encontrada.") e o front-end informa que o chat só abre após um match. | 
| **RN20** | Limite de Mensagem | Cada mensagem deve ter de 1 a 2.000 caracteres (após remover espaços nas extremidades). O destinatário é notificado a cada nova mensagem. | 
| **RN21** | Notificação por Evento | Geram notificações: novo interesse do candidato (para a empresa), interesse da empresa (para o candidato), match (para ambos), atualização de candidatura (para o candidato) e nova mensagem (para o destinatário). Cada usuário só lê e marca como lida as suas próprias notificações. | 
| **RN22** | Cálculo de Compatibilidade | A pontuação (0 a 100) é a média ponderada de cinco critérios, conforme o detalhamento abaixo. É uma estimativa demonstrativa exibida nos clientes e recalculada no servidor para validar a criação de match. |
| **RN23** | Restauração da Demonstração | A restauração remove as contas de demonstração que não sejam de administrador (e-mails `@demo.jobkeep.local`) e as recria com os dados originais. As contas reais são preservadas. | 
---

#### Detalhamento do Cálculo de Compatibilidade (RN22)
| Critério | Peso | Regra de Pontuação |
| :--- | :--- | :--- |
| **Habilidades** | 35% | Percentual dos requisitos da vaga que correspondem a alguma habilidade do candidato, ignorando maiúsculas e acentos; exige que as palavras do requisito apareçam na habilidade. Sem requisitos, habilidades informadas valem 100; se o perfil não informar habilidades, o critério fica N/D. |
| **Experiência** | 25% | Razão entre os anos de experiência e os exigidos, limitada a 100. Considera o maior valor entre os anos informados e a união dos períodos cadastrados, sem contar períodos concomitantes duas vezes. O nível fornece os padrões (Estágio 0, Júnior 1, Pleno 3, Sênior 5, Especialista 7). Dados ausentes ficam N/D. |
| **Formação** | 15% | Sem requisito, formação informada vale 100; se o perfil não informar formação, o critério fica N/D. Com requisito, uma palavra com mais de 3 letras encontrada no perfil vale 100; sem correspondência vale 0. |
| **Pretensão salarial** | 15% | Oferta dentro da pretensão vale 100; sobreposição parcial é proporcional à faixa oferecida; sem sobreposição vale 0. Dados ausentes ficam N/D. |
| **Preferências** | 10% | Média da modalidade, área e localização informadas (compatível 100, incompatível 0; localização não se aplica a vagas remotas). Sem dados comparáveis fica N/D. |

Os pesos totalizam 100%. A nota é a soma das contribuições sobre o total de pesos; critérios N/D não somam pontos e a cobertura mostra quanto pôde ser avaliado. Para demonstrar interesse, o candidato precisa ter pelo menos 50% de compatibilidade com a vaga. Para criar um Match, além do interesse mútuo, o servidor exige pelo menos 50%. As implementações estão em `frontend/src/services/compatibility.ts`, `server/compatibility.js` e `mobile/lib/services/compatibility.dart`.

---

## 4. Estruturação do Banco de Dados 
O sistema utiliza um banco de dados relacional composto por 9 tabelas principais. As relações garantem a integridade referencial exigida pelas Regras de Negócio. Os identificadores são do tipo `UUID` (gerados por `gen_random_uuid()`) e o esquema completo está em `server/schema.sql`, escrito para poder ser executado repetidamente (`npm run db:migrate`) sem perda de dados.

> O modelo conceitual planejado para evoluções futuras prevê ainda habilidades normalizadas, conversas e outras entidades. Nesta etapa, as habilidades, experiências e formações do candidato são armazenadas na própria tabela `users`.

#### ENTIDADE: *`users`* (Candidatos, Empresas e Administradores)
*Armazena as credenciais de acesso e os dados de perfil de todos os tipos de conta.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único da conta. |
| *`name`* | TEXT | NOT NULL | Nome do usuário (ou do responsável, no caso de empresa). |
| *`email`* | TEXT | UNIQUE, NOT NULL | E-mail usado para o login, gravado em minúsculas (RN02). |
| *`password_hash`* | TEXT | NOT NULL | Senha criptografada com bcrypt (RNF05). |
| *`role`* | TEXT | NOT NULL, CHECK | Tipo da conta: 'candidate', 'company' ou 'admin' (RF03, RN05). |
| *`title`* | TEXT | NULL | Cargo ou título profissional do candidato. |
| *`location`* | TEXT | NULL | Localização do candidato ou da empresa. |
| *`phone`* | TEXT | NULL | Telefone para contato. |
| *`salary`* | TEXT | NULL | Pretensão salarial informada pelo candidato (RF06). |
| *`work_mode`* | TEXT | NULL | Modalidade preferida: Remoto, Híbrido, Presencial ou Indiferente. |
| *`preferred_areas`* | TEXT[] | NOT NULL, DEFAULT '{}' | Áreas de interesse do candidato. |
| *`bio`* | TEXT | NULL | Resumo profissional (candidato) ou descrição (empresa). |
| *`skills`* | TEXT[] | NOT NULL, DEFAULT '{}' | Habilidades do candidato, usadas na compatibilidade (RN22). |
| *`experience`* | TEXT | NULL | Tempo de experiência em texto livre (ex: "5 anos"). |
| *`education`* | TEXT | NULL | Formação principal em texto livre. |
| *`experience_items`* | JSONB | NOT NULL, DEFAULT '[]' | Lista de experiências (cargo, empresa, período e descrição). |
| *`education_items`* | JSONB | NOT NULL, DEFAULT '[]' | Lista de formações (curso, instituição, nível e período). |
| *`resume_name`* | TEXT | NULL | Nome do arquivo do currículo em PDF. |
| *`resume_mime_type`* | TEXT | NULL | Tipo MIME do currículo. |
| *`resume_size`* | INTEGER | NULL | Tamanho do currículo em bytes (limite de 1,5 MB, RF06). |
| *`resume_data_url`* | TEXT | NULL | Conteúdo do currículo codificado como data URL. |
| *`company_name`* | TEXT | NULL | Nome da empresa (contas 'company'). |
| *`website`* | TEXT | NULL | Site da empresa. |
| *`industry`* | TEXT | NULL | Setor de atuação da empresa. |
| *`company_size`* | TEXT | NULL | Porte da empresa (ex: "1–10 colaboradores"). |
| *`active`* | BOOLEAN | NOT NULL, DEFAULT TRUE | Define se a conta pode acessar o sistema (RN04, RN06). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora de criação da conta. |
---
#### ENTIDADE: *`jobs`* (Vagas)
*Armazena as oportunidades publicadas pelas empresas.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único da vaga. |
| *`company_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Empresa dona da vaga (RN08, RN10). |
| *`title`* | TEXT | NOT NULL | Título da vaga. |
| *`area`* | TEXT | NOT NULL | Área de atuação (ex: Design). |
| *`location`* | TEXT | NOT NULL | Localização da vaga. |
| *`mode`* | TEXT | NOT NULL, CHECK | Modalidade: 'Remoto', 'Híbrido' ou 'Presencial' (RN11). |
| *`level`* | TEXT | NOT NULL | Nível: Estágio, Júnior, Pleno, Sênior ou Especialista. |
| *`salary`* | TEXT | NOT NULL, DEFAULT '' | Faixa salarial em texto, para exibição (ex: "R$ 7.000 – R$ 10.000"). |
| *`salary_min`* | INTEGER | NULL | Salário mínimo numérico, usado na compatibilidade (RN22). |
| *`salary_max`* | INTEGER | NULL | Salário máximo numérico, usado no filtro e na compatibilidade (RN16, RN22). |
| *`education`* | TEXT | NULL | Formação desejada. |
| *`experience_years`* | INTEGER | NULL | Anos de experiência exigidos. |
| *`description`* | TEXT | NOT NULL | Descrição das responsabilidades. |
| *`requirements`* | TEXT | NOT NULL | Requisitos/habilidades separados por vírgula (RN22). |
| *`active`* | BOOLEAN | NOT NULL, DEFAULT TRUE | Define se a vaga está disponível para os candidatos (RN12). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora de publicação. |
---
#### ENTIDADE: *`interests`* (Respostas do Candidato às Vagas)
*Registra se o candidato demonstrou interesse ou recusou cada vaga.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`user_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Candidato que respondeu. |
| *`job_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Vaga respondida. A chave composta garante uma resposta por vaga (RN13). |
| *`action`* | TEXT | NOT NULL, CHECK | 'like' (interesse) ou 'skip' (recusa) (RF10). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da resposta. |
---
#### ENTIDADE: *`company_interests`* (Respostas da Empresa aos Candidatos)
*Registra se a empresa demonstrou interesse ou recusou cada candidato em uma vaga.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`company_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Empresa que respondeu. |
| *`candidate_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Candidato avaliado. |
| *`job_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Vaga em questão (RF11, RN13). |
| *`action`* | TEXT | NOT NULL, CHECK | 'like' (interesse) ou 'skip' (recusa). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da resposta. |
---
#### ENTIDADE: *`saved_jobs`* (Vagas Salvas)
*Armazena as vagas que o candidato salvou para consultar depois.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`user_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Candidato que salvou a vaga. |
| *`job_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Vaga salva (RF10). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora em que a vaga foi salva. |
---
#### ENTIDADE: *`applications`* (Candidaturas)
*Acompanha a situação de cada candidatura criada a partir de um interesse.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único da candidatura. |
| *`candidate_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Candidato que se candidatou. |
| *`job_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Vaga da candidatura. O par (`candidate_id`, `job_id`) é UNIQUE (RN14). |
| *`status`* | TEXT | NOT NULL, DEFAULT 'Enviada', CHECK | Etapa: 'Enviada', 'Em análise', 'Em andamento', 'Aprovada' ou 'Rejeitada' (RF14, RN15). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da candidatura. |
| *`updated_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da última mudança de etapa. |
---
#### ENTIDADE: *`matches`* (Interesse Mútuo)
*Registra o encontro entre candidato e empresa que se interessaram mutuamente por uma vaga.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único do match (e da conversa associada). |
| *`candidate_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Candidato do match. |
| *`company_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Empresa do match. |
| *`job_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Vaga que originou o match. O par (`candidate_id`, `job_id`) é UNIQUE (RF12, RN17). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora em que o match foi criado. |
---
#### ENTIDADE: *`messages`* (Mensagens do Chat)
*Armazena o histórico de conversa de cada match.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único da mensagem. |
| *`match_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Match (conversa) ao qual a mensagem pertence (RN19). |
| *`sender_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Usuário que enviou a mensagem. |
| *`content`* | TEXT | NOT NULL | Conteúdo da mensagem, de 1 a 2.000 caracteres (RN20, validado na API). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora do envio. |
---
#### ENTIDADE: *`notifications`* (Notificações)
*Armazena os avisos gerados pelos eventos do processo seletivo.*
| Campo | Tipo | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único da notificação. |
| *`user_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Usuário que recebe a notificação (RN21). |
| *`title`* | TEXT | NOT NULL | Título do aviso (ex: "Novo match!"). |
| *`message`* | TEXT | NOT NULL | Texto da notificação. |
| *`type`* | TEXT | NOT NULL, CHECK | Categoria: 'match', 'message', 'application', 'job' ou 'system' (RF16). |
| *`read`* | BOOLEAN | NOT NULL, DEFAULT FALSE | Indica se a notificação já foi lida. |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da notificação. |
---
#### Índices
Para acelerar as consultas mais frequentes, o esquema cria os seguintes índices:
| Índice | Tabela | Colunas |
| :--- | :--- | :--- |
| *`jobs_company_id_idx`* | `jobs` | `company_id` |
| *`jobs_active_created_idx`* | `jobs` | `active`, `created_at DESC` |
| *`interests_job_id_idx`* | `interests` | `job_id` |
| *`applications_job_id_idx`* | `applications` | `job_id` |
| *`matches_company_id_idx`* | `matches` | `company_id` |
| *`messages_match_created_idx`* | `messages` | `match_id`, `created_at` |
| *`notifications_user_created_idx`* | `notifications` | `user_id`, `created_at DESC` |
---

## 5. Diagramas 

###  5.1 Diagrama de Entidade-Relacionamento (MER)

O diagrama abaixo ilustra a estrutura das tabelas do banco de dados implementado (`server/schema.sql`) e os seus relacionamentos.

```mermaid
erDiagram
    %% Tabela de Usuários (Candidatos, Empresas e Administradores)
    USERS {
        uuid id PK "Identificador único"
        text name "Not Null"
        text email "Unique, Not Null"
        text password_hash "Not Null (bcrypt)"
        text role "candidate, company ou admin"
        text title "Cargo do candidato"
        text location ""
        text phone ""
        text salary "Pretensão salarial"
        text work_mode "Modalidade preferida"
        text[] preferred_areas "Default vazio"
        text bio ""
        text[] skills "Default vazio"
        text experience ""
        text education ""
        jsonb experience_items "Default lista vazia"
        jsonb education_items "Default lista vazia"
        text resume_name ""
        text resume_mime_type ""
        int resume_size "Bytes"
        text resume_data_url "PDF em data URL"
        text company_name ""
        text website ""
        text industry ""
        text company_size ""
        boolean active "Default True"
        timestamptz created_at "Default NOW"
    }

    %% Tabela de Vagas
    JOBS {
        uuid id PK "Identificador único"
        uuid company_id FK "ON DELETE CASCADE"
        text title "Not Null"
        text area "Not Null"
        text location "Not Null"
        text mode "Remoto, Híbrido ou Presencial"
        text level "Not Null"
        text salary "Texto de exibição"
        int salary_min ""
        int salary_max ""
        text education ""
        int experience_years ""
        text description "Not Null"
        text requirements "Not Null"
        boolean active "Default True"
        timestamptz created_at "Default NOW"
    }

    %% Resposta do candidato à vaga
    INTERESTS {
        uuid user_id PK, FK "Candidato"
        uuid job_id PK, FK "Vaga"
        text action "like ou skip"
        timestamptz created_at "Default NOW"
    }

    %% Resposta da empresa ao candidato
    COMPANY_INTERESTS {
        uuid company_id PK, FK "Empresa"
        uuid candidate_id PK, FK "Candidato"
        uuid job_id PK, FK "Vaga"
        text action "like ou skip"
        timestamptz created_at "Default NOW"
    }

    %% Vagas salvas pelo candidato
    SAVED_JOBS {
        uuid user_id PK, FK "Candidato"
        uuid job_id PK, FK "Vaga"
        timestamptz created_at "Default NOW"
    }

    %% Candidaturas
    APPLICATIONS {
        uuid id PK "Identificador único"
        uuid candidate_id FK "Unique com job_id"
        uuid job_id FK "Unique com candidate_id"
        text status "Enviada, Em análise, Em andamento, Aprovada ou Rejeitada"
        timestamptz created_at "Default NOW"
        timestamptz updated_at "Default NOW"
    }

    %% Matches (interesse mútuo)
    MATCHES {
        uuid id PK "Identificador único"
        uuid candidate_id FK "Unique com job_id"
        uuid company_id FK "Empresa"
        uuid job_id FK "Unique com candidate_id"
        timestamptz created_at "Default NOW"
    }

    %% Mensagens do chat
    MESSAGES {
        uuid id PK "Identificador único"
        uuid match_id FK "Conversa"
        uuid sender_id FK "Remetente"
        text content "Not Null, 1 a 2000 caracteres"
        timestamptz created_at "Default NOW"
    }

    %% Notificações
    NOTIFICATIONS {
        uuid id PK "Identificador único"
        uuid user_id FK "Destinatário"
        text title "Not Null"
        text message "Not Null"
        text type "match, message, application, job ou system"
        boolean read "Default False"
        timestamptz created_at "Default NOW"
    }

    %% Relações (Cardinalidade)
    USERS ||--o{ JOBS : "publica"
    USERS ||--o{ INTERESTS : "registra"
    JOBS ||--o{ INTERESTS : "recebe"
    USERS ||--o{ COMPANY_INTERESTS : "empresa avalia"
    USERS ||--o{ COMPANY_INTERESTS : "candidato avaliado"
    JOBS ||--o{ COMPANY_INTERESTS : "referente_a"
    USERS ||--o{ SAVED_JOBS : "salva"
    JOBS ||--o{ SAVED_JOBS : "e_salva_em"
    USERS ||--o{ APPLICATIONS : "possui"
    JOBS ||--o{ APPLICATIONS : "recebe"
    USERS ||--o{ MATCHES : "participa"
    JOBS ||--o{ MATCHES : "gera"
    MATCHES ||--o{ MESSAGES : "contem"
    USERS ||--o{ MESSAGES : "envia"
    USERS ||--o{ NOTIFICATIONS : "recebe"

```
---
### 5.2 Diagrama de Casos de Uso

O diagrama abaixo ilustra as interações entre os usuários do sistema (Candidato, Empresa e Administrador) e as principais funcionalidades do JobKeep. Diferente de um sistema com hierarquia de perfis, os três atores são independentes: cada um acessa apenas o seu conjunto de casos de uso. O diagrama também demonstra as dependências entre os casos de uso (Includes e Extends), como a geração de candidatura, match e notificações.

```mermaid
flowchart LR
    %% Atores
    Candidato["Candidato (Profissional)"]
    Empresa["Empresa"]
    Admin["Administrador (Adm)"]

    %% Sistema JobKeep (Fronteira)
    subgraph JobKeep - Plataforma de Recrutamento
        direction TB

        %% Casos de Uso - Acesso e Conta
        UC01([Cadastrar Conta])
        UC02([Fazer Login e Logout])
        UC03([Recuperar Senha - Simulado])
        UC17([Exportar Dados e Excluir Conta])

        %% Casos de Uso - Perfil
        UC04([Gerenciar Perfil])
        UC05([Anexar Currículo PDF])

        %% Casos de Uso - Candidato
        UC06([Explorar e Filtrar Vagas])
        UC07([Consultar Compatibilidade])
        UC08([Demonstrar Interesse ou Recusar Vaga])
        UC09([Salvar Vaga])
        UC10([Acompanhar Candidaturas])

        %% Casos de Uso - Empresa
        UC11([Gerenciar Vagas])
        UC12([Consultar Candidatos Interessados])
        UC13([Responder ao Candidato])
        UC14([Atualizar Etapa da Candidatura])

        %% Casos de Uso - Comunicação
        UC15([Conversar no Chat])
        UC16([Consultar Notificações])

        %% Casos de Uso - Administração
        UC18([Ativar, Desativar e Excluir Contas])
        UC19([Excluir Vagas])
        UC20([Restaurar Dados de Demonstração])

        %% Casos de Uso - Suporte do Sistema
        UC21([Registrar Candidatura])
        UC22([Gerar Match por Interesse Mútuo])
        UC23([Gerar Notificação])
    end

    %% Associações do Candidato
    Candidato --- UC01
    Candidato --- UC02
    Candidato --- UC03
    Candidato --- UC04
    Candidato --- UC05
    Candidato --- UC06
    Candidato --- UC07
    Candidato --- UC08
    Candidato --- UC09
    Candidato --- UC10
    Candidato --- UC15
    Candidato --- UC16
    Candidato --- UC17

    %% Associações da Empresa
    Empresa --- UC01
    Empresa --- UC02
    Empresa --- UC03
    Empresa --- UC04
    Empresa --- UC11
    Empresa --- UC12
    Empresa --- UC13
    Empresa --- UC14
    Empresa --- UC15
    Empresa --- UC16
    Empresa --- UC17

    %% Associações do Administrador
    Admin --- UC02
    Admin --- UC16
    Admin --- UC17
    Admin --- UC18
    Admin --- UC19
    Admin --- UC20

    %% Relacionamentos de Inclusão (Regras de Negócio)
    UC05 -. "«extend»\n(Opcional)" .-> UC04
    UC06 -. "«include»\n(Exibe a pontuação)" .-> UC07
    UC08 -. "«include»\n(Se houver interesse)" .-> UC21
    UC08 -. "«include»\n(Verifica interesse mútuo)" .-> UC22
    UC13 -. "«include»\n(Verifica interesse mútuo)" .-> UC22
    UC15 -. "«include»\n(Exige match)" .-> UC22
    UC08 -. "«include»\n(Notifica a empresa)" .-> UC23
    UC13 -. "«include»\n(Notifica o candidato)" .-> UC23
    UC14 -. "«include»\n(Notifica o candidato)" .-> UC23
    UC15 -. "«include»\n(Notifica o destinatário)" .-> UC23
    UC22 -. "«include»\n(Notifica ambos)" .-> UC23
```
---
### 5.3 Diagrama de Classes

O diagrama de classes abaixo ilustra a estrutura das entidades do sistema, os seus atributos (variáveis) e os seus métodos principais (funções). Também demonstra as relações de multiplicidade entre as classes (ex: Uma Vaga pode ter várias Candidaturas) e o serviço de cálculo de compatibilidade (`services/compatibility.ts`). Na implementação, os três perfis (Candidato, Empresa e Administrador) compartilham a mesma tabela `users`, diferenciados pelo atributo `role`.

```mermaid
classDiagram
    %% Relações entre as Classes (Multiplicidade)
    Usuario "1" -- "*" Vaga : publica >
    Usuario "1" -- "*" Interesse : registra >
    Vaga "1" -- "*" Interesse : recebe >
    Usuario "1" -- "*" InteresseEmpresa : avalia >
    Vaga "1" -- "*" InteresseEmpresa : referente_a >
    Usuario "*" -- "*" Vaga : salva >
    Usuario "1" -- "*" Candidatura : possui >
    Vaga "1" -- "*" Candidatura : recebe >
    Usuario "1" -- "*" Match : participa >
    Vaga "1" -- "*" Match : gera >
    Match "1" -- "*" Mensagem : contem >
    Usuario "1" -- "*" Mensagem : envia >
    Usuario "1" -- "*" Notificacao : recebe >
    CompatibilidadeService ..> Usuario : le perfil
    CompatibilidadeService ..> Vaga : le requisitos

    %% Classe Usuario
    class Usuario {
        -String id
        -String name
        -String email
        -String password_hash
        -String role
        -boolean active
        -String title
        -String location
        -String phone
        -String salary
        -String work_mode
        -String[] preferred_areas
        -String[] skills
        -String bio
        -String company_name
        -DateTime created_at
        +cadastrar(nome, email, senha, role) void
        +autenticar(email, senha) bool
        +recuperarSenha(email, novaSenha) void
        +atualizarPerfil() void
        +anexarCurriculo(pdf) void
        +exportarDados() void
        +excluirConta() void
        +alterarStatusAcesso(active) void
    }

    %% Classe Vaga
    class Vaga {
        -String id
        -String company_id
        -String title
        -String area
        -String location
        -String mode
        -String level
        -String salary
        -int salary_min
        -int salary_max
        -String education
        -int experience_years
        -String description
        -String requirements
        -boolean active
        -DateTime created_at
        +publicar() void
        +editar() void
        +excluir() void
        +listarInteressados() List
    }

    %% Classe Interesse (resposta do candidato)
    class Interesse {
        -String user_id
        -String job_id
        -String action
        -DateTime created_at
        +registrar(acao) void
    }

    %% Classe InteresseEmpresa (resposta da empresa)
    class InteresseEmpresa {
        -String company_id
        -String candidate_id
        -String job_id
        -String action
        -DateTime created_at
        +registrar(candidatoId, acao) void
    }

    %% Classe Candidatura
    class Candidatura {
        -String id
        -String candidate_id
        -String job_id
        -String status
        -DateTime created_at
        -DateTime updated_at
        +criar() void
        +atualizarStatus(status) void
    }

    %% Classe Match
    class Match {
        -String id
        -String candidate_id
        -String company_id
        -String job_id
        -DateTime created_at
        +criarSeMutuo() Match
    }

    %% Classe Mensagem
    class Mensagem {
        -String id
        -String match_id
        -String sender_id
        -String content
        -DateTime created_at
        +enviar(conteudo) void
    }

    %% Classe Notificacao
    class Notificacao {
        -String id
        -String user_id
        -String title
        -String message
        -String type
        -boolean read
        -DateTime created_at
        +gerar(evento) void
        +marcarComoLida() void
        +marcarTodasComoLidas() void
    }

    %% Serviço de Compatibilidade
    class CompatibilidadeService {
        +calcularCompatibilidade(candidato, vaga) Resultado
    }

```
---
### 5.4 Diagrama de Fluxo 

O fluxograma abaixo detalha o processo de **Interesse, Match e Conversa**, que é o núcleo da plataforma. Ele demonstra as validações de regras de negócio (RN) que o sistema realiza no back-end (API Express) para garantir a integridade da operação: a vaga precisa estar ativa, o match só nasce de interesse mútuo e o chat só é liberado após o match.

```mermaid
flowchart TD

    %% Fase 1: Interesse do Candidato
    A([Início: Candidato avalia uma vaga]):::startEnd --> B{Vaga ativa?}:::decision

    B -- Não --> C[Bloquear Ação: Exibir Erro RN12]:::error --> Z([Fim da Operação]):::startEnd
    B -- Sim --> D{Demonstra<br>interesse?}:::decision

    D -- Não --> E[Registrar Recusa skip RN13]:::process --> Z
    D -- Sim --> F[Registrar Interesse like RN13]:::process

    %% Efetivação do Interesse
    F --> G[Criar Candidatura Enviada RN14]:::process
    G --> H[Notificar a Empresa: Novo Interesse RN21]:::process
    H --> I{Empresa já demonstrou<br>interesse no candidato?}:::decision

    I -- Não --> J([Fim: Aguardando Resposta da Empresa]):::startEnd
    I -- Sim --> P

    %% Fase 2: Análise da Empresa
    J -. "Mais tarde..." .-> K([Início: Empresa analisa os interessados]):::startEnd
    K --> L{Demonstra<br>interesse?}:::decision

    L -- Não --> M[Registrar Recusa skip RN13]:::process --> Z2([Fim da Operação]):::startEnd
    L -- Sim --> N[Registrar Interesse da Empresa RN13]:::process
    N --> N2[Notificar o Candidato RN21]:::process
    N2 --> O{Interesse mútuo?<br>like do candidato + like da empresa}:::decision

    O -- Não --> Z2
    O -- Sim --> P[Criar Match único por candidato e vaga RN17]:::process

    %% Efetivação do Match e Chat
    P --> Q[Notificar Candidato e Empresa: Novo Match RN21]:::process
    Q --> R[Liberar o Chat RN19]:::process
    R --> S[Enviar Mensagem de 1 a 2000 caracteres RN20]:::process
    S --> T[Notificar o Destinatário RN21]:::process
    T --> U([Fim: Conversa em Andamento]):::startEnd

    %% Acompanhamento da candidatura
    K -. "A qualquer momento" .-> V[Atualizar Etapa da Candidatura RN15]:::process
    V --> W[Notificar o Candidato RN21]:::process
    W --> X([Fim: Candidato Acompanha o Status]):::startEnd

    %% Estilos
    classDef startEnd fill:#2563eb,stroke:#1d4ed8,color:#ffffff;
    classDef decision fill:#fef3c7,stroke:#d97706,color:#78350f;
    classDef process fill:#eff6ff,stroke:#2563eb,color:#1e3a8a;
    classDef error fill:#fee2e2,stroke:#dc2626,color:#7f1d1d;

```
---

## 6. Referência Complementar

#### 6.1 Estrutura do Projeto

```text
JobKeep/
|-- frontend/                 # Aplicação web React + TypeScript + Vite
|   |-- public/               # Logotipos e favicon
|   |-- src/
|   |   |-- components/       # Layout, componentes de interface e match
|   |   |-- pages/            # Login, perfis, vagas, candidaturas, chat e admin
|   |   |-- services/         # Compatibilidade e normalização
|   |   |-- api.ts            # Cliente HTTP do frontend
|   |   |-- main.tsx          # Rotas e protecao por perfil
|   |   |-- store.tsx         # Estado global conectado a API
|   |   `-- styles.css        # Estilos globais
|   |-- index.html
|   |-- vite.config.ts        # Proxy /api -> API
|   |-- tailwind.config.js
|   `-- tsconfig*.json
|-- mobile/                   # Aplicativo Flutter para Android e iOS
|   |-- android/
|   |-- ios/
|   |-- lib/
|   |   |-- data/             # Cliente HTTP e sessão segura
|   |   |-- screens/          # Acesso, vagas, candidatos, perfil e chat
|   |   |-- services/         # Compatibilidade
|   |   `-- app.dart
|   |-- test/                 # Testes de widgets e compatibilidade
|   `-- pubspec.yaml
|-- server/                   # API Express, migrações e PostgreSQL
|-- .env.example
|-- package.json              # Scripts web/API e dependências Node
`-- README.md
```

O app mobile e o frontend web usam a mesma API Express e o mesmo PostgreSQL. O mobile guarda o token de sessão no armazenamento seguro do dispositivo.

**Scripts disponíveis na raiz**

| Comando | Descrição |
| :--- | :--- |
| `npm run dev` | Inicia o frontend (Vite) em `http://localhost:5173`. |
| `npm run dev:api` | Inicia a API em `http://localhost:3001` com recarga automática (`node --watch`). |
| `npm run build` | Verifica os tipos e gera a compilação de produção do frontend. |
| `npm test` | Executa testes de compatibilidade da API. |
| `npm run preview` | Serve localmente a compilação de produção do frontend. |
| `npm run db:migrate` | Cria ou atualiza as tabelas a partir de `server/schema.sql`. |
| `npm run db:seed` | Carrega as contas e vagas de demonstração. |

**Scripts do app mobile** (execute dentro de `mobile/`)

| Comando | Descrição |
| :--- | :--- |
| `flutter pub get` | Instala dependências Flutter. |
| `flutter analyze` | Analisa estaticamente o código Dart. |
| `flutter test` | Executa testes de widgets e unidade. |
| `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3001/api/` | Inicia no emulador Android conectado à API local. |
| `flutter build apk --dart-define=API_BASE_URL=https://SUA-API/api/` | Gera APK para distribuição, usando API HTTPS. |

---
#### 6.2 Endpoints da API
Todas as rotas têm o prefixo `/api`. As rotas protegidas exigem o cabeçalho `Authorization: Bearer <token>`, obtido no login ou no cadastro. Os erros retornam um JSON no formato `{ "error": "mensagem" }`, com os códigos `400` (validação), `401` (sessão inválida), `403` (sem permissão ou conta desativada), `404` (não encontrado), `409` (e-mail já cadastrado) e `503` (falha de acesso ao banco).

| Método | Rota | Perfil | Descrição | Requisito |
| :--- | :--- | :--- | :--- | :--- |
| GET | `/health` | Público | Verifica a conexão da API com o banco. | — |
| POST | `/auth/register` | Público | Cria uma conta de candidato ou empresa e retorna o token. | RF01, RF02 |
| POST | `/auth/login` | Público | Autentica e retorna o token e o usuário. | RF03 |
| POST | `/auth/recover` | Público | Redefine a senha (simulação, sem e-mail). | RF04 |
| GET | `/bootstrap` | Autenticado | Carrega os dados visíveis ao usuário (vagas, interesses, candidaturas, matches, mensagens e notificações). | RN07 |
| PATCH | `/me` | Autenticado | Atualiza o perfil (inclusive o currículo). | RF05, RF06, RF07 |
| POST | `/me/resume/analyze` | Candidato autenticado | Analisa um currículo PDF com IA e retorna informações estruturadas para preenchimento automático. Requer `GEMINI_API_KEY` na API. | RF06 |
| DELETE | `/me` | Autenticado | Exclui a própria conta e os dados relacionados. | RF17 |
| POST | `/jobs` | Empresa | Cria uma vaga. | RF08 |
| PUT | `/jobs/:id` | Empresa | Edita uma vaga própria. | RF08 |
| DELETE | `/jobs/:id` | Empresa | Exclui uma vaga própria. | RF08 |
| PUT | `/jobs/:id/interest` | Candidato | Registra interesse (`like`) ou recusa (`skip`); cria candidatura e match, se mútuo. | RF10, RF12 |
| PUT | `/jobs/:id/saved` | Candidato | Salva a vaga. | RF10 |
| DELETE | `/jobs/:id/saved` | Candidato | Remove a vaga dos salvos. | RF10 |
| PUT | `/jobs/:id/company-interest` | Empresa | Registra interesse ou recusa em um candidato; cria match, se mútuo. | RF11, RF12 |
| GET | `/jobs/:id/interested` | Empresa | Lista os candidatos interessados em uma vaga própria. | RF11 |
| PATCH | `/applications/:id` | Empresa | Atualiza o status da candidatura. | RF14 |
| POST | `/matches/:id/messages` | Autenticado | Envia uma mensagem em um match do qual participa. | RF13 |
| PATCH | `/notifications/:id/read` | Autenticado | Marca uma notificação como lida. | RF16 |
| POST | `/notifications/read-all` | Autenticado | Marca todas as notificações como lidas. | RF16 |
| GET | `/admin/overview` | Administrador | Lista todas as contas e vagas e retorna `matchCount` global. | RF18 |
| PATCH | `/admin/users/:id/active` | Administrador | Ativa ou desativa uma conta (exceto a própria). | RF18, RN06 |
| DELETE | `/admin/users/:id` | Administrador | Exclui uma conta (exceto a própria). | RF18, RN06 |
| DELETE | `/admin/jobs/:id` | Administrador | Exclui uma vaga. | RF18 |
| POST | `/admin/demo/restore` | Administrador | Restaura os dados de demonstração. | RF18, RN23 |

---
#### 6.3 Limitações Conhecidas e Próximos Passos
Este projeto é um protótipo demonstrativo. Os pontos abaixo devem ser tratados antes de qualquer uso em produção:

* **Recuperação de senha sem verificação (RF04):** a rota `/auth/recover` redefine a senha de qualquer e-mail informado, sem confirmar a titularidade. Em produção, deve ser substituída por um fluxo com token temporário enviado por e-mail.
* **Sessão no navegador (RNF15):** o token JWT fica no `localStorage` e não há revogação nem renovação (validade de 7 dias). A desativação da conta, porém, é verificada a cada requisição (RN04).
* **Currículo no banco (RF06):** o PDF é guardado como data URL em uma coluna de texto, e o tipo e o tamanho (1,5 MB) são validados apenas no frontend; a API limita o corpo da requisição a 3 MB. Uma evolução natural é usar armazenamento de arquivos com validação no servidor.
* **Carga de dados (RNF08):** após cada ação o frontend recarrega todos os dados do usuário via `/bootstrap`, o que inclui os currículos disponíveis. Isso é adequado para a demonstração, mas deve ser otimizado (paginação e carregamento sob demanda) para um volume maior.
* **Painel administrativo (RF18):** exibe a contagem global de matches e permite gerenciar contas e excluir vagas. Ainda não há controle para ativar/desativar vagas.
* **Qualidade e operação (RNF03, RNF12):** há testes iniciais de compatibilidade da API e testes Flutter, mas ainda falta ampliar a cobertura dos fluxos completos. Também não há limitação de requisições (rate limiting) nem backup automatizado do PostgreSQL. Várias dependências usam a versão `latest` no `package.json` (o `package-lock.json` fixa as versões instaladas).
* **Ambiente (RNF06):** a API e o frontend usam HTTP em desenvolvimento; em produção é necessário HTTPS, além de variáveis de ambiente seguras e um `JWT_SECRET` forte.
* **Evolução do mobile (RNF04):** o app inclui acesso, vagas, interesses e recusas, perfis, candidaturas, matches, chat, notificações consultadas na API, exportação de perfil e administração. As notificações não são push; envio real de e-mails e entidades normalizadas permanecem pendentes.
