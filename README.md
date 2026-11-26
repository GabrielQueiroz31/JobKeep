# JobKeep

Plataforma de recrutamento que conecta profissionais e empresas por meio de oportunidades alinhadas a habilidades, experiência e preferências de trabalho.

## Escopo desta entrega

Esta etapa contempla **a versão web**. O aplicativo mobile em Flutter não faz parte do escopo atual. A aplicação web é responsiva para funcionar em diferentes larguras de navegador.

O sistema usa React e TypeScript no frontend, uma API Node.js/Express e PostgreSQL para persistir contas, perfis, vagas, interesses, candidaturas, matches, mensagens e notificações. A senha do PostgreSQL permanece no `.env` local, e as senhas de contas são armazenadas com hash bcrypt.

## Funcionalidades

- Contas distintas para candidatos, empresas e administradores.
- Login, logout e recuperação de senha demonstrativa.
- Perfil profissional com habilidades, experiências, formação, currículo PDF, pretensão salarial e preferências.
- Perfil empresarial e gerenciamento completo de vagas.
- Busca e filtros por localização, área, modalidade e faixa salarial.
- Recomendações ordenadas por uma estimativa de compatibilidade. A tela mostra a contribuição de habilidades, experiência, formação, salário e preferências.
- Interesse e recusa de vagas; o interesse cria uma candidatura.
- Interesse mútuo entre candidato e empresa cria um match e libera o chat.
- Acompanhamento de status das candidaturas e notificações.
- Configurações de conta, exportação dos dados de perfil e exclusão da conta.
- Painel administrativo para visualizar, ativar/desativar e remover contas, gerenciar vagas e restaurar os dados de demonstração.

A recuperação de senha é uma simulação: não envia e-mail. A compatibilidade também é uma estimativa demonstrativa, não um modelo de seleção de produção.

## Tecnologias

- Frontend: React, TypeScript, Vite, Tailwind CSS, React Router e Lucide React.
- API: Node.js e Express.
- Banco de dados: PostgreSQL, acessado pelo pacote `pg`.
- Autenticação: bcrypt para hash de senhas e JWT para sessão.

## Executar localmente

### Pré-requisitos

- Node.js e npm.
- PostgreSQL em execução.
- Banco `jobkeep` criado no PostgreSQL local. Configuração padrão: host `127.0.0.1`, porta `5432` e usuário `postgres`.

### Instalar e configurar

1. Na raiz do projeto, crie `.env` a partir do exemplo:

   ```powershell
   Copy-Item .env.example .env
   ```

2. Abra `.env` e informe em `PGPASSWORD` a senha do usuário PostgreSQL. Substitua também `JWT_SECRET` por uma chave aleatória. Por exemplo, no terminal:

   ```powershell
   node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
   ```

   O `.env` é local e ignorado pelo Git. Não cole a senha no código nem a envie em mensagens.

3. Instale as dependências:

   ```powershell
   npm install
   ```

4. Crie ou atualize as tabelas do banco:

   ```powershell
   npm run db:migrate
   ```

5. Para inserir contas e vagas fictícias de demonstração:

   ```powershell
   npm run db:seed
   ```

   As contas demonstrativas usam a senha `JobKeep123!`:

   - Candidato: `mariana@demo.jobkeep.local`
   - Empresa: `ana@demo.jobkeep.local`
   - Administrador: `admin@demo.jobkeep.local`

### Iniciar a aplicação

Abra dois terminais na pasta do projeto e mantenha ambos abertos.

No primeiro terminal, inicie a API:

```powershell
npm run dev:api
```

No segundo, inicie o frontend:

```powershell
npm run dev
```

