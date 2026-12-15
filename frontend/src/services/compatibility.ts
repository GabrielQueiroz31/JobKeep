import type { Job, User } from "../types";

export const COMPATIBILITY_WEIGHTS = {
  skills: 35,
  experience: 25,
  education: 15,
  salary: 15,
  preferences: 10,
} as const;

export const MINIMUM_INTEREST_COMPATIBILITY_SCORE = 50;

export interface CompatibilityFactor {
  label: string;
  score: number | null;
  weight: number;
  note: string;
}

export interface SalaryOverlap {
  min: number;
  max: number;
  score: number | null;
  label: string;
}

export interface CompatibilityResult {
  score: number;
  coverage: number;
  factors: CompatibilityFactor[];
  salary: SalaryOverlap;
  recommendations: string[];
}

function stringList(value: unknown): string[] {
  if (Array.isArray(value)) {
    return value.filter((item): item is string => typeof item === "string");
  }
  if (typeof value !== "string" || !value.trim()) return [];
  try {
    const parsed: unknown = JSON.parse(value);
    if (Array.isArray(parsed)) {
      return parsed.filter((item): item is string => typeof item === "string");
    }
  } catch {
    // Legacy profile values may be comma-separated text.
  }
  return value.split(/[,;\n]/).map((item) => item.trim()).filter(Boolean);
}

function objectList<T extends object>(value: unknown): T[] {
  if (Array.isArray(value)) {
    return value.filter(
      (item): item is T => item !== null && typeof item === "object",
    );
  }
  if (typeof value !== "string" || !value.trim()) return [];
  try {
    const parsed: unknown = JSON.parse(value);
    return Array.isArray(parsed)
      ? parsed.filter(
          (item): item is T => item !== null && typeof item === "object",
        )
      : [];
  } catch {
    return [];
  }
}

function normalizeText(value: unknown): string {
  return String(value ?? "")
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLocaleLowerCase("pt-BR")
    .replace(/[^a-z0-9+#.]+/g, " ")
    .trim();
}

function skillMatches(required: string, candidateSkill: string): boolean {
  const requiredWords = normalizeText(required).split(/\s+/).filter(Boolean);
  const candidateWords = new Set(normalizeText(candidateSkill).split(/\s+/).filter(Boolean));
  return requiredWords.length > 0 && requiredWords.every((word) => candidateWords.has(word));
}

function numeric(value: unknown): number | null {
  if (value === null || value === undefined || value === "") return null;
  const parsed = typeof value === "number" ? value : Number(value);
  return Number.isFinite(parsed) && parsed >= 0 ? parsed : null;
}

export function parseLegacySalaryRange(salary?: string) {
  if (!salary) return { min: null, max: null };
  const amounts = salary.match(/\d[\d.\s]*/g)?.map((part) =>
    Number(part.replace(/[.\s]/g, "")),
  ).filter(Number.isFinite) ?? [];
  if (!amounts.length) return { min: null, max: null };
  return { min: amounts[0], max: amounts[1] ?? amounts[0] };
}

export function formatBRL(value: number) {
  return new Intl.NumberFormat("pt-BR", {
    style: "currency",
    currency: "BRL",
    maximumFractionDigits: 0,
  }).format(value);
}

export function formatBRLInput(value: number | string | null | undefined) {
  if (value === null || value === undefined || value === "") return "";
  const amount = typeof value === "number" ? value : Number(value);
  return Number.isFinite(amount)
    ? new Intl.NumberFormat("pt-BR", { maximumFractionDigits: 0 }).format(amount)
    : "";
}

export function parseBRLInput(value: FormDataEntryValue | null) {
  if (typeof value !== "string" || !value.trim()) return null;
  const digits = value.replace(/\D/g, "");
  return digits ? Number(digits) : null;
}

export function salaryCompatibility(candidate: User, job: Job): SalaryOverlap {
  const legacy = parseLegacySalaryRange(candidate.salary);
  const candidateMin = numeric(candidate.salaryMin) ?? legacy.min;
  const candidateMax = numeric(candidate.salaryMax) ?? legacy.max;
  const legacyJob = parseLegacySalaryRange(job.salary);
  const jobMin = numeric(job.salaryMin) ?? legacyJob.min;
  const jobMax = numeric(job.salaryMax) ?? legacyJob.max;
  if (candidateMin === null || candidateMax === null || jobMin === null || jobMax === null) {
    return { min: 0, max: 0, score: null, label: "Informe as faixas salariais para comparar." };
  }
  const min = Math.max(candidateMin, jobMin);
  const max = Math.min(candidateMax, jobMax);
  if (min > max) {
    return { min: 0, max: 0, score: 0, label: "As faixas não têm valores em comum." };
  }
  const offeredWidth = jobMax - jobMin;
  const overlapWidth = max - min;
  const entirelyInside = jobMin >= candidateMin && jobMax <= candidateMax;
  const candidateIsPoint = candidateMin === candidateMax;
  const candidatePointInsideOffer = candidateIsPoint && candidateMin >= jobMin && candidateMin <= jobMax;
  const score = entirelyInside || candidatePointInsideOffer
    ? 100
    : offeredWidth === 0
      ? 100
      : Math.max(1, Math.round((overlapWidth / offeredWidth) * 100));
  return {
    min,
    max,
    score,
    label: entirelyInside
      ? "A faixa oferecida está dentro da sua pretensão."
      : candidatePointInsideOffer
        ? "Sua pretensão está dentro da faixa oferecida."
        : "As faixas se cruzam parcialmente.",
  };
}

function experienceYears(candidate: User): number | null {
  const text = candidate.experience?.match(/(\d+(?:[.,]\d+)?)\s*anos?/i)?.[1]
    ?? candidate.experience?.trim().match(/^\d+(?:[.,]\d+)?$/)?.[0];
  const textYears = text ? Number(text.replace(",", ".")) : null;
  const experiences = objectList<{ startDate?: string; endDate?: string }>(candidate.experiences);
  if (textYears === null && !experiences.length) return null;
  const ranges = experiences.map((item) => {
    if (!item.startDate) return null;
    const start = new Date(item.startDate);
    const end = item.endDate ? new Date(item.endDate) : new Date();
    if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime())) return null;
    return [start.getTime(), end.getTime()] as const;
  });
  const sortedRanges = ranges.filter((range): range is readonly [number, number] => range !== null).sort((a, b) => a[0] - b[0]);
  let totalMilliseconds = 0;
  let rangeStart: number | null = null;
  let rangeEnd: number | null = null;
  for (const [start, end] of sortedRanges) {
    if (rangeStart === null || rangeEnd === null) {
      rangeStart = start;
      rangeEnd = end;
    } else if (start <= rangeEnd) {
      rangeEnd = Math.max(rangeEnd, end);
    } else {
      totalMilliseconds += rangeEnd - rangeStart;
      rangeStart = start;
      rangeEnd = end;
    }
  }
  if (rangeStart !== null && rangeEnd !== null) totalMilliseconds += rangeEnd - rangeStart;
  const calculated = totalMilliseconds / 31_557_600_000;
  return Math.max(textYears ?? 0, calculated);
}

