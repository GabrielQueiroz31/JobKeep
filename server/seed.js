import bcrypt from "bcryptjs";
import { pool } from "./db.js";
import { calculateCompatibility, MINIMUM_MATCH_SCORE } from "./compatibility.js";

const demoPassword = "JobKeep123!";

export async function seedDemo({ reset = false } = {}) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    if (reset) {
      await client.query(
        "DELETE FROM users WHERE email LIKE '%@demo.jobkeep.local' AND role <> 'admin'",
      );
    }

    const hash = await bcrypt.hash(demoPassword, 12);
    const demoUsers = [
      {
        name: "Mariana Costa",
        email: "mariana@demo.jobkeep.local",
        role: "candidate",
        title: "Product Designer",
        location: "São Paulo, SP",
        salary: "R$ 8.000",
        salaryMin: 5000,
        salaryMax: 10000,
        workMode: "Híbrido",
        skills: ["Figma", "Design System", "Pesquisa UX", "Prototipação"],
        preferredAreas: ["Design", "Produto"],
        experiences: [
          {
            id: "demo-mariana-exp-1",
            role: "Product Designer",
            company: "Estúdio Lume",
            startDate: "2021-02",
            endDate: "",
            description: "Pesquisa, prototipação e evolução de produtos SaaS.",
          },
        ],
        educationItems: [
          {
            id: "demo-mariana-edu-1",
            course: "Design Digital",
            institution: "ESPM",
            level: "Graduação",
            startDate: "2017-02",
            endDate: "2020-12",
          },
        ],
        bio: "Product designer com experiência em produtos digitais e serviços financeiros.",
        experience: "5 anos",
        education: "Design Digital",
      },
      {
        name: "Rafael Almeida",
        email: "rafael@demo.jobkeep.local",
        role: "candidate",
        title: "UX Researcher",
        location: "Campinas, SP",
        salary: "R$ 7.500",
        salaryMin: 5000,
        salaryMax: 8500,
        workMode: "Remoto",
        skills: ["Pesquisa UX", "Entrevistas", "Usabilidade", "Figma"],
        preferredAreas: ["Design", "Pesquisa"],
        experiences: [
          {
            id: "demo-rafael-exp-1",
            role: "UX Researcher",
            company: "Ponto Digital",
            startDate: "2022-01",
            endDate: "",
            description: "Pesquisas qualitativas e testes de usabilidade.",
          },
        ],
        educationItems: [
          {
            id: "demo-rafael-edu-1",
            course: "Psicologia",
            institution: "PUC Campinas",
            level: "Graduação",
            startDate: "2016-02",
            endDate: "2020-12",
          },
        ],
        bio: "Pesquisador de experiência focado em transformar evidências em decisões de produto.",
        experience: "4 anos",
        education: "Psicologia",
      },
      {
        name: "Ana Oliveira",
        email: "ana@demo.jobkeep.local",
        role: "company",
        companyName: "Nubank",
        location: "São Paulo, SP",
        industry: "Serviços financeiros",
        website: "nubank.com.br",
        size: "1.000+ colaboradores",
        bio: "Tecnologia e design para simplificar a vida financeira das pessoas.",
      },
      {
        name: "Marcos Lima",
        email: "marcos@demo.jobkeep.local",
        role: "company",
        companyName: "Nexo Tecnologia",
        location: "São Paulo, SP",
        industry: "Tecnologia",
        website: "nexotecnologia.example",
        size: "201-500 colaboradores",
        bio: "Produtos digitais, dados e plataformas para empresas brasileiras.",
      },
      {
        name: "Carla Mendes",
        email: "carla@demo.jobkeep.local",
        role: "company",
        companyName: "Viva Saúde",
        location: "Campinas, SP",
        industry: "Saúde",
        website: "vivasaude.example",
        size: "501-1.000 colaboradores",
        bio: "Cuidado acessível e humano apoiado por equipes multidisciplinares.",
      },
      {
        name: "Diego Santos",
        email: "diego@demo.jobkeep.local",
        role: "company",
        companyName: "VerdeLog",
        location: "Santos, SP",
        industry: "Logística",
        website: "verdelog.example",
        size: "201-500 colaboradores",
        bio: "Operações logísticas eficientes com foco em segurança e sustentabilidade.",
      },
      {
        name: "Beatriz Rocha",
        email: "beatriz@demo.jobkeep.local",
        role: "company",
        companyName: "Atlas Legal",
        location: "São Paulo, SP",
        industry: "Jurídico",
        website: "atlaslegal.example",
        size: "51-200 colaboradores",
        bio: "Consultoria jurídica próxima, estratégica e especializada em negócios.",
      },
      {
        name: "Paula Ferreira",
        email: "paula@demo.jobkeep.local",
        role: "company",
        companyName: "Gente & Gestão",
        location: "Campinas, SP",
        industry: "Recursos Humanos",
        website: "genteegestao.example",
        size: "51-200 colaboradores",
        bio: "Consultoria de recrutamento e desenvolvimento de pessoas.",
      },
      {
        name: "Admin JobKeep",
        email: "admin@demo.jobkeep.local",
        role: "admin",
        title: "Administrador",
      },
    ];

    const users = {};
    for (const user of demoUsers) {
      const saved = await client.query(
        `INSERT INTO users (
          name, email, password_hash, role, title, location, salary, salary_min, salary_max, work_mode,
          skills, preferred_areas, bio, experience, education, experience_items,
          education_items, company_name, industry, website, company_size
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21)
        ON CONFLICT (email) DO UPDATE SET email = EXCLUDED.email
        RETURNING id`,
        [
          user.name,
          user.email,
          hash,
          user.role,
          user.title ?? null,
          user.location ?? null,
          user.salary ?? null,
          user.salaryMin ?? null,
          user.salaryMax ?? null,
          user.workMode ?? null,
          user.skills ?? [],
          user.preferredAreas ?? [],
          user.bio ?? null,
          user.experience ?? null,
          user.education ?? null,
          JSON.stringify(user.experiences ?? []),
          JSON.stringify(user.educationItems ?? []),
          user.companyName ?? null,
          user.industry ?? null,
          user.website ?? null,
          user.size ?? null,
        ],
      );
      users[user.email] = saved.rows[0].id;
    }

    const jobs = [
      {
        title: "Product Designer Sênior",
        area: "Design",
        location: "São Paulo, SP",
        mode: "Híbrido",
        level: "Sênior",
        salary: "R$ 9.000 – R$ 13.000",
        salaryMin: 9000,
        salaryMax: 13000,
        education: "Design ou áreas correlatas",
        experienceYears: 5,
        description:
          "Desenhe experiências financeiras claras, acessíveis e consistentes com nosso sistema de design.",
        requirements: "Figma, Design System, Pesquisa UX, Prototipação",
      },
      {
        title: "UX Researcher Pleno",
        area: "Design",
        location: "Remoto — Brasil",
        mode: "Remoto",
        level: "Pleno",
        salary: "R$ 7.000 – R$ 10.000",
        salaryMin: 7000,
        salaryMax: 10000,
        education: "Psicologia, Design ou áreas correlatas",
        experienceYears: 3,
        description:
          "Planeje pesquisas que revelem as necessidades dos clientes e orientem decisões de produto.",
        requirements: "Pesquisa UX, Entrevistas, Usabilidade, Figma",
      },
      {
        title: "Product Designer Júnior",
        area: "Design",
        location: "São Paulo, SP",
        mode: "Híbrido",
        level: "Júnior",
        salary: "R$ 5.000 – R$ 7.000",
        salaryMin: 5000,
        salaryMax: 7000,
        education: "Design ou áreas correlatas",
        experienceYears: 1,
        description:
          "Colabore com designers e engenheiros para melhorar fluxos e componentes do aplicativo.",
        requirements: "Figma, Prototipação, Design System",
      },
      {
        title: "Desenvolvedor Front-end React", area: "Tecnologia", location: "Remoto — Brasil", mode: "Remoto", level: "Pleno", salary: "R$ 8.000 – R$ 12.000", salaryMin: 8000, salaryMax: 12000, education: "Ciência da Computação ou áreas correlatas", experienceYears: 3,
        description: "Construa interfaces acessíveis e rápidas para produtos financeiros usados por milhões de pessoas.", requirements: "React, TypeScript, JavaScript, HTML, CSS",
      },
      {
        title: "Analista de Dados", area: "Dados e Analytics", location: "São Paulo, SP", mode: "Híbrido", level: "Pleno", salary: "R$ 7.000 – R$ 10.000", salaryMin: 7000, salaryMax: 10000, education: "Estatística, Matemática ou áreas correlatas", experienceYears: 3,
        description: "Transforme dados de produto em análises e recomendações para os times de negócio.", requirements: "SQL, Python, Power BI, Estatística",
      },
      {
        title: "Analista Financeiro", area: "Finanças", location: "São Paulo, SP", mode: "Presencial", level: "Júnior", salary: "R$ 4.500 – R$ 6.500", salaryMin: 4500, salaryMax: 6500, education: "Administração, Economia ou Ciências Contábeis", experienceYears: 1,
        description: "Apoie o planejamento financeiro, o acompanhamento de indicadores e o fechamento mensal.", requirements: "Excel, Análise Financeira, Orçamento",
      },
      {
        title: "Pessoa Analista de Marketing Digital", area: "Marketing", location: "Remoto — Brasil", mode: "Remoto", level: "Pleno", salary: "R$ 5.500 – R$ 8.000", salaryMin: 5500, salaryMax: 8000, education: "Marketing, Comunicação ou áreas correlatas", experienceYears: 3,
        description: "Planeje campanhas digitais, acompanhe resultados e otimize a aquisição de clientes.", requirements: "SEO, Google Analytics, Mídia Paga, Copywriting",
      },
      {
        title: "Analista de Recursos Humanos", area: "Recursos Humanos", location: "Campinas, SP", mode: "Híbrido", level: "Pleno", salary: "R$ 5.000 – R$ 7.500", salaryMin: 5000, salaryMax: 7500, education: "Psicologia, Gestão de RH ou áreas correlatas", experienceYears: 3,
        description: "Conduza processos de recrutamento e iniciativas de desenvolvimento de pessoas.", requirements: "Recrutamento, Entrevistas, People Analytics",
      },
      {
        title: "Executivo de Vendas B2B", area: "Vendas", location: "São Paulo, SP", mode: "Híbrido", level: "Sênior", salary: "R$ 7.000 – R$ 11.000", salaryMin: 7000, salaryMax: 11000, education: "Administração ou áreas correlatas", experienceYears: 5,
        description: "Desenvolva novas contas corporativas e conduza negociações consultivas de ponta a ponta.", requirements: "Vendas B2B, Negociação, CRM, Prospecção",
      },
      {
        title: "Analista de Operações Logísticas", area: "Logística", location: "Santos, SP", mode: "Presencial", level: "Pleno", salary: "R$ 5.000 – R$ 7.000", salaryMin: 5000, salaryMax: 7000, education: "Logística ou Administração", experienceYears: 3,
        description: "Acompanhe indicadores de transporte e proponha melhorias para a operação logística.", requirements: "Logística, Excel, Gestão de Estoque, Indicadores",
      },
      {
        title: "Advogado(a) Trabalhista", area: "Jurídico", location: "São Paulo, SP", mode: "Híbrido", level: "Pleno", salary: "R$ 8.000 – R$ 12.000", salaryMin: 8000, salaryMax: 12000, education: "Direito e OAB ativa", experienceYears: 3,
        description: "Atue na consultoria trabalhista e na condução estratégica de processos da empresa.", requirements: "Direito Trabalhista, OAB, Consultoria Jurídica",
      },
      {
        title: "Enfermeiro(a) Assistencial", area: "Saúde", location: "Campinas, SP", mode: "Presencial", level: "Pleno", salary: "R$ 5.000 – R$ 7.000", salaryMin: 5000, salaryMax: 7000, education: "Enfermagem e COREN ativo", experienceYears: 3,
        description: "Preste assistência integral aos pacientes em colaboração com uma equipe multidisciplinar.", requirements: "Enfermagem, COREN, Atendimento ao Paciente",
      },
      {
        title: "Engenheiro(a) de Produção", area: "Engenharia", location: "São Paulo, SP", mode: "Presencial", level: "Pleno", salary: "R$ 8.000 – R$ 11.000", salaryMin: 8000, salaryMax: 11000, education: "Engenharia de Produção", experienceYears: 3,
        description: "Otimize processos industriais com foco em qualidade, segurança e eficiência operacional.", requirements: "Lean Manufacturing, Excel, Melhoria Contínua",
      },
      {
        title: "Customer Success Manager", area: "Atendimento e Sucesso do Cliente", location: "Remoto — Brasil", mode: "Remoto", level: "Pleno", salary: "R$ 6.000 – R$ 9.000", salaryMin: 6000, salaryMax: 9000, education: "Administração, Comunicação ou áreas correlatas", experienceYears: 3,
        description: "Ajude clientes a obter valor contínuo do produto e desenvolva estratégias de retenção.", requirements: "Customer Success, SaaS, CRM, Comunicação",
      },
      {
        title: "Desenvolvedor Back-end Node.js", area: "Tecnologia", location: "Remoto — Brasil", mode: "Remoto", level: "Pleno", salary: "R$ 9.000 – R$ 13.000", salaryMin: 9000, salaryMax: 13000, education: "Ciência da Computação ou experiência equivalente", experienceYears: 3,
        description: "Desenvolva APIs seguras e escaláveis para produtos digitais usados por milhares de clientes.", requirements: "Node.js, TypeScript, PostgreSQL, APIs REST",
      },
      {
        title: "Product Manager", area: "Produto", location: "São Paulo, SP", mode: "Híbrido", level: "Sênior", salary: "R$ 12.000 – R$ 17.000", salaryMin: 12000, salaryMax: 17000, education: "Administração, Tecnologia ou áreas correlatas", experienceYears: 5,
        description: "Defina prioridades de produto junto a design, engenharia e áreas de negócio.", requirements: "Gestão de Produto, Métricas, Discovery, Scrum",
      },
      {
        title: "Enfermeiro(a) de UTI", area: "Saúde", location: "Campinas, SP", mode: "Presencial", level: "Sênior", salary: "R$ 7.000 – R$ 9.500", salaryMin: 7000, salaryMax: 9500, education: "Enfermagem e COREN ativo", experienceYears: 5,
        description: "Atue na assistência intensiva e na coordenação do cuidado em uma equipe multiprofissional.", requirements: "Enfermagem, COREN, Terapia Intensiva, Cuidados Críticos",
      },
      {
        title: "Analista de Supply Chain", area: "Logística", location: "Santos, SP", mode: "Híbrido", level: "Pleno", salary: "R$ 6.000 – R$ 8.500", salaryMin: 6000, salaryMax: 8500, education: "Logística, Engenharia ou Administração", experienceYears: 3,
        description: "Acompanhe planejamento de demanda, estoque e indicadores da cadeia de suprimentos.", requirements: "Supply Chain, Excel, Power BI, Planejamento",
      },
      {
        title: "Analista de Recrutamento e Seleção", area: "Recursos Humanos", location: "Campinas, SP", mode: "Híbrido", level: "Pleno", salary: "R$ 5.500 – R$ 8.000", salaryMin: 5500, salaryMax: 8000, education: "Psicologia ou Gestão de Recursos Humanos", experienceYears: 3,
        description: "Conduza processos seletivos de ponta a ponta e melhore a experiência de candidatos e lideranças.", requirements: "Recrutamento, Entrevista por Competências, ATS, Comunicação",
      },
      {
        title: "Advogado(a) de Contratos", area: "Jurídico", location: "São Paulo, SP", mode: "Híbrido", level: "Pleno", salary: "R$ 8.500 – R$ 12.500", salaryMin: 8500, salaryMax: 12500, education: "Direito e OAB ativa", experienceYears: 4,
        description: "Revise contratos comerciais e apoie as áreas de negócio na análise de riscos jurídicos.", requirements: "Direito Empresarial, Contratos, OAB, Negociação",
      },
    ];
    const companyByArea = {
      Design: "ana@demo.jobkeep.local",
      Finanças: "ana@demo.jobkeep.local",
      Marketing: "ana@demo.jobkeep.local",
      Vendas: "ana@demo.jobkeep.local",
      Produto: "ana@demo.jobkeep.local",
      Tecnologia: "marcos@demo.jobkeep.local",
      "Dados e Analytics": "marcos@demo.jobkeep.local",
      "Atendimento e Sucesso do Cliente": "marcos@demo.jobkeep.local",
      Saúde: "carla@demo.jobkeep.local",
      Logística: "diego@demo.jobkeep.local",
      Engenharia: "diego@demo.jobkeep.local",
      Jurídico: "beatriz@demo.jobkeep.local",
      "Recursos Humanos": "paula@demo.jobkeep.local",
    };
    const jobIds = [];
    for (const job of jobs) {
      const companyId = users[companyByArea[job.area] || "ana@demo.jobkeep.local"];
      const existing = await client.query(
        "SELECT id FROM jobs WHERE company_id = $1 AND title = $2 AND active = TRUE LIMIT 1",
        [companyId, job.title],
      );
      const saved = existing.rowCount
        ? existing
        : await client.query(
            `INSERT INTO jobs (
          company_id, title, area, location, mode, level, salary, salary_min,
          salary_max, salary_confidential, education, experience_years, description, requirements
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, FALSE, $10, $11, $12, $13)
        RETURNING id`,
            [
              companyId,
              job.title,
              job.area,
              job.location,
              job.mode,
              job.level,
              job.salary,
              job.salaryMin,
              job.salaryMax,
              job.education,
              job.experienceYears,
              job.description,
              job.requirements,
            ],
          );
      jobIds.push(saved.rows[0].id);
    }

    for (const [candidate, jobId] of [
      ["mariana@demo.jobkeep.local", jobIds[0]],
      ["rafael@demo.jobkeep.local", jobIds[1]],
    ]) {
      const candidateId = users[candidate];
      await client.query(
        `INSERT INTO interests (user_id, job_id, action) VALUES ($1, $2, 'like')
         ON CONFLICT (user_id, job_id) DO NOTHING`,
        [candidateId, jobId],
      );
      await client.query(
        `INSERT INTO applications (candidate_id, job_id, status)
         VALUES ($1, $2, 'Em análise') ON CONFLICT (candidate_id, job_id) DO NOTHING`,
        [candidateId, jobId],
      );
    }

    await client.query(
      `INSERT INTO company_interests (company_id, candidate_id, job_id, action)
       VALUES ($1, $2, $3, 'like') ON CONFLICT DO NOTHING`,
      [
        users["ana@demo.jobkeep.local"],
        users["mariana@demo.jobkeep.local"],
        jobIds[0],
      ],
    );
    const [candidateRecord, jobRecord] = await Promise.all([
      client.query(
        `SELECT salary, salary_min AS "salaryMin", salary_max AS "salaryMax",
          skills, work_mode AS "workMode", preferred_areas AS "preferredAreas",
          experience, experience_items AS experiences, education,
          education_items AS "educationItems", location
         FROM users WHERE id = $1`,
        [users["mariana@demo.jobkeep.local"]],
      ),
      client.query(
        `SELECT salary, salary_min AS "salaryMin", salary_max AS "salaryMax",
          mode, level, area, location, requirements, education,
          experience_years AS "experienceYears"
         FROM jobs WHERE id = $1`,
        [jobIds[0]],
      ),
    ]);
    const compatibility = calculateCompatibility(
      candidateRecord.rows[0],
      jobRecord.rows[0],
    );
    if (compatibility.score >= MINIMUM_MATCH_SCORE) {
      const match = await client.query(
        `INSERT INTO matches (candidate_id, company_id, job_id)
         VALUES ($1, $2, $3) ON CONFLICT (candidate_id, job_id)
         DO UPDATE SET job_id = EXCLUDED.job_id RETURNING id`,
        [users["mariana@demo.jobkeep.local"], users["ana@demo.jobkeep.local"], jobIds[0]],
      );
      await client.query(
        `INSERT INTO messages (match_id, sender_id, content)
         SELECT $1, $2, $3 WHERE NOT EXISTS (SELECT 1 FROM messages WHERE match_id = $1)`,
        [match.rows[0].id, users["ana@demo.jobkeep.local"], "Olá, Mariana! Gostamos do seu perfil e queremos conversar sobre a vaga."],
      );
    }
    await client.query("COMMIT");
    return { accounts: demoUsers.length, jobs: jobs.length };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

if (process.argv[1]?.endsWith("seed.js")) {
  seedDemo()
    .then(({ accounts, jobs }) => {
      console.log(
        `Dados de demonstração preparados: ${accounts} contas e ${jobs} vagas.`,
      );
      console.log(`Senha para as contas de demonstração: ${demoPassword}`);
    })
    .catch((error) => {
      console.error("Falha ao carregar dados demonstrativos:", error.message);
      process.exitCode = 1;
    })
    .finally(() => pool.end());
}