Acesse [http://localhost:5173](http://localhost:5173). A API fica em `http://localhost:3001`; confira a conexão com `http://localhost:3001/api/health`.

Para validar a compilação de produção do frontend:

```powershell
npm run build
```

## Requisitos funcionais

Os 18 requisitos abaixo mantêm o escopo funcional definido para o produto. O status indica o que esta versão web oferece.

| ID | Requisito | Situação nesta versão |
| --- | --- | --- |
| RF01 | Permitir cadastro de candidatos com dados pessoais. | Implementado |
| RF02 | Permitir cadastro de empresas e informações institucionais. | Implementado |
| RF03 | Permitir login e logout, diferenciando os tipos de conta. | Implementado |
| RF04 | Permitir recuperação de senha. | Simulado; não há envio de e-mail nem verificação externa. |
| RF05 | Permitir visualizar e editar o perfil do candidato. | Implementado |
| RF06 | Cadastrar experiências, habilidades, formação, currículo, pretensão salarial e preferências. | Implementado; currículo PDF limitado a 1,5 MB. |
| RF07 | Permitir visualizar e editar o perfil empresarial. | Implementado |
| RF08 | Criar, visualizar, editar e excluir vagas com requisitos, localização, modalidade e salário. | Implementado |
| RF09 | Recomendar vagas compatíveis considerando perfil e requisitos. | Implementado com pontuação simulada e critérios visíveis. |
| RF10 | Permitir demonstrar interesse ou recusar uma oportunidade. | Implementado com controles de interface. |
| RF11 | Permitir que empresas visualizem candidatos interessados. | Implementado para vagas da própria empresa. |
| RF12 | Criar match somente quando candidato e empresa demonstrarem interesse mútuo. | Implementado por vaga. |
| RF13 | Permitir mensagens e histórico de conversa após o match. | Implementado; chat bloqueado antes do match. |
| RF14 | Permitir acompanhar candidaturas por status. | Implementado; a empresa atualiza a etapa e o candidato acompanha. |
| RF15 | Filtrar vagas por localização, área, modalidade e faixa salarial. | Implementado |
| RF16 | Apresentar notificações de matches, mensagens, candidaturas e eventos relacionados. | Implementado e persistido no PostgreSQL. |
| RF17 | Gerenciar preferências e solicitar exclusão da conta. | Implementado |
| RF18 | Disponibilizar painel administrativo para usuários, empresas e vagas. | Implementado; acesso demonstrativo separado. |

## Requisitos não funcionais

| ID | Requisito | Situação / observação |
| --- | --- | --- |
| RNF01 | Interface intuitiva e fácil de usar. | Diretriz de UX; deve continuar sendo avaliada com usuários. |
| RNF02 | Adaptação a diferentes larguras de tela. | Interface web responsiva; não equivale a aplicativo mobile. |
| RNF03 | Compatibilidade com navegadores modernos. | A compilação foi verificada; faltam testes sistemáticos em cada navegador. |
| RNF04 | Aplicativo mobile compatível com Android e iOS. | Fora do escopo atual, conforme decisão do projeto. |
| RNF05 | Não armazenar senhas em texto puro. | Implementado com bcrypt. A autenticação ainda requer revisão antes de produção. |
| RNF06 | Comunicação segura entre cliente e servidor. | A API local usa HTTP em desenvolvimento; produção deverá usar HTTPS. |
| RNF07 | Proteção de dados e respeito aos princípios da LGPD. | Há exclusão de conta e controle de acesso; requer avaliação de privacidade antes de produção. |
| RNF08 | Resposta inferior a dois segundos nas operações comuns. | Meta; precisa de medição sob carga definida. |
| RNF09 | Arquitetura modular para manutenção. | Frontend, API, serviços e esquema do banco separados. |
| RNF10 | Estrutura preparada para crescer e integrar serviços futuros. | Base modular; escala real ainda não foi medida. |
| RNF11 | Validar entradas e operações. | Validações no frontend e na API; ampliar com novos fluxos. |
| RNF12 | Prever backup e recuperação dos dados. | Há exportação dos dados do perfil; backup automatizado do PostgreSQL não está configurado. |

## Modelos de dados

O modelo conceitual planejado mantém as entidades previstas para evoluções como habilidades normalizadas, candidaturas, matches, conversas e notificações. Nem todas as entidades planejadas fazem parte do banco implementado nesta etapa.

### DER conceitual planejado

```mermaid
erDiagram
    usuarios ||--o| candidatos : possui
    usuarios ||--o| empresas : possui
    empresas ||--o{ vagas : publica
    candidatos ||--o{ candidato_habilidades : possui
    habilidades ||--o{ candidato_habilidades : identifica
    vagas ||--o{ vaga_habilidades : exige
    habilidades ||--o{ vaga_habilidades : identifica
    candidatos ||--o{ experiencias : possui
    candidatos ||--o{ formacoes : possui
    candidatos ||--o{ interesses : demonstra
    vagas ||--o{ interesses : recebe
    candidatos ||--o{ matches : participa
    vagas ||--o{ matches : gera
    matches ||--o| candidaturas : origina
    matches ||--o| conversas : libera
    conversas ||--o{ mensagens : contem
    usuarios ||--o{ mensagens : envia
    usuarios ||--o{ notificacoes : recebe
```

### Esquema implementado no PostgreSQL

Este segundo diagrama representa as tabelas criadas por `server/schema.sql` nesta versão.

```mermaid
erDiagram
    users ||--o{ jobs : publica
    users ||--o{ interests : registra
    jobs ||--o{ interests : recebe
    users ||--o{ company_interests : registra
    jobs ||--o{ company_interests : recebe
    users ||--o{ saved_jobs : salva
    jobs ||--o{ saved_jobs : marcado
    users ||--o{ applications : possui
    jobs ||--o{ applications : recebe
    users ||--o{ matches : participa
    jobs ||--o{ matches : gera
    matches ||--o{ messages : contem
    users ||--o{ messages : envia
    users ||--o{ notifications : recebe
```

O protótipo visual inicial foi desenvolvido no Google Stitch: [JobKeep - Google Stitch](https://stitch.withgoogle.com/projects/6388832986023546831).
