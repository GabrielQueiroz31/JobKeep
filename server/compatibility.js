export const COMPATIBILITY_WEIGHTS = Object.freeze({
  skills: 0.35,
  experience: 0.25,
  education: 0.15,
  salary: 0.15,
  preferences: 0.1,
});

export const MINIMUM_MATCH_SCORE = 50;
export const MINIMUM_INTEREST_COMPATIBILITY_SCORE = 50;

function list(value) {
  if (Array.isArray(value)) return value;
  if (typeof value !== "string" || !value.trim()) return [];
  try {
    const parsed = JSON.parse(value);
    if (Array.isArray(parsed)) return parsed;
  } catch {
    // Legacy profiles may store comma-separated values.
  }
  return value.split(/[,;\n]/).map((item) => item.trim()).filter(Boolean);
}

function normalizeText(value) {
  return String(value ?? "")
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLocaleLowerCase("pt-BR")
    .replace(/[^a-z0-9+#.]+/g, " ")
    .trim();
}

function skillMatches(required, candidateSkill) {
  const requiredNormalized = normalizeText(required);
  const skillNormalized = normalizeText(candidateSkill);
  return requiredNormalized === skillNormalized ||
    requiredNormalized.split(/\s+/).every((word) => skillNormalized.split(/\s+/).includes(word));
}

function numberOrNull(value) {
  if (value === null || value === undefined || value === "") return null;
  const number = Number(value);
  return Number.isFinite(number) && number >= 0 ? number : null;
}

function legacyRange(value) {
  if (!value || typeof value !== "string") return { min: null, max: null };
  const amounts = value.match(/\d[\d.]*/g)?.map((part) => Number(part.replace(/\./g, ""))).filter(Number.isFinite) ?? [];
  return amounts.length
    ? { min: amounts[0], max: amounts[1] ?? amounts[0] }
    : { min: null, max: null };
}

function yearsFromText(value) {
  if (!value) return null;
  const match = String(value).match(/(\d+(?:[.,]\d+)?)\s*anos?/i)
    ?? String(value).trim().match(/^\d+(?:[.,]\d+)?$/);
  return match ? Number(match[1].replace(",", ".")) : null;
}

function durationYears(experience) {
  if (!experience || typeof experience !== "object" || !experience.startDate) {
    return 0;
  }
  const start = new Date(experience.startDate);
  const end = experience.endDate ? new Date(experience.endDate) : new Date();
  if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime())) return 0;
  return [start.getTime(), end.getTime()];
}

export function salaryCompatibility(candidate, job) {
  const oldCandidateRange = legacyRange(candidate.salary);
  const oldJobRange = legacyRange(job.salary);
  const candidateMin = numberOrNull(candidate.salaryMin) ?? oldCandidateRange.min;
  const candidateMax = numberOrNull(candidate.salaryMax) ?? oldCandidateRange.max;
  const jobMin = numberOrNull(job.salaryMin ?? job.salary_min) ?? oldJobRange.min;
  const jobMax = numberOrNull(job.salaryMax ?? job.salary_max) ?? oldJobRange.max;
  if (candidateMin === null || candidateMax === null || jobMin === null || jobMax === null) {
    return { score: null, overlap: null, label: "Faixas não informadas" };
  }
  const overlapMin = Math.max(candidateMin, jobMin);
  const overlapMax = Math.min(candidateMax, jobMax);
  if (overlapMin > overlapMax) {
    return { score: 0, overlap: null, label: "Faixas sem interseção" };
  }
  const offeredWidth = jobMax - jobMin;
  const overlapWidth = overlapMax - overlapMin;
  const score = offeredWidth === 0 ? 100 : Math.round((overlapWidth / offeredWidth) * 100);
  const fullyWithin = jobMin >= candidateMin && jobMax <= candidateMax;
  const candidatePointInsideOffer = candidateMin === candidateMax && candidateMin >= jobMin && candidateMin <= jobMax;
  return {
    score: fullyWithin || candidatePointInsideOffer ? 100 : Math.max(1, score),
    overlap: { min: overlapMin, max: overlapMax },
    label: fullyWithin
      ? "Faixa oferecida dentro da pretensão"
      : candidatePointInsideOffer
        ? "Pretensão dentro da faixa oferecida"
        : "Interseção parcial",
  };
}

