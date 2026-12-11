# JobKeep - Plataforma de Recrutamento e ConexÃ£o entre Talentos e Empresas

O **JobKeep** Ã© uma plataforma com frontend web em **React** e **TypeScript**, aplicativo mobile em **Flutter** e API em **Node.js/Express**. Ela aproxima profissionais e empresas por meio de oportunidades alinhadas a habilidades, experiÃªncia e preferÃªncias de trabalho.

A plataforma permite realizar as operaÃ§Ãµes essenciais de um processo seletivo: cadastro e perfil de candidatos e empresas, publicaÃ§Ã£o e gerenciamento de vagas, recomendaÃ§Ã£o de oportunidades por uma estimativa de compatibilidade, demonstraÃ§Ã£o de interesse, criaÃ§Ã£o de **match** quando o interesse Ã© mÃºtuo, chat entre as partes, acompanhamento de candidaturas e notificaÃ§Ãµes. Os dados sÃ£o persistidos em um banco **PostgreSQL**, acessado por uma API **Express** protegida por autenticaÃ§Ã£o **JWT**.

---

## Deploy (Vercel + Render)

O repositÃ³rio inclui `render.yaml` para criar a API Express e o PostgreSQL no Render. O frontend fica na Vercel e encaminha `/api/*` Ã  API. Para conectar suas contas:

1. Envie este projeto para um repositÃ³rio GitHub privado ou pÃºblico. NÃ£o inclua `.env`; ele jÃ¡ estÃ¡ ignorado pelo Git.
2. No Render, escolha **New â†’ Blueprint**, conecte o GitHub e selecione este repositÃ³rio. O Blueprint usa `render.yaml` para criar `jobkeep-api` e `jobkeep-db`. Selecione o plano desejado; o arquivo estÃ¡ como `free` para facilitar a primeira publicaÃ§Ã£o.
3. No serviÃ§o `jobkeep-api`, defina `WEB_ORIGIN` com a URL final da Vercel, sem barra no final. Se usar o Gemini, cadastre `GEMINI_API_KEY` como segredo no painel do Render. A API cria/atualiza as tabelas ao iniciar.
4. Na Vercel, escolha **Add New â†’ Project**, conecte o mesmo GitHub e importe o repositÃ³rio. Mantenha **Root Directory** como `.`. Configure **Build Command** `npm run build` e **Output Directory** `frontend/dist`.
5. O arquivo `vercel.json` encaminha `/api/*` para `https://jobkeep-api.onrender.com`. Depois de criar o serviÃ§o Render, substitua `jobkeep-api` nesse arquivo se o nome/URL do serviÃ§o for diferente. FaÃ§a commit e push para disparar novo deploy.
6. No painel da Vercel, adicione `VITE_API_BASE_URL=/api` para Production, Preview e Development; entÃ£o redeploy. O valor padrÃ£o jÃ¡ Ã© `/api`, entÃ£o isso Ã© opcional.
7. Copie a URL final do site Vercel (ex.: `https://jobkeep.vercel.app`) para `WEB_ORIGIN` no Render e salve. Se a URL `*.vercel.app` mudar, atualize `WEB_ORIGIN` e o destino do rewrite.
8. Teste `https://SUA-API.onrender.com/api/health` (deve retornar `status: ok` e `database: connected`), depois faÃ§a login e teste o site.

### Carregar vagas e empresas de demonstracao no Render

Depois de enviar o codigo atualizado ao GitHub e aguardar o deploy do Render, rode na raiz do projeto:

```powershell
.\scripts\seed-render.ps1
```

Cole a External Database URL do PostgreSQL do Render quando solicitado; a digitacao fica oculta. O script adiciona empresas e vagas sem apagar os registros existentes. Todas as contas demonstrativas usam a senha `JobKeep123!`.

Para primeira publicaÃ§Ã£o, suba o repositÃ³rio ao GitHub pelo terminal (`git add .`, `git commit -m "Prepare production deployment"`, `git push`) ou pelo GitHub Desktop. No Render, autorize o acesso do GitHub Ã  conta e dÃª acesso ao repositÃ³rio JobKeep; repita na Vercel. As duas plataformas fazem deploy automÃ¡tico dos prÃ³ximos pushes na branch principal.

**Mobile:** gere o app usando a URL HTTPS pÃºblica da API:

```bash
cd mobile
flutter build apk --dart-define=API_BASE_URL=https://SUA-API.onrender.com/api/
```

O Free do Render pode suspender serviÃ§os sem trÃ¡fego e o banco gratuito expira; para manter o app disponÃ­vel e preservar dados, escolha instÃ¢ncias pagas e configure backups. NÃ£o use as contas/dados de demonstraÃ§Ã£o em produÃ§Ã£o. O login de recuperaÃ§Ã£o Ã© demonstrativo e nÃ£o comprova a titularidade do e-mail.

## Como Executar o Projeto Localmente

Para rodar o projeto web e a API, instale **Node.js** (com npm) e **PostgreSQL**. O aplicativo Flutter tambÃ©m pode ser executado no Android ou iOS com o Flutter SDK instalado.

### PrÃ©-Requisitos 
* **Node.js** (v20.19 ou superior, ou v22.12 ou superior) e **npm**.
* **PostgreSQL** (v13 ou superior, pois o esquema utiliza `gen_random_uuid()`) instalado e em execuÃ§Ã£o na porta `5432` (padrÃ£o).
* **Git** instalado na mÃ¡quina.
* Para o app: **Flutter SDK** (Dart 3.8+) e Android Studio/Android SDK; para iOS, macOS com Xcode.

### Passo 1: Clonar o RepositÃ³rio

Abra o terminal e execute:
```bash
# Clone este repositÃ³rio
git clone https://github.com/GabrielQueiroz31/JobKeep.git

# Acesse a pasta do projeto
cd JobKeep
```

### Passo 2: Criar o Banco de Dados

Diferente de um projeto com dump, o JobKeep cria a estrutura das tabelas por **migraÃ§Ã£o** (`server/schema.sql`, executada pelo script `npm run db:migrate`). Nesta etapa sÃ³ Ã© necessÃ¡rio criar o banco vazio no PostgreSQL:

* 1 - Abra o terminal (Prompt de Comando, PowerShell ou Terminal).

* 2 - Conecte-se ao PostgreSQL usando o seu usuÃ¡rio (geralmente `postgres`):
```bash
psql -U postgres
```
* 3 - Crie o banco de dados. Se ele jÃ¡ existir de testes anteriores e vocÃª quiser recomeÃ§ar do zero, apague-o antes (**atenÃ§Ã£o: isso remove todos os dados**). Dentro do terminal interativo do `psql`, digite:
```
DROP DATABASE IF EXISTS jobkeep;
CREATE DATABASE jobkeep;
\q
```

### Passo 3: Configurar as VariÃ¡veis de Ambiente e Instalar as DependÃªncias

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

| VariÃ¡vel | ObrigatÃ³ria | PadrÃ£o | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| `PGHOST` | NÃ£o | `127.0.0.1` | EndereÃ§o do servidor PostgreSQL. |
| `PGPORT` | NÃ£o | `5432` | Porta do PostgreSQL. |
| `PGDATABASE` | NÃ£o | `jobkeep` | O mesmo nome que criou no Passo 2. |
| `PGUSER` | NÃ£o | `postgres` | O seu usuÃ¡rio do PostgreSQL. |
| `PGPASSWORD` | **Sim** | â€” | A senha do usuÃ¡rio PostgreSQL configurado em `PGUSER`. |
| `JWT_SECRET` | **Sim** | â€” | Chave aleatÃ³ria usada para assinar sessÃµes. A API **nÃ£o inicia** sem ela. |
| `API_PORT` | NÃ£o | `3001` | Porta da API. Se alterar, ajuste tambÃ©m o `proxy` em `frontend/vite.config.ts`. |
| `WEB_ORIGIN` | NÃ£o | `http://localhost:5173` | Origem do frontend permitida pelo CORS. |
| `GEMINI_API_KEY` | Para importar PDF | -- | Chave privada da API usada no backend para analisar currÃ­culos. Nunca coloque esta chave no frontend. |
| `GEMINI_MODEL` | NÃ£o | `gemini-3.5-flash-lite` | Modelo usado na extraÃ§Ã£o do PDF. |
| `PGSSL` | NÃ£o | `false` | Defina como `true` para conectar ao PostgreSQL com SSL. |

* 3 - Preencha `PGPASSWORD` com a senha do PostgreSQL e gere uma chave aleatÃ³ria para `JWT_SECRET`. No Windows PowerShell, use:
```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```
Copie o resultado para `JWT_SECRET` no `.env`. O `.env` Ã© local e ignorado pelo Git; nÃ£o compartilhe senhas nem chaves secretas.

* 4 - Instale as dependÃªncias:
```bash
npm install
```

### Passo 4: Criar as Tabelas e Carregar os Dados de DemonstraÃ§Ã£o