export function calculateCompatibility(candidate: User, job: Job, semantic: { matchedSkills?: string[]; experienceRelevance?: number | null } = {}): CompatibilityResult {
  const recommendations: string[] = [];
  const requiredSkills = (job.requirements ?? "")
    .split(/[,;\n]/)
    .map((item) => item.trim())
    .filter(Boolean);
  const skills = stringList(candidate.skills);
  const semanticSkills = new Set(semantic.matchedSkills ?? []);
  const matchedSkills = requiredSkills.filter((required) =>
    skills.some((skill) => skillMatches(required, skill)) || semanticSkills.has(required),
  );
  const skillsScore = !requiredSkills.length
    ? skills.length || semanticSkills.size ? 100 : null
    : !skills.length && !semanticSkills.size
      ? null
      : Math.round((matchedSkills.length / requiredSkills.length) * 100);
  if (skillsScore !== null && skillsScore < 100) {
    const missing = requiredSkills.filter((required) => !matchedSkills.includes(required));
    recommendations.push(`Inclua ou desenvolva: ${missing.join(", ")}.`);
  }
  if (skillsScore === null) recommendations.push("Adicione suas habilidades ao perfil para comparar com a vaga.");

  const explicitYears = numeric(job.experienceYears);
  const levelYears: Record<string, number> = {
    estágio: 0,
    "estagio": 0,
    "júnior": 1,
    junior: 1,
    pleno: 3,
    "sênior": 5,
    senior: 5,
    especialista: 7,
  };
  const targetYears = explicitYears ?? levelYears[job.level.toLocaleLowerCase("pt-BR")] ?? 0;
  const candidateYears = experienceYears(candidate);
  const durationScore = candidateYears === null
    ? null
    : targetYears === 0
      ? 100
      : Math.min(100, Math.round((candidateYears / targetYears) * 100));
  const relevance = typeof semantic.experienceRelevance === "number" ? Math.max(0, Math.min(100, semantic.experienceRelevance)) : null;
  const experienceScore = durationScore === null || relevance === null || targetYears === 0 ? durationScore : Math.round(durationScore * .7 + relevance * .3);
  if (experienceScore !== null && experienceScore < 100) {
    recommendations.push(`A vaga pede cerca de ${targetYears} ano(s) de experiência; seu perfil informa ${candidateYears} ano(s).`);
  }
  if (experienceScore === null) recommendations.push("Informe suas experiências profissionais para avaliar esse requisito.");

  const educationText = [
    candidate.education ?? "",
    ...objectList<{ course?: string; level?: string }>(candidate.educationItems).map((item) => `${item.course ?? ""} ${item.level ?? ""}`),
  ].join(" ").toLocaleLowerCase("pt-BR");
  const educationRequirement = (job.education ?? "").trim().toLocaleLowerCase("pt-BR");
  const educationScore = !educationText.trim()
    ? null
    : !educationRequirement
      ? 100
      : educationRequirement.split(/[,/ ]+/).filter((word) => word.length > 3).some((word) => educationText.includes(word))
        ? 100
        : 0;
  if (educationScore === 0) recommendations.push(`Revise a formação exigida: ${job.education}.`);
  if (educationScore === null) recommendations.push("Informe sua formação acadêmica para comparar com a vaga.");

  const salary = salaryCompatibility(candidate, job);
  if (salary.score === 0) recommendations.push("Ajuste a pretensão salarial ou procure uma vaga com faixa compatível.");
  if (salary.score !== null && salary.score > 0 && salary.score < 100) {
    recommendations.push("A faixa salarial tem interseção parcial; revisar sua pretensão pode aumentar a compatibilidade.");
  }
  if (salary.score === null) recommendations.push("Informe a faixa salarial desejada para avaliar a compatibilidade salarial.");

  const preferenceScores: number[] = [];
  const preferredMode = candidate.workMode?.toLocaleLowerCase("pt-BR");
  if (preferredMode) {
    preferenceScores.push(preferredMode === "indiferente" || preferredMode === job.mode.toLocaleLowerCase("pt-BR") ? 100 : 0);
  }
  const areas = stringList(candidate.preferredAreas).map((area) => area.toLocaleLowerCase("pt-BR"));
  if (areas.length) {
    const jobArea = job.area.toLocaleLowerCase("pt-BR");
    preferenceScores.push(areas.some((area) => jobArea.includes(area) || area.includes(jobArea)) ? 100 : 0);
  }
  if (candidate.location && job.location && job.mode.toLocaleLowerCase("pt-BR") !== "remoto") {
    const candidateLocation = candidate.location.toLocaleLowerCase("pt-BR");
    const jobLocation = job.location.toLocaleLowerCase("pt-BR");
    preferenceScores.push(candidateLocation.includes(jobLocation) || jobLocation.includes(candidateLocation) ? 100 : 0);
  }
  const preferenceScore = preferenceScores.length
    ? Math.round(preferenceScores.reduce((sum, score) => sum + score, 0) / preferenceScores.length)
    : null;
  if (preferenceScore === null) recommendations.push("Informe suas preferências de modalidade e área profissional.");
  if (preferenceScore !== null && preferenceScore < 100) {
    recommendations.push("Revise modalidade, área de interesse e localização preferidas para esta vaga.");
  }

  const factors: CompatibilityFactor[] = [
    { label: "Habilidades e competências", score: skillsScore, weight: COMPATIBILITY_WEIGHTS.skills, note: skillsScore === null ? "Adicione habilidades ao perfil para comparar." : `${matchedSkills.length} de ${requiredSkills.length} competências atendidas.` },
    { label: "Experiência profissional", score: experienceScore, weight: COMPATIBILITY_WEIGHTS.experience, note: targetYears === 0 ? "A vaga não exige experiência mínima." : experienceScore === null ? "Experiência ainda não informada no perfil." : `${candidateYears} de ${targetYears} ano(s) desejado(s).` },
    { label: "Formação acadêmica", score: educationScore, weight: COMPATIBILITY_WEIGHTS.education, note: !educationRequirement ? "A vaga não exige formação específica." : educationScore === null ? "Formação ainda não informada no perfil." : educationScore === 100 ? "Formação compatível com a vaga." : "Requisito de formação não identificado no perfil." },
    { label: "Compatibilidade salarial", score: salary.score, weight: COMPATIBILITY_WEIGHTS.salary, note: salary.label },
    { label: "Preferências de trabalho", score: preferenceScore, weight: COMPATIBILITY_WEIGHTS.preferences, note: preferenceScore === null ? "Informe modalidade e área de interesse para comparar." : "Considera modalidade, área e localização informadas." },
  ];
  const coverage = factors.reduce((sum, factor) => sum + (factor.score === null ? 0 : factor.weight), 0);
  const score = Math.round(factors.reduce((sum, factor) => sum + (factor.score ?? 0) * factor.weight, 0) / 100);
  return { score, coverage, factors, salary, recommendations };
}
