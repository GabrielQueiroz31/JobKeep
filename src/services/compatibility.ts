import type { Job, User } from "../types";

export interface CompatibilityFactor {
  label: string;
  score: number;
  weight: number;
}

export interface CompatibilityResult {
  score: number;
  factors: CompatibilityFactor[];
}

function parseMoney(value?: string) {
  if (!value) return null;
  const match = value.replace(/\s/g, "").match(/\d[\d.]*/);
  if (!match) return null;
  const amount = Number(match[0].replace(/\./g, ""));
  return Number.isFinite(amount) ? amount : null;
}

function yearCount(value?: string) {
  if (!value) return 0;
  const match = value.match(/(\d+(?:[.,]\d+)?)/);
  return match ? Number(match[1].replace(",", ".")) : 0;
}

export function calculateCompatibility(
  candidate: User,
  job: Job,
): CompatibilityResult {
  // Legacy profiles may contain JSON text or plain text instead of arrays.
  const asStringList = (value: unknown): string[] => {
    if (Array.isArray(value)) {
      return value.filter((item): item is string => typeof item === "string");
    }
    if (typeof value !== "string" || !value.trim()) return [];
    try {
      const parsed: unknown = JSON.parse(value);
      if (Array.isArray(parsed)) {
        return parsed.filter(
          (item): item is string => typeof item === "string",
        );
      }
    } catch {
      // Older profiles stored comma-separated values.
    }
    return value.split(/[,;\n]/).map((item) => item.trim()).filter(Boolean);
  };
  const asObjectList = <T extends object>(value: unknown): T[] => {
    if (Array.isArray(value)) {
      return value.filter(
        (item): item is T => Boolean(item) && typeof item === "object",
      );
    }
    if (typeof value !== "string" || !value.trim()) return [];
    try {
      const parsed: unknown = JSON.parse(value);
      return Array.isArray(parsed)
        ? parsed.filter(
            (item): item is T => Boolean(item) && typeof item === "object",
          )
        : [];
    } catch {
      return [];
    }
  };

  const skills = asStringList(candidate.skills).map((skill) =>
    skill.toLowerCase(),
  );
  const experiences = asObjectList<{
    startDate?: string;
    endDate?: string;
  }>(candidate.experiences);
  const required = job.requirements
    .split(/[,;\n]/)
    .map((item) => item.trim().toLowerCase())
    .filter(Boolean);
  const matchingSkills = required.filter((skill) =>
    skills.some(
      (candidateSkill) =>
        candidateSkill.includes(skill) || skill.includes(candidateSkill),
    ),
  );
  const skillScore = required.length
    ? Math.round((matchingSkills.length / required.length) * 100)
    : 70;

  const years = Math.max(
    yearCount(candidate.experience),
    ...experiences.map((experience) => {
      if (!experience.startDate) return 0;
      const start = new Date(experience.startDate);
      const end = experience.endDate
        ? new Date(experience.endDate)
        : new Date();
      if (Number.isNaN(start.getTime())) return 0;
      return Math.max(0, (end.getTime() - start.getTime()) / 31_557_600_000);
    }),
  );
  const targetYears =
    job.experienceYears ??
    { Estágio: 0, Júnior: 1, Pleno: 3, Sênior: 5, Especialista: 7 }[
      job.level
    ] ??
    2;
  const experienceScore =
    targetYears === 0
      ? 100
      : Math.min(100, Math.round((years / targetYears) * 100));

  const candidateEducation = [
    candidate.education ?? "",
    ...asObjectList<{ course?: string; level?: string }>(
      candidate.educationItems,
    ).map(
      (item) => `${item.course} ${item.level}`,
    ),
  ]
    .join(" ")
    .toLowerCase();
  const educationScore = !job.education
    ? 75
    : job.education
          .toLowerCase()
          .split(/[,/ ]+/)
          .filter((word) => word.length > 3)
          .some((word) => candidateEducation.includes(word))
      ? 100
      : candidateEducation
        ? 35
        : 20;

  const expectedSalary = parseMoney(candidate.salary);
  const salaryScore =
    expectedSalary === null || job.salaryMax === undefined
      ? 70
      : expectedSalary <= job.salaryMax
        ? expectedSalary >= (job.salaryMin ?? 0)
          ? 100
          : 85
        : Math.max(0, Math.round((job.salaryMax / expectedSalary) * 100));

  const preferredMode = candidate.workMode?.toLowerCase();
  const modeScore =
    !preferredMode || preferredMode === "indiferente"
      ? 75
      : preferredMode === job.mode.toLowerCase()
        ? 100
        : 35;
  const preferredAreas = asStringList(candidate.preferredAreas).map((area) =>
    area.toLowerCase(),
  );
  const areaScore = !preferredAreas.length
    ? 75
    : preferredAreas.some(
        (area) =>
          job.area.toLowerCase().includes(area) ||
          area.includes(job.area.toLowerCase()),
      )
      ? 100
      : 30;
  const preferenceScore = Math.round(modeScore * 0.6 + areaScore * 0.4);

  const factors = [
    { label: "Habilidades", score: skillScore, weight: 0.45 },
    { label: "Experiência", score: experienceScore, weight: 0.2 },
    { label: "Formação", score: educationScore, weight: 0.1 },
    { label: "Pretensão salarial", score: salaryScore, weight: 0.15 },
    { label: "Preferências", score: preferenceScore, weight: 0.1 },
  ];
  return {
    score: Math.max(
      0,
      Math.min(
        100,
        Math.round(
          factors.reduce(
            (sum, factor) => sum + factor.score * factor.weight,
            0,
          ),
        ),
      ),
    ),
    factors,
  };
}