Com o `.env` configurado, execute a migraÃ§Ã£o para criar (ou atualizar) as tabelas:
```bash
npm run db:migrate
```
O terminal deve exibir `Esquema JobKeep criado/atualizado com sucesso.` Em seguida, carregue as contas e vagas fictÃ­cias de demonstraÃ§Ã£o (opcional, mas recomendado):
```bash
npm run db:seed
```

### Passo 5: Iniciar a API e o site

Abra **dois terminais** na raiz do projeto e mantenha ambos abertos.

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
A API fica em `http://localhost:3001`. Para conferir se ela estÃ¡ conectada ao banco, acesse `http://localhost:3001/api/health`, que deve responder `{"status":"ok","database":"connected"}`. Se a resposta indicar falha, confira o `PGPASSWORD` no `.env` e reinicie a API.

Para validar a compilaÃ§Ã£o de produÃ§Ã£o do frontend:
```bash
npm run build
```

### Executar o aplicativo mobile

O app estÃ¡ em `mobile/` e usa a mesma API e o mesmo PostgreSQL. Mantenha a API (`npm run dev:api`) rodando e abra outro terminal na raiz do projeto. Para um emulador Android:

```bash
cd mobile
flutter pub get
flutter run -v
```

`10.0.2.2` Ã© o endereÃ§o do computador visto pelo emulador padrÃ£o do Android Studio (AVD). Em emuladores de terceiros (como **BlueStacks**, Nox ou LDPlayer) ou em um celular fÃ­sico Android/iOS na mesma rede, `10.0.2.2` pode nÃ£o alcanÃ§ar a API; nesse caso, descubra o IPv4 da sua mÃ¡quina (`ipconfig` no Windows) e passe na inicializaÃ§Ã£o:

```bash
flutter run --dart-define=API_BASE_URL=http://SEU_IP_LOCAL:3001/api/
```

