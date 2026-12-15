import test from "node:test";
import assert from "node:assert/strict";
import {
  calculateCompatibility,
  salaryCompatibility,
  MINIMUM_MATCH_SCORE,
  MINIMUM_INTEREST_COMPATIBILITY_SCORE,
  COMPATIBILITY_WEIGHTS,
} from "./compatibility.js";

const candidate = (overrides = {}) => ({
  skills: ["Java", "Spring Boot", "PostgreSQL", "Git", "React"],
  experience: "5 anos",
  education: "Engenharia de Software",
  salaryMin: 5000,
  salaryMax: 10000,
  workMode: "Remoto",
  preferredAreas: ["Tecnologia"],
  location: "São Paulo, SP",
  ...overrides,
});

const job = (overrides = {}) => ({
  title: "Desenvolvedor Java",
  requirements: "Java, Spring Boot, PostgreSQL, Git",
  experienceYears: 5,
  education: "Engenharia de Software",
  salaryMin: 7000,
  salaryMax: 9000,
  mode: "Remoto",
  area: "Tecnologia",
  location: "São Paulo, SP",
  level: "Sênior",
  ...overrides,
});

test("a faixa oferecida totalmente dentro da pretensão resulta em 100% salarial", () => {
  assert.deepEqual(salaryCompatibility(candidate(), job()), {
    score: 100,
    overlap: { min: 7000, max: 9000 },
    label: "Faixa oferecida dentro da pretensão",
  });
});

test("faixas parcialmente sobrepostas recebem pontuação proporcional", () => {
  const result = salaryCompatibility(
    candidate({ salaryMin: 5000, salaryMax: 8000 }),
    job({ salaryMin: 7000, salaryMax: 10000 }),
  );
  assert.equal(result.score, 33);
  assert.deepEqual(result.overlap, { min: 7000, max: 8000 });
});

test("faixas sem interseção recebem zero", () => {
  assert.equal(
    salaryCompatibility(
      candidate({ salaryMin: 10000, salaryMax: 15000 }),
      job({ salaryMin: 5000, salaryMax: 8000 }),
    ).score,
    0,
  );
});

test("pretensão antiga de valor único é compatível quando está dentro da oferta", () => {
  assert.equal(
    salaryCompatibility(
      candidate({ salaryMin: 7500, salaryMax: 7500 }),
      job({ salaryMin: 7000, salaryMax: 10000 }),
    ).score,
    100,
  );
});

test("habilidades extras não reduzem a pontuação quando todos os requisitos são atendidos", () => {
  const result = calculateCompatibility(candidate(), job());
  assert.equal(result.factors.skills, 100);
});

test("atendimento parcial de habilidades calcula a proporção exigida", () => {
  const result = calculateCompatibility(
    candidate({ skills: ["Java", "Git"] }),
    job(),
  );
  assert.equal(result.factors.skills, 50);
});

test("experiência sem dados no perfil fica fora da cobertura", () => {
  const result = calculateCompatibility(candidate({ experience: undefined }), job({ experienceYears: 0, level: "Estágio" }));
  assert.equal(result.factors.experience, null);
});

test("experiência abaixo do mínimo é pontuada proporcionalmente", () => {
  const result = calculateCompatibility(candidate({ experience: "1 ano" }), job({ experienceYears: 5 }));
  assert.equal(result.factors.experience, 20);
});

test("todos os critérios atendidos permitem compatibilidade total e pesos somam 100%", () => {
  const result = calculateCompatibility(candidate(), job());
  assert.equal(result.score, 100);
  assert.equal(Object.values(COMPATIBILITY_WEIGHTS).reduce((a, b) => a + b, 0), 1);
});

test("dados desconhecidos aparecem como N/D e não somam pontos", () => {
  const result = calculateCompatibility({}, job());
  assert.equal(result.factors.skills, null);
  assert.equal(result.factors.salary, null);
  assert.equal(result.score, 0);
  assert.equal(result.coverage, 0);
});

test("a nota conserva os pesos ausentes e mostra a cobertura separadamente", () => {
  const result = calculateCompatibility(
    { skills: ["Java", "Git"] },
    job({ requirements: "Java, Spring Boot, PostgreSQL, Git", experienceYears: 0, level: "Estágio", education: "", salaryMin: undefined, salaryMax: undefined, salary: "", mode: "", area: "", location: "" }),
  );
  assert.equal(result.factors.skills, 50);
  assert.equal(result.coverage, 35);
  assert.equal(result.score, 18);
});

test("perfil quase vazio nÃ£o recebe compatibilidade perfeita sÃ³ pela modalidade", () => {
  const result = calculateCompatibility(
    { workMode: "Presencial" },
    job({ requirements: "", experienceYears: 0, level: "EstÃ¡gio", education: "", salaryMin: undefined, salaryMax: undefined, salary: "", mode: "Presencial", area: "", location: "" }),
  );
  assert.equal(result.factors.preferences, 100);
  assert.equal(result.coverage, 10);
  assert.equal(result.score, 10);
});

test("skills match without accents but do not match unrelated substrings", () => {
  const result = calculateCompatibility(
    candidate({ skills: ["Analise de Dados", "TypeScript"] }),
    job({ requirements: "Análise de Dados, JavaScript" }),
  );
  assert.equal(result.factors.skills, 50);
});

test("o limite de Match é explícito e não substitui o interesse mútuo", () => {
  assert.equal(MINIMUM_MATCH_SCORE, 50);
  assert.equal(MINIMUM_INTEREST_COMPATIBILITY_SCORE, 50);
  assert.ok(calculateCompatibility(candidate(), job()).score >= MINIMUM_MATCH_SCORE);
});

test("weights match the compatibility contract", () => {
  assert.deepEqual(COMPATIBILITY_WEIGHTS, { skills: 0.35, experience: 0.25, education: 0.15, salary: 0.15, preferences: 0.1 });
});

test("empty job requirements score 100 only when candidate skills are known", () => {
  assert.equal(calculateCompatibility(candidate(), job({ requirements: "" })).factors.skills, 100);
  assert.equal(calculateCompatibility({}, job({ requirements: "" })).factors.skills, null);
});

test("missing education data stays unknown even when the job has no requirement", () => {
  const result = calculateCompatibility(candidate({ education: "", educationItems: [] }), job({ education: "" }));
  assert.equal(result.factors.education, null);
});

test("overlapping experience periods are not double counted", () => {
  const result = calculateCompatibility(candidate({ experience: "", experiences: [
    { startDate: "2020-01", endDate: "2022-01" },
    { startDate: "2021-01", endDate: "2023-01" },
  ] }), job({ experienceYears: 3 }));
  assert.equal(result.factors.experience, 100);
});

test("partial salary overlap is proportional to the offered range", () => {
  assert.equal(salaryCompatibility(
    candidate({ salaryMin: 5000, salaryMax: 8000 }),
    job({ salaryMin: 7000, salaryMax: 10000 }),
  ).score, 33);
});

test("semantic skill matches accept equivalent wording returned by the AI", () => {
  const result = calculateCompatibility(
    candidate({ skills: [] }),
    job({ requirements: "Montagem de computadores" }),
    { matchedSkills: ["Montagem de computadores"] },
  );
  assert.equal(result.factors.skills, 100);
});

test("experience relevance contributes 30% while preserving the years score", () => {
  const result = calculateCompatibility(
    candidate({ experience: "1 ano", experiences: [] }),
    job({ experienceYears: 5 }),
    { experienceRelevance: 100 },
  );
  assert.equal(result.factors.experience, 44);
});