export function calculateCompatibility(candidate, job, semantic = {}) {
  const requiredSkills = String(job.requirements ?? "")
    .split(/[,;\n]/).map((item) => item.trim()).filter(Boolean);
  const candidateSkills = list(candidate.skills)
    .filter((item) => typeof item === "string")
    .map((item) => item.trim());
  const semanticSkillMatches = new Set(Array.isArray(semantic.matchedSkills) ? semantic.matchedSkills : []);
  const matchedRequiredSkills = requiredSkills.filter((skill) => candidateSkills.some((candidateSkill) => skillMatches(skill, candidateSkill)) || semanticSkillMatches.has(skill));
  const skillScore = !requiredSkills.length
    ? candidateSkills.length || semanticSkillMatches.size ? 100 : null
    : !candidateSkills.length && !semanticSkillMatches.size
      ? null
      : Math.round(matchedRequiredSkills.length / requiredSkills.length * 100);

  const requiredYears = numberOrNull(job.experienceYears ?? job.experience_years);
  const experienceTexts = yearsFromText(candidate.experience);
  const experiences = list(candidate.experiences).filter((item) => item && typeof item === "object");
  const knownExperience = experienceTexts !== null || experiences.length > 0;
  const ranges = experiences.map(durationYears).filter(Boolean).sort((a, b) => a[0] - b[0]);
  let totalMilliseconds = 0;
  let rangeStart = null;
  let rangeEnd = null;
  for (const [start, end] of ranges) {
    if (rangeStart === null) { rangeStart = start; rangeEnd = end; }
    else if (start <= rangeEnd) rangeEnd = Math.max(rangeEnd, end);
    else { totalMilliseconds += rangeEnd - rangeStart; rangeStart = start; rangeEnd = end; }
  }
  if (rangeStart !== null) totalMilliseconds += rangeEnd - rangeStart;
  const years = Math.max(experienceTexts ?? 0, totalMilliseconds / 31_557_600_000);
  const levelYears = { estágio: 0, junior: 1, "júnior": 1, pleno: 3, senior: 5, "sênior": 5, especialista: 7 };
  const targetYears = requiredYears ?? levelYears[String(job.level ?? "").toLocaleLowerCase("pt-BR")] ?? 0;
  const durationScore = !knownExperience
    ? null
    : targetYears === 0
      ? 100
      : Math.min(100, Math.round(years / targetYears * 100));
  const relevance = Number.isFinite(semantic.experienceRelevance) ? Math.max(0, Math.min(100, semantic.experienceRelevance)) : null;
  const experienceScore = durationScore === null || relevance === null || targetYears === 0
    ? durationScore
    : Math.round(durationScore * 0.7 + relevance * 0.3);

  const educationParts = [candidate.education ?? "", ...list(candidate.educationItems).filter((item) => item && typeof item === "object").map((item) => `${item.course ?? ""} ${item.level ?? ""}`)];
  const educationText = educationParts.join(" ").toLocaleLowerCase("pt-BR");
  const educationRequirement = String(job.education ?? "").trim().toLocaleLowerCase("pt-BR");
  const educationScore = !educationText.trim()
    ? null
    : !educationRequirement
      ? 100
      : educationRequirement.split(/[,/ ]+/).filter((word) => word.length > 3).some((word) => educationText.includes(word)) ? 100 : 0;

  const salary = salaryCompatibility(candidate, job);
  const preferences = [];
  const preferredMode = String(candidate.workMode ?? "").toLocaleLowerCase("pt-BR");
  const jobMode = String(job.mode ?? "").toLocaleLowerCase("pt-BR");
  if (preferredMode) preferences.push(preferredMode === "indiferente" || preferredMode === jobMode ? 100 : 0);
  const preferredAreas = list(candidate.preferredAreas).filter((item) => typeof item === "string");
  if (preferredAreas.length) {
    const area = String(job.area ?? "").toLocaleLowerCase("pt-BR");
    preferences.push(preferredAreas.some((item) => area.includes(item.toLocaleLowerCase("pt-BR")) || item.toLocaleLowerCase("pt-BR").includes(area)) ? 100 : 0);
  }
  if (candidate.location && job.location && jobMode !== "remoto") {
    const candidateLocation = String(candidate.location).toLocaleLowerCase("pt-BR");
    const jobLocation = String(job.location).toLocaleLowerCase("pt-BR");
    preferences.push(candidateLocation.includes(jobLocation) || jobLocation.includes(candidateLocation) ? 100 : 0);
  }
  const preferenceScore = preferences.length ? Math.round(preferences.reduce((sum, score) => sum + score, 0) / preferences.length) : null;

  const scores = {
    skills: skillScore,
    experience: experienceScore,
    education: educationScore,
    salary: salary.score,
    preferences: preferenceScore,
  };
  const coverage = Object.entries(scores).reduce((sum, [key, score]) => sum + (score === null ? 0 : COMPATIBILITY_WEIGHTS[key] * 100), 0);
  const score = Math.round(
    Object.entries(scores).reduce((sum, [key, value]) =>
      sum + (value === null ? 0 : value) * COMPATIBILITY_WEIGHTS[key], 0,
    ),
  );
  return { score, coverage, factors: scores, salary, matchedSkills: matchedRequiredSkills, experienceRelevance: relevance };
}