Para o simulador iOS, use `http://127.0.0.1:3001/api/`. Em produÃ§Ã£o, configure uma URL HTTPS. Os tokens mobile ficam no armazenamento seguro do dispositivo.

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
| **Empresa (tecnologia)** | `marcos@demo.jobkeep.local` |
| **Empresa (saude)** | `carla@demo.jobkeep.local` |
| **Empresa (logistica)** | `diego@demo.jobkeep.local` |
| **Empresa (juridico)** | `beatriz@demo.jobkeep.local` |
| **Empresa (RH)** | `paula@demo.jobkeep.local` |
```

### Passo 6: InformaÃ§Ãµes de Entrada
Utilize essas informaÃ§Ãµes para entrar no sistema (disponÃ­veis apÃ³s o `npm run db:seed`). Todas as contas de demonstraÃ§Ã£o usam a mesma senha.

| Perfil | E-mail |
| :--- | :--- |
| **Candidato** | `mariana@demo.jobkeep.local` |
| **Candidato** (sem match inicial) | `rafael@demo.jobkeep.local` |
| **Empresa** | `ana@demo.jobkeep.local` |
| **Administrador** | `admin@demo.jobkeep.local` |

**Senha**: `JobKeep123!`

> **Roteiro rÃ¡pido para testar o match:** entre como **Ana (Empresa)**, acesse *Candidatos*, selecione a vaga **UX Researcher Pleno** e demonstre interesse em **Rafael**. Como ele jÃ¡ havia demonstrado interesse na vaga, o match Ã© criado e o chat Ã© liberado para as duas contas. O match entre Mariana e Ana jÃ¡ existe nos dados de demonstraÃ§Ã£o.

### Compatibilidade, salÃ¡rio e confirmaÃ§Ã£o de Match

O percentual usa pesos de **35% para habilidades**, **25% para experiÃªncia**, **15% para formaÃ§Ã£o**, **15% para salÃ¡rio** e **10% para preferÃªncias**. O peso total Ã© 100%; quando um dado do perfil nÃ£o foi informado, o critÃ©rio aparece como â€œN/Dâ€ e conta provisoriamente como neutro (50%), com a cobertura do cÃ¡lculo indicada na tela. Assim, informaÃ§Ãµes ausentes nÃ£o viram automaticamente reprovaÃ§Ã£o, e um perfil completo que atende aos requisitos pode chegar a 100%.

Candidatos e empresas podem informar faixas salariais mÃ­nima e mÃ¡xima. A pontuaÃ§Ã£o salarial compara a interseÃ§Ã£o das faixas: oferta contida na pretensÃ£o vale 100%, sobreposiÃ§Ã£o parcial Ã© proporcional e ausÃªncia de interseÃ§Ã£o vale 0%. A empresa pode marcar a faixa da vaga como confidencial; nesse caso, o valor nÃ£o Ã© exibido ao candidato.

O interesse continua sendo uma aÃ§Ã£o explÃ­cita de cada parte. O Match Ã© criado somente para a mesma vaga quando hÃ¡ interesse mÃºtuo e a compatibilidade calculada pelo servidor Ã© de pelo menos **50%**. Um Match novo abre uma confirmaÃ§Ã£o animada, com acesso direto ao chat. A pontuaÃ§Ã£o mÃ­nima estÃ¡ definida em `server/compatibility.js` (`MINIMUM_MATCH_SCORE`) e os pesos estÃ£o em `frontend/src/services/compatibility.ts` e `server/compatibility.js`.

Para validar o projeto, execute `npm test` e `npm run build` na raiz. Para anÃ¡lise estÃ¡tica e testes do app, execute `flutter analyze` e `flutter test` dentro de `mobile/`.

---
## EspecificaÃ§Ã£o de Requisitos de Software
EspecificaÃ§Ã£o de Requisitos de Software (ERS)  
Estrutura Baseada na ISO/IEC/IEEE 29148:2018

## 1. IntroduÃ§Ã£o

#### 1.1 Escopo do Sistema
Este documento define os requisitos para a aplicaÃ§Ã£o **JobKeep**, que intermedeia processos de recrutamento por meio de interfaces web e mobile. A plataforma cadastra contas e perfis, publica vagas, recomenda oportunidades por compatibilidade e registra o interesse entre as partes.

O sistema tambÃ©m permitirÃ¡ a criaÃ§Ã£o de matches (quando hÃ¡ interesse mÃºtuo entre candidato e empresa para uma mesma vaga), a troca de mensagens entre as partes, o acompanhamento das candidaturas por status e o envio de notificaÃ§Ãµes sobre os eventos do processo. HÃ¡ ainda um painel administrativo para gerenciamento de contas e vagas.  

A aplicaÃ§Ã£o web utiliza **React**, **TypeScript**, **Vite** e **Tailwind CSS**; o aplicativo mobile utiliza **Flutter**. Ambos consomem a mesma API **Node.js/Express** e o mesmo banco **PostgreSQL**.

#### 1.2 PropÃ³sito
O projeto JobKeep tem como propÃ³sito desenvolver uma aplicaÃ§Ã£o web capaz de tornar o recrutamento mais prÃ¡tico, transparente e orientado Ã  compatibilidade entre as habilidades, a experiÃªncia e as preferÃªncias do profissional e os requisitos da vaga.  

AlÃ©m disso, o sistema busca aplicar na prÃ¡tica conceitos de desenvolvimento web full stack, autenticaÃ§Ã£o com JWT, modelagem relacional e integraÃ§Ã£o entre uma interface React, uma API REST e um banco PostgreSQL.

---

## 2. DescriÃ§Ã£o Global

#### 2.1 Prototipagem Google Stitch

[Prototipagem Google Stitch](https://stitch.withgoogle.com/projects/6388832986023546831)

#### 2.2 FunÃ§Ãµes do Sistema
O sistema deve realizar as seguintes funÃ§Ãµes principais:
* Cadastrar candidatos (profissionais) e empresas.
* Realizar o login e o logout, diferenciando candidatos, empresas e administradores.
* Simular a recuperaÃ§Ã£o de senha (sem envio de e-mail).
* Visualizar e editar o perfil do candidato (habilidades, experiÃªncias, formaÃ§Ã£o, currÃ­culo em PDF, pretensÃ£o salarial e preferÃªncias).
* Visualizar e editar o perfil da empresa.
* Criar, consultar, editar e excluir vagas (com requisitos, localizaÃ§Ã£o, modalidade e salÃ¡rio).
* Buscar e filtrar vagas por localizaÃ§Ã£o, Ã¡rea, modalidade e faixa salarial.
* Recomendar vagas ordenadas por compatibilidade, exibindo a contribuiÃ§Ã£o de cada critÃ©rio.
* Demonstrar interesse ou recusar uma vaga; o interesse cria uma candidatura.
* Salvar vagas para consulta posterior.
* Consultar os candidatos interessados nas vagas da prÃ³pria empresa e responder com interesse ou recusa.
* Criar um match automaticamente quando candidato e empresa demonstram interesse mÃºtuo em uma mesma vaga.
* Trocar mensagens e consultar o histÃ³rico de conversa apÃ³s o match.
* Acompanhar as candidaturas por status (a empresa atualiza a etapa e o candidato acompanha).
* Registrar e apresentar notificaÃ§Ãµes de interesses, matches, mensagens e candidaturas.
* Exportar os dados do perfil (JSON) e excluir a prÃ³pria conta.
* Consultar o painel administrativo para ativar/desativar e excluir contas, excluir vagas e restaurar os dados de demonstraÃ§Ã£o (exclusivo para Administradores).

#### 2.3 CaracterÃ­sticas dos UsuÃ¡rios
| UsuÃ¡rio | DescriÃ§Ã£o |
| :--- | :--- | 
| **Candidato (Profissional)** | UsuÃ¡rio que busca uma oportunidade. MantÃ©m o prÃ³prio perfil e currÃ­culo, explora e filtra vagas, demonstra interesse ou recusa, salva vagas, acompanha o status das candidaturas, conversa com empresas apÃ³s o match e gerencia a prÃ³pria conta. NÃ£o acessa as Ã¡reas de empresa nem de administraÃ§Ã£o. |
| **Empresa** | UsuÃ¡rio que busca talentos. MantÃ©m o perfil institucional, publica e gerencia as prÃ³prias vagas, consulta os candidatos que demonstraram interesse nelas, responde com interesse ou recusa, atualiza a etapa das candidaturas e conversa com candidatos apÃ³s o match. SÃ³ acessa os dados das suas prÃ³prias vagas. |
| **Administrador (Adm)** | UsuÃ¡rio com acesso ao painel administrativo. Visualiza todas as contas e vagas, pode ativar, desativar e excluir contas (exceto a prÃ³pria), excluir vagas e restaurar os dados de demonstraÃ§Ã£o. NÃ£o Ã© criado pelo cadastro pÃºblico. |

---

## 3. Requisitos do Sistema 

### 3.1 Requisitos Funcionais

#### MÃ³dulo de Acesso e Contas
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF01** | Cadastro de Candidatos | O sistema deve permitir o cadastro pÃºblico de candidatos por meio de um fluxo de dois passos: escolha do tipo de conta e preenchimento de nome, e-mail e senha. ApÃ³s o cadastro, o candidato Ã© autenticado e direcionado ao seu perfil para completar os dados pessoais e profissionais. | Alta |
| **RF02** | Cadastro de Empresas | O sistema deve permitir o cadastro de empresas informando nome do responsÃ¡vel, nome da empresa, e-mail e senha, com o posterior preenchimento das informaÃ§Ãµes institucionais (setor, porte, site, localizaÃ§Ã£o e descriÃ§Ã£o). | Alta |
| **RF03** | Login e Logout | O sistema deve possuir uma tela de login que valide as credenciais e identifique se a conta Ã© de "Candidato", "Empresa" ou "Administrador", direcionando cada perfil Ã  sua Ã¡rea, e permitir o encerramento da sessÃ£o (logout). Contas desativadas nÃ£o podem autenticar. | Alta |
| **RF04** | RecuperaÃ§Ã£o de Senha (Simulada) | O sistema deve disponibilizar uma tela em que o usuÃ¡rio informa o e-mail e uma nova senha. A funcionalidade Ã© uma **simulaÃ§Ã£o local**: nÃ£o envia e-mail e nÃ£o realiza verificaÃ§Ã£o externa da titularidade da conta. | MÃ©dia |
---
#### MÃ³dulo de Perfis
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF05** | VisualizaÃ§Ã£o e EdiÃ§Ã£o do Perfil do Candidato | O sistema deve permitir que o candidato visualize e edite o seu perfil (nome, cargo, localizaÃ§Ã£o, telefone e resumo profissional), exibindo um indicador de completude do perfil. | Alta |
| **RF06** | Dados Profissionais do Candidato | O sistema deve permitir cadastrar, editar e remover experiÃªncias, habilidades e formaÃ§Ãµes, anexar um currÃ­culo em PDF (limitado a 1,5 MB), importar automaticamente dados profissionais de um currÃ­culo PDF com anÃ¡lise de IA, alÃ©m de informar a pretensÃ£o salarial, modalidade e Ã¡reas de interesse. | Alta |
| **RF07** | Perfil Empresarial | O sistema deve permitir que a empresa visualize e edite o seu perfil institucional (nome da empresa, setor, porte, site, localizaÃ§Ã£o e descriÃ§Ã£o). | Alta |
---
#### MÃ³dulo de Vagas e RecomendaÃ§Ã£o
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF08** | Gerenciamento de Vagas | O sistema deve permitir que a empresa crie, visualize, edite e exclua as suas vagas, informando tÃ­tulo, Ã¡rea, localizaÃ§Ã£o, modalidade (Remoto, HÃ­brido ou Presencial), nÃ­vel (EstÃ¡gio, JÃºnior, Pleno, SÃªnior ou Especialista), faixa salarial (texto e valores mÃ­nimo e mÃ¡ximo), formaÃ§Ã£o desejada, anos de experiÃªncia, descriÃ§Ã£o e requisitos. A exclusÃ£o exige confirmaÃ§Ã£o. | Alta |
| **RF09** | RecomendaÃ§Ã£o por Compatibilidade | O sistema deve recomendar vagas ordenadas por uma estimativa de compatibilidade entre o perfil do candidato e os requisitos da vaga, exibindo a contribuiÃ§Ã£o de cada critÃ©rio (habilidades, experiÃªncia, formaÃ§Ã£o, pretensÃ£o salarial e preferÃªncias), conforme a RN22. A pontuaÃ§Ã£o Ã© simulada, e nÃ£o um modelo de seleÃ§Ã£o de produÃ§Ã£o. | Alta |
---
#### MÃ³dulo de Interesse, Match e ComunicaÃ§Ã£o
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF10** | Interesse e Recusa de Vagas | O sistema deve permitir que o candidato demonstre interesse ("Tenho interesse") ou recuse ("NÃ£o tenho interesse") uma vaga. O interesse cria uma candidatura e notifica a empresa. O candidato tambÃ©m pode salvar vagas para consulta posterior. | Alta |
| **RF11** | Consulta de Candidatos Interessados | O sistema deve permitir que a empresa selecione uma de suas vagas, visualize os candidatos interessados (com perfil completo e download do currÃ­culo) e responda a cada um com interesse ou recusa. | Alta |
| **RF12** | Match por Interesse MÃºtuo | O sistema deve criar um match somente quando candidato e empresa demonstrarem interesse mÃºtuo em uma mesma vaga, notificando as duas partes. | Alta |
| **RF13** | Mensagens apÃ³s o Match | O sistema deve permitir a troca de mensagens e a consulta do histÃ³rico de conversa entre as partes de um match. O chat permanece bloqueado antes do match. | Alta |
| **RF14** | Acompanhamento de Candidaturas | O sistema deve permitir o acompanhamento das candidaturas por status ("Enviada", "Em anÃ¡lise", "Em andamento", "Aprovada" e "Rejeitada"): a empresa atualiza a etapa e o candidato acompanha a evoluÃ§Ã£o. | Alta |
---
#### MÃ³dulo de Busca, NotificaÃ§Ãµes e Conta
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF15** | Busca e Filtros de Vagas | O sistema deve permitir a busca textual (cargo, empresa, Ã¡rea ou localizaÃ§Ã£o) e o filtro de vagas por localizaÃ§Ã£o, Ã¡rea, modalidade e faixa salarial (salÃ¡rio mÃ¡ximo), separando as vagas ainda nÃ£o respondidas das jÃ¡ respondidas. | MÃ©dia |
| **RF16** | NotificaÃ§Ãµes | O sistema deve apresentar notificaÃ§Ãµes de novos interesses, matches, mensagens e atualizaÃ§Ãµes de candidatura, persistidas no PostgreSQL, permitindo marcÃ¡-las como lidas individualmente ou todas de uma vez. | MÃ©dia |
| **RF17** | PreferÃªncias e ExclusÃ£o de Conta | O sistema deve permitir que o usuÃ¡rio exporte os dados do seu perfil em um arquivo JSON e exclua a prÃ³pria conta, mediante confirmaÃ§Ã£o, removendo tambÃ©m os dados relacionados (RN08). | MÃ©dia |
---
#### MÃ³dulo de AdministraÃ§Ã£o
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RF18** | Painel Administrativo | O sistema deve fornecer um painel exclusivo para o "Administrador" que liste usuÃ¡rios e vagas, apresente os totais de usuÃ¡rios, vagas e matches, permita ativar, desativar e excluir contas, excluir vagas e restaurar os dados de demonstraÃ§Ã£o. | MÃ©dia |
---

### 3.2 Requisitos NÃ£o Funcionais

#### MÃ³dulo de Usabilidade e Compatibilidade
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF01** | Interface Intuitiva | A interface deve ser simples, limpa e padronizada (menu lateral por perfil, formulÃ¡rios guiados e estados vazios explicativos), permitindo que candidatos e empresas operem o sistema com o mÃ­nimo de treinamento. Ã‰ uma diretriz de UX que deve continuar sendo avaliada com usuÃ¡rios. | MÃ©dia |
| **RNF02** | Responsividade | A interface web deve se adaptar a diferentes larguras; o app mobile deve oferecer navegaÃ§Ã£o nativa adequada a Android e iOS. | MÃ©dia |
| **RNF03** | Compatibilidade com Navegadores | A aplicaÃ§Ã£o deve ser acessÃ­vel em navegadores modernos (Google Chrome, Firefox, Edge) sem instalaÃ§Ã£o de software adicional. A compilaÃ§Ã£o de produÃ§Ã£o Ã© verificada com `npm run build`; ainda faltam testes sistemÃ¡ticos em cada navegador. | Alta |
| **RNF04** | Aplicativo Mobile | O aplicativo Flutter deve oferecer acesso mobile Ã s principais funÃ§Ãµes para candidatos e empresas em Android e iOS, consumindo a API compartilhada. | Alta |
---
#### MÃ³dulo de SeguranÃ§a e Privacidade
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF05** | Criptografia de Senhas | As senhas dos usuÃ¡rios nunca devem ser salvas em texto limpo. O sistema utiliza hash **bcrypt** (custo 12, pacote `bcryptjs`) antes de gravÃ¡-las no banco. A autenticaÃ§Ã£o ainda requer revisÃ£o antes de ir para produÃ§Ã£o. | Alta |
| **RNF06** | ComunicaÃ§Ã£o Segura | A comunicaÃ§Ã£o entre cliente e servidor deve ser segura. Em desenvolvimento a API local usa HTTP; em produÃ§Ã£o deverÃ¡ usar HTTPS. O CORS da API Ã© restrito Ã  origem configurada em `WEB_ORIGIN`. | Alta |
| **RNF07** | ProteÃ§Ã£o de Dados e LGPD | O sistema deve respeitar os princÃ­pios da LGPD. HÃ¡ exclusÃ£o de conta com remoÃ§Ã£o em cascata, exportaÃ§Ã£o dos dados do perfil e controle de acesso por perfil (RN05 e RN07); uma avaliaÃ§Ã£o de privacidade Ã© necessÃ¡ria antes de produÃ§Ã£o. | Alta |
---
#### MÃ³dulo de Desempenho e Arquitetura
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF08** | Tempo de Resposta | As operaÃ§Ãµes comuns devem responder em menos de dois segundos. Ã‰ uma meta que ainda precisa ser medida sob uma carga definida. | MÃ©dia |
| **RNF09** | Arquitetura Modular | O sistema deve ser estruturado de forma modular para facilitar a manutenÃ§Ã£o, separando o frontend (pÃ¡ginas, componentes, estado global e serviÃ§os), a API (rotas e regras de negÃ³cio) e o esquema do banco de dados. | Alta |
| **RNF10** | Escalabilidade e IntegraÃ§Ãµes Futuras | A estrutura deve estar preparada para crescer e integrar serviÃ§os futuros (por exemplo, envio real de e-mail). A base Ã© modular, mas a escala real ainda nÃ£o foi medida. | MÃ©dia |
---
#### MÃ³dulo de Qualidade e Continuidade
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF11** | ValidaÃ§Ã£o de Entradas | O sistema deve validar entradas e operaÃ§Ãµes no frontend (campos obrigatÃ³rios, tamanho mÃ­nimo de senha, tipo e tamanho do currÃ­culo, limite de caracteres da mensagem) e na API (campos obrigatÃ³rios, tipo de conta, status e aÃ§Ãµes permitidas, tamanho de mensagem). Deve ser ampliado a cada novo fluxo. | Alta |
| **RNF12** | Backup e RecuperaÃ§Ã£o | O sistema deve prever o backup e a recuperaÃ§Ã£o dos dados. Atualmente hÃ¡ a exportaÃ§Ã£o dos dados do perfil; o backup automatizado do PostgreSQL **nÃ£o estÃ¡ configurado**. | MÃ©dia |
---
#### MÃ³dulo de Ambiente, ProteÃ§Ã£o e Identidade Visual
| ID | TÃ­tulo | DescriÃ§Ã£o | Prioridade |
| :--- | :--- | :--- | :--- |
| **RNF13** | Tecnologias Base | O web usa **React**, **TypeScript**, **Vite**, **Tailwind CSS** e **React Router**; o mobile usa **Flutter**; a API usa **Node.js/Express** e os dados ficam em **PostgreSQL** via `pg`. | Alta |
| **RNF14** | ProteÃ§Ã£o de Banco de Dados | Todas as consultas SQL devem usar parÃ¢metros (`$1`, `$2`, ...) em vez de concatenar valores, evitando ataques de injeÃ§Ã£o de SQL (SQL Injection). Nas atualizaÃ§Ãµes dinÃ¢micas de perfil e de vaga, apenas colunas de uma lista permitida podem ser alteradas. | Alta |
| **RNF15** | GestÃ£o de SessÃµes e AutorizaÃ§Ã£o | A sessÃ£o deve ser controlada por **JWT** assinado com o `JWT_SECRET` e com validade de 7 dias, enviado no cabeÃ§alho `Authorization: Bearer`. A cada requisiÃ§Ã£o a API confirma que a conta existe, estÃ¡ ativa e possui o perfil exigido pela rota. | Alta |
| **RNF16** | Identidade Visual | A interface deve seguir uma identidade visual consistente, com as fontes **DM Sans** e **Manrope** e a paleta de marca em azul (`#2563EB`) e roxo (`#7C3AED`), definidas em variÃ¡veis CSS e no Tailwind. | MÃ©dia |
| **RNF17** | Feedback do Sistema | O sistema deve fornecer mensagens claras e objetivas em caso de erro, sucesso ou validaÃ§Ã£o negada (ex: "E-mail ou senha incorretos." e "VocÃª nÃ£o tem permissÃ£o para esta aÃ§Ã£o."). Falhas de renderizaÃ§Ã£o sÃ£o tratadas por uma tela de erro dedicada. | MÃ©dia |
---

