# JobKeep

**Plataforma de recrutamento e seleção web e mobile baseada em compatibilidade profissional.**

## Sobre o projeto

O JobKeep é uma plataforma web e mobile que conecta candidatos e empresas por meio de um sistema de compatibilidade profissional, tornando o processo de recrutamento mais simples, rápido e eficiente.

## Funcionalidades

- Cadastro de candidatos e empresas.
- Criação e gerenciamento de perfis profissionais.
- Cadastro e divulgação de vagas.
- Sistema de compatibilidade entre candidatos e vagas.
- Demonstração de interesse e criação de Match.
- Chat entre candidatos e empresas após o Match.

## Objetivo

Facilitar a conexão entre profissionais e empresas, reduzindo dificuldades comuns nos processos seletivos e aproximando candidatos de oportunidades compatíveis com seus perfis.

# Requisitos do Sistema — JobKeep

## 1. Requisitos Funcionais (RF)

| ID | Requisito |
|---|---|
| RF01 | O sistema deve permitir o cadastro de candidatos. |
| RF02 | O sistema deve permitir o cadastro de empresas. |
| RF03 | O sistema deve permitir que os usuários realizem login e logout. |
| RF04 | O sistema deve permitir a recuperação de senha. |
| RF05 | O candidato deve poder criar e editar seu perfil profissional. |
| RF06 | O candidato deve poder adicionar experiências, habilidades, formação acadêmica e currículo. |
| RF07 | As empresas devem poder criar e gerenciar perfis empresariais. |
| RF08 | As empresas devem poder cadastrar, editar e excluir vagas de emprego. |
| RF09 | O sistema deve exibir vagas compatíveis com o perfil do candidato. |
| RF10 | O candidato deve poder demonstrar interesse ou rejeitar uma vaga por meio de interações de deslizar (like e dislike). |
| RF11 | As empresas devem poder visualizar candidatos interessados em suas vagas. |
| RF12 | O sistema deve identificar correspondências quando candidato e empresa demonstrarem interesse mútuo (match). |
| RF13 | O sistema deve permitir a comunicação entre candidatos e empresas após um match. |
| RF14 | O sistema deve permitir que candidatos acompanhem o andamento de suas candidaturas. |
| RF15 | O sistema deve disponibilizar filtros de busca por localização, área profissional, modalidade de trabalho e faixa salarial. |
| RF16 | O sistema deve enviar notificações sobre novos matches, mensagens e atualizações de candidaturas. |
| RF17 | O sistema deve permitir que usuários visualizem e gerenciem suas preferências. |
| RF18 | O sistema deve permitir que usuários encerrem ou excluam suas contas. |
| RF19 | O sistema deve permitir que administradores gerenciem usuários, empresas e vagas. |

## 2. Requisitos Não Funcionais (RNF)

| ID | Requisito |
|---|---|
| RNF01 | O sistema deve possuir uma interface intuitiva e de fácil utilização. |
| RNF02 | A plataforma deve ser responsiva e funcionar em diferentes tamanhos de tela. |
| RNF03 | O sistema deve ser compatível com navegadores modernos. |
| RNF04 | O aplicativo mobile deve ser compatível com Android e iOS. |
| RNF05 | As senhas dos usuários devem ser armazenadas utilizando algoritmos seguros de hash. |
| RNF06 | A comunicação entre cliente e servidor deve utilizar HTTPS. |
| RNF07 | O sistema deve proteger os dados pessoais dos usuários, respeitando a LGPD. |
| RNF08 | As principais funcionalidades devem apresentar tempo de resposta preferencialmente inferior a 2 segundos em condições normais de uso. |
| RNF09 | O sistema deve possuir disponibilidade mínima de 99% ao mês. |
| RNF10 | O sistema deve ser desenvolvido de forma modular, facilitando futuras manutenções e atualizações. |
| RNF11 | O sistema deve permitir o crescimento da quantidade de usuários sem comprometer significativamente seu desempenho. |
| RNF12 | O sistema deve validar os dados inseridos pelos usuários para evitar informações inválidas ou inconsistentes. |
| RNF13 | O sistema deve possuir mecanismos de backup para recuperação de dados. |
| RNF14 | A interface deve seguir boas práticas de acessibilidade. |
| RNF15 | O sistema deve apresentar mensagens claras de erro e confirmação das operações realizadas. |

---

## Der

```mermaid
erDiagram
    usuarios {
        integer id PK
        varchar nome
        varchar email UK
        varchar senha_hash
        varchar tipo
        boolean ativo
        timestamp data_cadastro
    }

    candidatos {
        integer usuario_id PK, FK
        varchar telefone
        varchar localizacao
        decimal pretensao_salarial
        varchar modalidade_preferida
        text resumo_profissional
        varchar curriculo_url
    }

    empresas {
        integer usuario_id PK, FK
        varchar nome_fantasia
        varchar razao_social
        varchar cnpj UK
        text descricao
        varchar website
        varchar localizacao
    }

    vagas {
        integer id PK
        integer empresa_id FK
        varchar titulo
        text descricao
        decimal salario_minimo
        decimal salario_maximo
        varchar modalidade
        varchar localizacao
        varchar status
        timestamp data_publicacao
    }

    habilidades {
        integer id PK
        varchar nome UK
    }

    candidato_habilidades {
        integer candidato_id PK, FK
        integer habilidade_id PK, FK
        varchar nivel
    }

    vaga_habilidades {
        integer vaga_id PK, FK
        integer habilidade_id PK, FK
        boolean obrigatoria
    }

    experiencias {
        integer id PK
        integer candidato_id FK
        varchar cargo
        varchar empresa_anterior
        date data_inicio
        date data_fim
        text descricao
    }

    formacoes {
        integer id PK
        integer candidato_id FK
        varchar instituicao
        varchar curso
        varchar nivel
        varchar status
        date data_inicio
        date data_conclusao
    }

    interesses {
        integer id PK
        integer candidato_id FK
        integer vaga_id FK
        varchar tipo_interessado
        varchar acao
        timestamp data_interacao
    }

    matches {
        integer id PK
        integer candidato_id FK
        integer vaga_id FK
        varchar status
        timestamp data_cadastro
    }

    candidaturas {
        integer id PK
        integer match_id FK, UK
        varchar status
        text observacao
        timestamp data_cadastro
        timestamp data_atualizacao
    }

    conversas {
        integer id PK
        integer match_id FK, UK
        timestamp data_cadastro
    }

    mensagens {
        integer id PK
        integer conversa_id FK
        integer remetente_id FK
        text conteudo
        timestamp data_envio
        timestamp data_leitura
    }

    notificacoes {
        integer id PK
        integer usuario_id FK
        varchar titulo
        text mensagem
        varchar tipo
        boolean lida
        timestamp data_cadastro
    }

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

## Prototipagem

O protótipo do JobKeep foi desenvolvido utilizando o Google Stitch, contemplando as versões web e mobile da plataforma.

[JobKeep - Google Stitch](https://stitch.withgoogle.com/projects/6388832986023546831)