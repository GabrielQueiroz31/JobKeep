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
    ];

    const jobIds = [];
    for (const job of jobs) {
      const existing = await client.query(
        "SELECT id FROM jobs WHERE company_id = $1 AND title = $2 AND active = TRUE LIMIT 1",
        [users["ana@demo.jobkeep.local"], job.title],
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
              users["ana@demo.jobkeep.local"],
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