### 3.3 Regras de NegÃ³cio

#### MÃ³dulo de Contas, Acesso e Privacidade
| ID | TÃ­tulo | Regra / CondiÃ§Ã£o de ExecuÃ§Ã£o |
| :--- | :--- | :--- | 
| **RN01** | Perfis de Cadastro PÃºblico | Apenas os perfis "Candidato" e "Empresa" podem ser criados pela tela de cadastro. Contas "Administrador" nÃ£o sÃ£o criadas por esse fluxo (sÃ£o carregadas pelo seed ou diretamente no banco). | 
| **RN02** | Unicidade de E-mail | O e-mail identifica a conta e deve ser Ãºnico, sendo normalizado em minÃºsculas. Uma tentativa de cadastro com e-mail existente Ã© bloqueada com o aviso "Este e-mail jÃ¡ possui uma conta." | 
| **RN03** | PolÃ­tica de Senha | A senha deve ter no mÃ­nimo 6 caracteres, tanto no cadastro quanto na recuperaÃ§Ã£o, e Ã© armazenada apenas como hash bcrypt (RNF05). | 
| **RN04** | Bloqueio de Conta Desativada | Uma conta desativada (`active = false`) nÃ£o pode fazer login nem acessar a API, mesmo que possua um token emitido antes da desativaÃ§Ã£o, pois o status Ã© verificado a cada requisiÃ§Ã£o. | 
| **RN05** | Exclusividade de PrivilÃ©gios por Perfil | Cada rota e aÃ§Ã£o Ã© restrita ao seu perfil. Se um usuÃ¡rio tentar acessar uma rota de outro perfil, o front-end o redireciona para o inÃ­cio e a API responde com "VocÃª nÃ£o tem permissÃ£o para esta aÃ§Ã£o." | 
| **RN06** | ProteÃ§Ã£o de Auto-Bloqueio | O Administrador nÃ£o pode desativar nem excluir a prÃ³pria conta pelo painel administrativo. | 
| **RN07** | Visibilidade Restrita de Dados | A empresa sÃ³ visualiza os perfis (e currÃ­culos) de candidatos que demonstraram interesse em alguma de suas vagas; o candidato sÃ³ visualiza as empresas das vagas que respondeu; o Administrador visualiza todas as contas. | 
| **RN08** | ExclusÃ£o de Conta em Cascata | Ao excluir uma conta (pelo prÃ³prio usuÃ¡rio ou pelo Administrador), todos os dados relacionados sÃ£o removidos (`ON DELETE CASCADE`): vagas, interesses, candidaturas, matches, mensagens e notificaÃ§Ãµes. A exclusÃ£o de uma empresa remove tambÃ©m as suas vagas. | 
| **RN09** | Resposta GenÃ©rica na RecuperaÃ§Ã£o | A recuperaÃ§Ã£o de senha sempre retorna a mesma mensagem ("Se a conta existir, a senha de demonstraÃ§Ã£o foi redefinida."), sem revelar se o e-mail estÃ¡ cadastrado. | 
---
#### MÃ³dulo de Vagas, Interesses e Candidaturas
| ID | TÃ­tulo | Regra / CondiÃ§Ã£o de ExecuÃ§Ã£o |
| :--- | :--- | :--- | 
| **RN10** | Propriedade da Vaga | Somente a empresa dona da vaga pode editÃ¡-la, excluÃ­-la, listar os seus interessados, responder a candidatos ou atualizar o status das candidaturas. Caso contrÃ¡rio, a API responde que a vaga ou a candidatura nÃ£o foi encontrada. | 
| **RN11** | Campos ObrigatÃ³rios da Vaga | TÃ­tulo, Ã¡rea, localizaÃ§Ã£o, modalidade, nÃ­vel, descriÃ§Ã£o e requisitos sÃ£o obrigatÃ³rios. A modalidade deve ser "Remoto", "HÃ­brido" ou "Presencial". | 
| **RN12** | Vaga Inativa IndisponÃ­vel | Apenas vagas ativas (`active = true`) sÃ£o listadas para os candidatos e podem receber interesse. Vagas inativas continuam visÃ­veis para a empresa dona e para o Administrador. | 
| **RN13** | Resposta Ãšnica por Vaga | Existe um Ãºnico registro de resposta por candidato e vaga (chave primÃ¡ria composta). Uma nova resposta ("like" ou "skip") substitui a anterior e atualiza a data. O mesmo vale para a resposta da empresa a cada candidato por vaga. | 
| **RN14** | Interesse Gera Candidatura | Ao demonstrar interesse, o sistema cria a candidatura com o status "Enviada" (Ãºnica por candidato e vaga) e notifica a empresa. Um novo interesse em uma vaga jÃ¡ respondida reinicia o status para "Enviada". A recusa nÃ£o cria candidatura. | 
| **RN15** | Status Controlados de Candidatura | A candidatura sÃ³ aceita os status "Enviada", "Em anÃ¡lise", "Em andamento", "Aprovada" e "Rejeitada". Apenas a empresa dona da vaga pode alterÃ¡-lo, e o candidato Ã© notificado a cada mudanÃ§a. | 
| **RN16** | Filtro de SalÃ¡rio MÃ¡ximo | O filtro salarial exibe as vagas cujo teto (`salary_max`) Ã© menor ou igual ao valor informado. Vagas sem teto salarial informado permanecem visÃ­veis. | 
---
#### MÃ³dulo de Match, ComunicaÃ§Ã£o e Compatibilidade
| ID | TÃ­tulo | Regra / CondiÃ§Ã£o de ExecuÃ§Ã£o |
| :--- | :--- | :--- | 
| **RN17** | Match Exige Interesse MÃºtuo | O match sÃ³ Ã© criado quando existe "like" do candidato **e** "like" da empresa para a mesma vaga, em qualquer ordem. Existe no mÃ¡ximo um match por candidato e vaga, e ambos sÃ£o notificados ("Novo match!"). | 
| **RN18** | OperaÃ§Ã£o AtÃ´mica | O registro de interesse, a candidatura, as notificaÃ§Ãµes e a criaÃ§Ã£o do match ocorrem em uma Ãºnica transaÃ§Ã£o (`BEGIN`/`COMMIT`), com `ROLLBACK` em caso de erro, garantindo que nÃ£o fiquem registros parciais. | 
| **RN19** | Chat Restrito ao Match | Somente os dois participantes de um match podem enviar e ler mensagens. Sem match, a conversa nÃ£o existe ("Conversa nÃ£o encontrada.") e o front-end informa que o chat sÃ³ abre apÃ³s um match. | 
| **RN20** | Limite de Mensagem | Cada mensagem deve ter de 1 a 2.000 caracteres (apÃ³s remover espaÃ§os nas extremidades). O destinatÃ¡rio Ã© notificado a cada nova mensagem. | 
| **RN21** | NotificaÃ§Ã£o por Evento | Geram notificaÃ§Ãµes: novo interesse do candidato (para a empresa), interesse da empresa (para o candidato), match (para ambos), atualizaÃ§Ã£o de candidatura (para o candidato) e nova mensagem (para o destinatÃ¡rio). Cada usuÃ¡rio sÃ³ lÃª e marca como lida as suas prÃ³prias notificaÃ§Ãµes. | 
| **RN22** | CÃ¡lculo de Compatibilidade | A pontuaÃ§Ã£o (0 a 100) Ã© a mÃ©dia ponderada de cinco critÃ©rios, conforme o detalhamento abaixo. Ã‰ uma estimativa demonstrativa exibida nos clientes e recalculada no servidor para validar a criaÃ§Ã£o de match. |
| **RN23** | RestauraÃ§Ã£o da DemonstraÃ§Ã£o | A restauraÃ§Ã£o remove as contas de demonstraÃ§Ã£o que nÃ£o sejam de administrador (e-mails `@demo.jobkeep.local`) e as recria com os dados originais. As contas reais sÃ£o preservadas. | 
---

#### Detalhamento do CÃ¡lculo de Compatibilidade (RN22)
| CritÃ©rio | Peso | Regra de PontuaÃ§Ã£o |
| :--- | :--- | :--- |
| **Habilidades** | 35% | Percentual dos requisitos da vaga que correspondem a alguma habilidade do candidato, sem diferenciar maiÃºsculas de minÃºsculas e aceitando correspondÃªncia parcial. Sem requisitos vale 100; habilidades ausentes ficam N/D e contam como neutras (50). |
| **ExperiÃªncia** | 25% | RazÃ£o entre os anos de experiÃªncia e os exigidos, limitada a 100. Considera o maior valor entre os anos informados e a uniÃ£o dos perÃ­odos cadastrados, sem contar perÃ­odos concomitantes duas vezes. O nÃ­vel fornece os padrÃµes (EstÃ¡gio 0, JÃºnior 1, Pleno 3, SÃªnior 5, Especialista 7). Dados ausentes ficam N/D (neutro 50). |
| **FormaÃ§Ã£o** | 15% | Sem requisito vale 100. Uma palavra do requisito com mais de 3 letras encontrada no perfil vale 100; sem correspondÃªncia vale 0. Perfil ausente fica N/D (neutro 50). |
| **PretensÃ£o salarial** | 15% | Oferta dentro da pretensÃ£o vale 100; sobreposiÃ§Ã£o parcial Ã© proporcional Ã  faixa oferecida; sem sobreposiÃ§Ã£o vale 0. Dados ausentes ficam N/D (neutro 50). |
| **PreferÃªncias** | 10% | MÃ©dia da modalidade, Ã¡rea e localizaÃ§Ã£o informadas (compatÃ­vel 100, incompatÃ­vel 0; localizaÃ§Ã£o nÃ£o se aplica a vagas remotas). Sem dados comparÃ¡veis fica N/D (neutro 50). |

Os pesos totalizam 100%. CritÃ©rios N/D contam provisoriamente como 50% e a cobertura mostra os pesos apoiados por dados informados. AlÃ©m do interesse mÃºtuo, o servidor exige compatibilidade de pelo menos 50% para criar um match. As implementaÃ§Ãµes estÃ£o em `frontend/src/services/compatibility.ts`, `server/compatibility.js` e `mobile/lib/services/compatibility.dart`.

---

## 4. EstruturaÃ§Ã£o do Banco de Dados 
O sistema utiliza um banco de dados relacional composto por 9 tabelas principais. As relaÃ§Ãµes garantem a integridade referencial exigida pelas Regras de NegÃ³cio. Os identificadores sÃ£o do tipo `UUID` (gerados por `gen_random_uuid()`) e o esquema completo estÃ¡ em `server/schema.sql`, escrito para poder ser executado repetidamente (`npm run db:migrate`) sem perda de dados.

> O modelo conceitual planejado para evoluÃ§Ãµes futuras prevÃª ainda habilidades normalizadas, conversas e outras entidades. Nesta etapa, as habilidades, experiÃªncias e formaÃ§Ãµes do candidato sÃ£o armazenadas na prÃ³pria tabela `users`.

#### ENTIDADE: *`users`* (Candidatos, Empresas e Administradores)
*Armazena as credenciais de acesso e os dados de perfil de todos os tipos de conta.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador Ãºnico da conta. |
| *`name`* | TEXT | NOT NULL | Nome do usuÃ¡rio (ou do responsÃ¡vel, no caso de empresa). |
| *`email`* | TEXT | UNIQUE, NOT NULL | E-mail usado para o login, gravado em minÃºsculas (RN02). |
| *`password_hash`* | TEXT | NOT NULL | Senha criptografada com bcrypt (RNF05). |
| *`role`* | TEXT | NOT NULL, CHECK | Tipo da conta: 'candidate', 'company' ou 'admin' (RF03, RN05). |
| *`title`* | TEXT | NULL | Cargo ou tÃ­tulo profissional do candidato. |
| *`location`* | TEXT | NULL | LocalizaÃ§Ã£o do candidato ou da empresa. |
| *`phone`* | TEXT | NULL | Telefone para contato. |
| *`salary`* | TEXT | NULL | PretensÃ£o salarial informada pelo candidato (RF06). |
| *`work_mode`* | TEXT | NULL | Modalidade preferida: Remoto, HÃ­brido, Presencial ou Indiferente. |
| *`preferred_areas`* | TEXT[] | NOT NULL, DEFAULT '{}' | Ãreas de interesse do candidato. |
| *`bio`* | TEXT | NULL | Resumo profissional (candidato) ou descriÃ§Ã£o (empresa). |
| *`skills`* | TEXT[] | NOT NULL, DEFAULT '{}' | Habilidades do candidato, usadas na compatibilidade (RN22). |
| *`experience`* | TEXT | NULL | Tempo de experiÃªncia em texto livre (ex: "5 anos"). |
| *`education`* | TEXT | NULL | FormaÃ§Ã£o principal em texto livre. |
| *`experience_items`* | JSONB | NOT NULL, DEFAULT '[]' | Lista de experiÃªncias (cargo, empresa, perÃ­odo e descriÃ§Ã£o). |
| *`education_items`* | JSONB | NOT NULL, DEFAULT '[]' | Lista de formaÃ§Ãµes (curso, instituiÃ§Ã£o, nÃ­vel e perÃ­odo). |
| *`resume_name`* | TEXT | NULL | Nome do arquivo do currÃ­culo em PDF. |
| *`resume_mime_type`* | TEXT | NULL | Tipo MIME do currÃ­culo. |
| *`resume_size`* | INTEGER | NULL | Tamanho do currÃ­culo em bytes (limite de 1,5 MB, RF06). |
| *`resume_data_url`* | TEXT | NULL | ConteÃºdo do currÃ­culo codificado como data URL. |
| *`company_name`* | TEXT | NULL | Nome da empresa (contas 'company'). |
| *`website`* | TEXT | NULL | Site da empresa. |
| *`industry`* | TEXT | NULL | Setor de atuaÃ§Ã£o da empresa. |
| *`company_size`* | TEXT | NULL | Porte da empresa (ex: "1â€“10 colaboradores"). |
| *`active`* | BOOLEAN | NOT NULL, DEFAULT TRUE | Define se a conta pode acessar o sistema (RN04, RN06). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora de criaÃ§Ã£o da conta. |
---
#### ENTIDADE: *`jobs`* (Vagas)
*Armazena as oportunidades publicadas pelas empresas.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador Ãºnico da vaga. |
| *`company_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Empresa dona da vaga (RN08, RN10). |
| *`title`* | TEXT | NOT NULL | TÃ­tulo da vaga. |
| *`area`* | TEXT | NOT NULL | Ãrea de atuaÃ§Ã£o (ex: Design). |
| *`location`* | TEXT | NOT NULL | LocalizaÃ§Ã£o da vaga. |
| *`mode`* | TEXT | NOT NULL, CHECK | Modalidade: 'Remoto', 'HÃ­brido' ou 'Presencial' (RN11). |
| *`level`* | TEXT | NOT NULL | NÃ­vel: EstÃ¡gio, JÃºnior, Pleno, SÃªnior ou Especialista. |
| *`salary`* | TEXT | NOT NULL, DEFAULT '' | Faixa salarial em texto, para exibiÃ§Ã£o (ex: "R$ 7.000 â€“ R$ 10.000"). |
| *`salary_min`* | INTEGER | NULL | SalÃ¡rio mÃ­nimo numÃ©rico, usado na compatibilidade (RN22). |
| *`salary_max`* | INTEGER | NULL | SalÃ¡rio mÃ¡ximo numÃ©rico, usado no filtro e na compatibilidade (RN16, RN22). |
| *`education`* | TEXT | NULL | FormaÃ§Ã£o desejada. |
| *`experience_years`* | INTEGER | NULL | Anos de experiÃªncia exigidos. |
| *`description`* | TEXT | NOT NULL | DescriÃ§Ã£o das responsabilidades. |
| *`requirements`* | TEXT | NOT NULL | Requisitos/habilidades separados por vÃ­rgula (RN22). |
| *`active`* | BOOLEAN | NOT NULL, DEFAULT TRUE | Define se a vaga estÃ¡ disponÃ­vel para os candidatos (RN12). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora de publicaÃ§Ã£o. |
---
#### ENTIDADE: *`interests`* (Respostas do Candidato Ã s Vagas)
*Registra se o candidato demonstrou interesse ou recusou cada vaga.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`user_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Candidato que respondeu. |
| *`job_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Vaga respondida. A chave composta garante uma resposta por vaga (RN13). |
| *`action`* | TEXT | NOT NULL, CHECK | 'like' (interesse) ou 'skip' (recusa) (RF10). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da resposta. |
---
#### ENTIDADE: *`company_interests`* (Respostas da Empresa aos Candidatos)
*Registra se a empresa demonstrou interesse ou recusou cada candidato em uma vaga.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`company_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Empresa que respondeu. |
| *`candidate_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Candidato avaliado. |
| *`job_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Vaga em questÃ£o (RF11, RN13). |
| *`action`* | TEXT | NOT NULL, CHECK | 'like' (interesse) ou 'skip' (recusa). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da resposta. |
---
#### ENTIDADE: *`saved_jobs`* (Vagas Salvas)
*Armazena as vagas que o candidato salvou para consultar depois.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`user_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Candidato que salvou a vaga. |
| *`job_id`* | UUID | PRIMARY KEY (composta), FOREIGN KEY, ON DELETE CASCADE | Vaga salva (RF10). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora em que a vaga foi salva. |
---
#### ENTIDADE: *`applications`* (Candidaturas)
*Acompanha a situaÃ§Ã£o de cada candidatura criada a partir de um interesse.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador Ãºnico da candidatura. |
| *`candidate_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Candidato que se candidatou. |
| *`job_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Vaga da candidatura. O par (`candidate_id`, `job_id`) Ã© UNIQUE (RN14). |
| *`status`* | TEXT | NOT NULL, DEFAULT 'Enviada', CHECK | Etapa: 'Enviada', 'Em anÃ¡lise', 'Em andamento', 'Aprovada' ou 'Rejeitada' (RF14, RN15). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da candidatura. |
| *`updated_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da Ãºltima mudanÃ§a de etapa. |
---
#### ENTIDADE: *`matches`* (Interesse MÃºtuo)
*Registra o encontro entre candidato e empresa que se interessaram mutuamente por uma vaga.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador Ãºnico do match (e da conversa associada). |
| *`candidate_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Candidato do match. |
| *`company_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Empresa do match. |
| *`job_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Vaga que originou o match. O par (`candidate_id`, `job_id`) Ã© UNIQUE (RF12, RN17). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora em que o match foi criado. |
---
#### ENTIDADE: *`messages`* (Mensagens do Chat)
*Armazena o histÃ³rico de conversa de cada match.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador Ãºnico da mensagem. |
| *`match_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | Match (conversa) ao qual a mensagem pertence (RN19). |
| *`sender_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | UsuÃ¡rio que enviou a mensagem. |
| *`content`* | TEXT | NOT NULL | ConteÃºdo da mensagem, de 1 a 2.000 caracteres (RN20, validado na API). |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora do envio. |
---
#### ENTIDADE: *`notifications`* (NotificaÃ§Ãµes)
*Armazena os avisos gerados pelos eventos do processo seletivo.*
| Campo | Tipo | RestriÃ§Ãµes | DescriÃ§Ã£o |
| :--- | :--- | :--- | :--- |
| *`id`* | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador Ãºnico da notificaÃ§Ã£o. |
| *`user_id`* | UUID | FOREIGN KEY, NOT NULL, ON DELETE CASCADE | UsuÃ¡rio que recebe a notificaÃ§Ã£o (RN21). |
| *`title`* | TEXT | NOT NULL | TÃ­tulo do aviso (ex: "Novo match!"). |
| *`message`* | TEXT | NOT NULL | Texto da notificaÃ§Ã£o. |
| *`type`* | TEXT | NOT NULL, CHECK | Categoria: 'match', 'message', 'application', 'job' ou 'system' (RF16). |
| *`read`* | BOOLEAN | NOT NULL, DEFAULT FALSE | Indica se a notificaÃ§Ã£o jÃ¡ foi lida. |
| *`created_at`* | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Data e hora da notificaÃ§Ã£o. |
---
#### Ãndices
Para acelerar as consultas mais frequentes, o esquema cria os seguintes Ã­ndices:
| Ãndice | Tabela | Colunas |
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
    %% Tabela de UsuÃ¡rios (Candidatos, Empresas e Administradores)
    USERS {
        uuid id PK "Identificador Ãºnico"
        text name "Not Null"
        text email "Unique, Not Null"
        text password_hash "Not Null (bcrypt)"
        text role "candidate, company ou admin"
        text title "Cargo do candidato"
        text location ""
        text phone ""
        text salary "PretensÃ£o salarial"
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
        uuid id PK "Identificador Ãºnico"
        uuid company_id FK "ON DELETE CASCADE"
        text title "Not Null"
        text area "Not Null"
        text location "Not Null"
        text mode "Remoto, HÃ­brido ou Presencial"
        text level "Not Null"
        text salary "Texto de exibiÃ§Ã£o"
        int salary_min ""
        int salary_max ""
        text education ""
        int experience_years ""
        text description "Not Null"
        text requirements "Not Null"
        boolean active "Default True"
        timestamptz created_at "Default NOW"
    }

    %% Resposta do candidato Ã  vaga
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
        uuid id PK "Identificador Ãºnico"
        uuid candidate_id FK "Unique com job_id"
        uuid job_id FK "Unique com candidate_id"
        text status "Enviada, Em anÃ¡lise, Em andamento, Aprovada ou Rejeitada"
        timestamptz created_at "Default NOW"
        timestamptz updated_at "Default NOW"
    }

    %% Matches (interesse mÃºtuo)
    MATCHES {
        uuid id PK "Identificador Ãºnico"
        uuid candidate_id FK "Unique com job_id"
        uuid company_id FK "Empresa"
        uuid job_id FK "Unique com candidate_id"
        timestamptz created_at "Default NOW"
    }

    %% Mensagens do chat
    MESSAGES {
        uuid id PK "Identificador Ãºnico"
        uuid match_id FK "Conversa"
        uuid sender_id FK "Remetente"
        text content "Not Null, 1 a 2000 caracteres"
        timestamptz created_at "Default NOW"
    }

    %% NotificaÃ§Ãµes
    NOTIFICATIONS {
        uuid id PK "Identificador Ãºnico"
        uuid user_id FK "DestinatÃ¡rio"
        text title "Not Null"
        text message "Not Null"
        text type "match, message, application, job ou system"
        boolean read "Default False"
        timestamptz created_at "Default NOW"
    }

    %% RelaÃ§Ãµes (Cardinalidade)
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

O diagrama abaixo ilustra as interaÃ§Ãµes entre os usuÃ¡rios do sistema (Candidato, Empresa e Administrador) e as principais funcionalidades do JobKeep. Diferente de um sistema com hierarquia de perfis, os trÃªs atores sÃ£o independentes: cada um acessa apenas o seu conjunto de casos de uso. O diagrama tambÃ©m demonstra as dependÃªncias entre os casos de uso (Includes e Extends), como a geraÃ§Ã£o de candidatura, match e notificaÃ§Ãµes.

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
        UC05([Anexar CurrÃ­culo PDF])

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

        %% Casos de Uso - ComunicaÃ§Ã£o
        UC15([Conversar no Chat])
        UC16([Consultar NotificaÃ§Ãµes])

        %% Casos de Uso - AdministraÃ§Ã£o
        UC18([Ativar, Desativar e Excluir Contas])
        UC19([Excluir Vagas])
        UC20([Restaurar Dados de DemonstraÃ§Ã£o])

        %% Casos de Uso - Suporte do Sistema
        UC21([Registrar Candidatura])
        UC22([Gerar Match por Interesse MÃºtuo])
        UC23([Gerar NotificaÃ§Ã£o])
    end

    %% AssociaÃ§Ãµes do Candidato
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

    %% AssociaÃ§Ãµes da Empresa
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

    %% AssociaÃ§Ãµes do Administrador
    Admin --- UC02
    Admin --- UC16
    Admin --- UC17
    Admin --- UC18
    Admin --- UC19
    Admin --- UC20

    %% Relacionamentos de InclusÃ£o (Regras de NegÃ³cio)
    UC05 -. "Â«extendÂ»\n(Opcional)" .-> UC04
    UC06 -. "Â«includeÂ»\n(Exibe a pontuaÃ§Ã£o)" .-> UC07
    UC08 -. "Â«includeÂ»\n(Se houver interesse)" .-> UC21
    UC08 -. "Â«includeÂ»\n(Verifica interesse mÃºtuo)" .-> UC22
    UC13 -. "Â«includeÂ»\n(Verifica interesse mÃºtuo)" .-> UC22
    UC15 -. "Â«includeÂ»\n(Exige match)" .-> UC22
    UC08 -. "Â«includeÂ»\n(Notifica a empresa)" .-> UC23
    UC13 -. "Â«includeÂ»\n(Notifica o candidato)" .-> UC23
    UC14 -. "Â«includeÂ»\n(Notifica o candidato)" .-> UC23
    UC15 -. "Â«includeÂ»\n(Notifica o destinatÃ¡rio)" .-> UC23
    UC22 -. "Â«includeÂ»\n(Notifica ambos)" .-> UC23
```
---
### 5.3 Diagrama de Classes

O diagrama de classes abaixo ilustra a estrutura das entidades do sistema, os seus atributos (variÃ¡veis) e os seus mÃ©todos principais (funÃ§Ãµes). TambÃ©m demonstra as relaÃ§Ãµes de multiplicidade entre as classes (ex: Uma Vaga pode ter vÃ¡rias Candidaturas) e o serviÃ§o de cÃ¡lculo de compatibilidade (`services/compatibility.ts`). Na implementaÃ§Ã£o, os trÃªs perfis (Candidato, Empresa e Administrador) compartilham a mesma tabela `users`, diferenciados pelo atributo `role`.

```mermaid
classDiagram
    %% RelaÃ§Ãµes entre as Classes (Multiplicidade)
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

    %% ServiÃ§o de Compatibilidade
    class CompatibilidadeService {
        +calcularCompatibilidade(candidato, vaga) Resultado
    }

```
---
### 5.4 Diagrama de Fluxo 

O fluxograma abaixo detalha o processo de **Interesse, Match e Conversa**, que Ã© o nÃºcleo da plataforma. Ele demonstra as validaÃ§Ãµes de regras de negÃ³cio (RN) que o sistema realiza no back-end (API Express) para garantir a integridade da operaÃ§Ã£o: a vaga precisa estar ativa, o match sÃ³ nasce de interesse mÃºtuo e o chat sÃ³ Ã© liberado apÃ³s o match.

```mermaid
flowchart TD

    %% Fase 1: Interesse do Candidato
    A([InÃ­cio: Candidato avalia uma vaga]):::startEnd --> B{Vaga ativa?}:::decision

    B -- NÃ£o --> C[Bloquear AÃ§Ã£o: Exibir Erro RN12]:::error --> Z([Fim da OperaÃ§Ã£o]):::startEnd
    B -- Sim --> D{Demonstra<br>interesse?}:::decision

    D -- NÃ£o --> E[Registrar Recusa skip RN13]:::process --> Z
    D -- Sim --> F[Registrar Interesse like RN13]:::process

    %% EfetivaÃ§Ã£o do Interesse
    F --> G[Criar Candidatura Enviada RN14]:::process
    G --> H[Notificar a Empresa: Novo Interesse RN21]:::process
    H --> I{Empresa jÃ¡ demonstrou<br>interesse no candidato?}:::decision

    I -- NÃ£o --> J([Fim: Aguardando Resposta da Empresa]):::startEnd
    I -- Sim --> P

    %% Fase 2: AnÃ¡lise da Empresa
    J -. "Mais tarde..." .-> K([InÃ­cio: Empresa analisa os interessados]):::startEnd
    K --> L{Demonstra<br>interesse?}:::decision

    L -- NÃ£o --> M[Registrar Recusa skip RN13]:::process --> Z2([Fim da OperaÃ§Ã£o]):::startEnd
    L -- Sim --> N[Registrar Interesse da Empresa RN13]:::process
    N --> N2[Notificar o Candidato RN21]:::process
    N2 --> O{Interesse mÃºtuo?<br>like do candidato + like da empresa}:::decision

    O -- NÃ£o --> Z2
    O -- Sim --> P[Criar Match Ãºnico por candidato e vaga RN17]:::process

    %% EfetivaÃ§Ã£o do Match e Chat
    P --> Q[Notificar Candidato e Empresa: Novo Match RN21]:::process
    Q --> R[Liberar o Chat RN19]:::process
    R --> S[Enviar Mensagem de 1 a 2000 caracteres RN20]:::process
    S --> T[Notificar o DestinatÃ¡rio RN21]:::process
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

## 6. ReferÃªncia Complementar

#### 6.1 Estrutura do Projeto

```text
JobKeep/
|-- frontend/                 # AplicaÃ§Ã£o web React + TypeScript + Vite
|   |-- public/               # Logotipos e favicon
|   |-- src/
|   |   |-- components/       # Layout, componentes de interface e match
|   |   |-- pages/            # Login, perfis, vagas, candidaturas, chat e admin
|   |   |-- services/         # Compatibilidade e normalizaÃ§Ã£o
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
|   |   |-- data/             # Cliente HTTP e sessÃ£o segura
|   |   |-- screens/          # Acesso, vagas, candidatos, perfil e chat
|   |   |-- services/         # Compatibilidade
|   |   `-- app.dart
|   |-- test/                 # Testes de widgets e compatibilidade
|   `-- pubspec.yaml
|-- server/                   # API Express, migraÃ§Ãµes e PostgreSQL
|-- .env.example
|-- package.json              # Scripts web/API e dependÃªncias Node
`-- README.md
```

O app mobile e o frontend web usam a mesma API Express e o mesmo PostgreSQL. O mobile guarda o token de sessÃ£o no armazenamento seguro do dispositivo.

**Scripts disponÃ­veis na raiz**

| Comando | DescriÃ§Ã£o |
| :--- | :--- |
| `npm run dev` | Inicia o frontend (Vite) em `http://localhost:5173`. |
| `npm run dev:api` | Inicia a API em `http://localhost:3001` com recarga automÃ¡tica (`node --watch`). |
| `npm run build` | Verifica os tipos e gera a compilaÃ§Ã£o de produÃ§Ã£o do frontend. |
| `npm test` | Executa testes de compatibilidade da API. |
| `npm run preview` | Serve localmente a compilaÃ§Ã£o de produÃ§Ã£o do frontend. |
| `npm run db:migrate` | Cria ou atualiza as tabelas a partir de `server/schema.sql`. |
| `npm run db:seed` | Carrega as contas e vagas de demonstraÃ§Ã£o. |

**Scripts do app mobile** (execute dentro de `mobile/`)

| Comando | DescriÃ§Ã£o |
| :--- | :--- |
| `flutter pub get` | Instala dependÃªncias Flutter. |
| `flutter analyze` | Analisa estaticamente o cÃ³digo Dart. |
| `flutter test` | Executa testes de widgets e unidade. |
| `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3001/api/` | Inicia no emulador Android conectado Ã  API local. |
| `flutter build apk --dart-define=API_BASE_URL=https://SUA-API/api/` | Gera APK para distribuiÃ§Ã£o, usando API HTTPS. |

---
#### 6.2 Endpoints da API
Todas as rotas tÃªm o prefixo `/api`. As rotas protegidas exigem o cabeÃ§alho `Authorization: Bearer <token>`, obtido no login ou no cadastro. Os erros retornam um JSON no formato `{ "error": "mensagem" }`, com os cÃ³digos `400` (validaÃ§Ã£o), `401` (sessÃ£o invÃ¡lida), `403` (sem permissÃ£o ou conta desativada), `404` (nÃ£o encontrado), `409` (e-mail jÃ¡ cadastrado) e `503` (falha de acesso ao banco).

| MÃ©todo | Rota | Perfil | DescriÃ§Ã£o | Requisito |
| :--- | :--- | :--- | :--- | :--- |
| GET | `/health` | PÃºblico | Verifica a conexÃ£o da API com o banco. | â€” |
| POST | `/auth/register` | PÃºblico | Cria uma conta de candidato ou empresa e retorna o token. | RF01, RF02 |
| POST | `/auth/login` | PÃºblico | Autentica e retorna o token e o usuÃ¡rio. | RF03 |
| POST | `/auth/recover` | PÃºblico | Redefine a senha (simulaÃ§Ã£o, sem e-mail). | RF04 |
| GET | `/bootstrap` | Autenticado | Carrega os dados visÃ­veis ao usuÃ¡rio (vagas, interesses, candidaturas, matches, mensagens e notificaÃ§Ãµes). | RN07 |
| PATCH | `/me` | Autenticado | Atualiza o perfil (inclusive o currÃ­culo). | RF05, RF06, RF07 |
| POST | `/me/resume/analyze` | Candidato autenticado | Analisa um currÃ­culo PDF com IA e retorna informaÃ§Ãµes estruturadas para preenchimento automÃ¡tico. Requer `GEMINI_API_KEY` na API. | RF06 |
| DELETE | `/me` | Autenticado | Exclui a prÃ³pria conta e os dados relacionados. | RF17 |
| POST | `/jobs` | Empresa | Cria uma vaga. | RF08 |
| PUT | `/jobs/:id` | Empresa | Edita uma vaga prÃ³pria. | RF08 |
| DELETE | `/jobs/:id` | Empresa | Exclui uma vaga prÃ³pria. | RF08 |
| PUT | `/jobs/:id/interest` | Candidato | Registra interesse (`like`) ou recusa (`skip`); cria candidatura e match, se mÃºtuo. | RF10, RF12 |
| PUT | `/jobs/:id/saved` | Candidato | Salva a vaga. | RF10 |
| DELETE | `/jobs/:id/saved` | Candidato | Remove a vaga dos salvos. | RF10 |
| PUT | `/jobs/:id/company-interest` | Empresa | Registra interesse ou recusa em um candidato; cria match, se mÃºtuo. | RF11, RF12 |
| GET | `/jobs/:id/interested` | Empresa | Lista os candidatos interessados em uma vaga prÃ³pria. | RF11 |
| PATCH | `/applications/:id` | Empresa | Atualiza o status da candidatura. | RF14 |
| POST | `/matches/:id/messages` | Autenticado | Envia uma mensagem em um match do qual participa. | RF13 |
| PATCH | `/notifications/:id/read` | Autenticado | Marca uma notificaÃ§Ã£o como lida. | RF16 |
| POST | `/notifications/read-all` | Autenticado | Marca todas as notificaÃ§Ãµes como lidas. | RF16 |
| GET | `/admin/overview` | Administrador | Lista todas as contas e vagas e retorna `matchCount` global. | RF18 |
| PATCH | `/admin/users/:id/active` | Administrador | Ativa ou desativa uma conta (exceto a prÃ³pria). | RF18, RN06 |
| DELETE | `/admin/users/:id` | Administrador | Exclui uma conta (exceto a prÃ³pria). | RF18, RN06 |
| DELETE | `/admin/jobs/:id` | Administrador | Exclui uma vaga. | RF18 |
| POST | `/admin/demo/restore` | Administrador | Restaura os dados de demonstraÃ§Ã£o. | RF18, RN23 |

---
#### 6.3 LimitaÃ§Ãµes Conhecidas e PrÃ³ximos Passos
Este projeto Ã© um protÃ³tipo demonstrativo. Os pontos abaixo devem ser tratados antes de qualquer uso em produÃ§Ã£o:

* **RecuperaÃ§Ã£o de senha sem verificaÃ§Ã£o (RF04):** a rota `/auth/recover` redefine a senha de qualquer e-mail informado, sem confirmar a titularidade. Em produÃ§Ã£o, deve ser substituÃ­da por um fluxo com token temporÃ¡rio enviado por e-mail.
* **SessÃ£o no navegador (RNF15):** o token JWT fica no `localStorage` e nÃ£o hÃ¡ revogaÃ§Ã£o nem renovaÃ§Ã£o (validade de 7 dias). A desativaÃ§Ã£o da conta, porÃ©m, Ã© verificada a cada requisiÃ§Ã£o (RN04).
* **CurrÃ­culo no banco (RF06):** o PDF Ã© guardado como data URL em uma coluna de texto, e o tipo e o tamanho (1,5 MB) sÃ£o validados apenas no frontend; a API limita o corpo da requisiÃ§Ã£o a 3 MB. Uma evoluÃ§Ã£o natural Ã© usar armazenamento de arquivos com validaÃ§Ã£o no servidor.
* **Carga de dados (RNF08):** apÃ³s cada aÃ§Ã£o o frontend recarrega todos os dados do usuÃ¡rio via `/bootstrap`, o que inclui os currÃ­culos disponÃ­veis. Isso Ã© adequado para a demonstraÃ§Ã£o, mas deve ser otimizado (paginaÃ§Ã£o e carregamento sob demanda) para um volume maior.
* **Painel administrativo (RF18):** exibe a contagem global de matches e permite gerenciar contas e excluir vagas. Ainda nÃ£o hÃ¡ controle para ativar/desativar vagas.
* **Qualidade e operaÃ§Ã£o (RNF03, RNF12):** hÃ¡ testes iniciais de compatibilidade da API e testes Flutter, mas ainda falta ampliar a cobertura dos fluxos completos. TambÃ©m nÃ£o hÃ¡ limitaÃ§Ã£o de requisiÃ§Ãµes (rate limiting) nem backup automatizado do PostgreSQL. VÃ¡rias dependÃªncias usam a versÃ£o `latest` no `package.json` (o `package-lock.json` fixa as versÃµes instaladas).
* **Ambiente (RNF06):** a API e o frontend usam HTTP em desenvolvimento; em produÃ§Ã£o Ã© necessÃ¡rio HTTPS, alÃ©m de variÃ¡veis de ambiente seguras e um `JWT_SECRET` forte.
* **EvoluÃ§Ã£o do mobile (RNF04):** o app inclui acesso, vagas, interesses e recusas, perfis, candidaturas, matches, chat, notificaÃ§Ãµes consultadas na API, exportaÃ§Ã£o de perfil e administraÃ§Ã£o. As notificaÃ§Ãµes nÃ£o sÃ£o push; envio real de e-mails e entidades normalizadas permanecem pendentes.
