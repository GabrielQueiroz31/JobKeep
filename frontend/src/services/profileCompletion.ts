import type { User } from "../types";

export const MINIMUM_INTEREST_PROFILE_COMPLETION = 60;

export function calculateProfileCompletion(user: User): number {
  const experienceItems = user.experiences ?? [];
  const educationItems = user.educationItems ?? [];
  const hasExperience = Boolean(user.experience?.trim() || experienceItems.length);
  const hasEducation = Boolean(user.education?.trim() || educationItems.length);
  const hasSalary = (user.salaryMin != null && user.salaryMax != null) || Boolean(user.salary?.trim());
  const checks = [
    Boolean(user.name.trim()),
    Boolean(user.title?.trim()),
    Boolean(user.location?.trim()),
    Boolean(user.phone?.trim()),
    Boolean(user.bio?.trim()),
    (user.skills?.length ?? 0) > 0,
    hasExperience,
    hasEducation,
    Boolean(user.workMode?.trim()),
    hasSalary,
  ];
  return Math.round(checks.filter(Boolean).length / checks.length * 100);
}

const companyProfileFields = [
  {
    label: "nome da empresa",
    complete: (user: User) => Boolean(user.companyName?.trim() || user.name.trim()),
  },
  {
    label: "nome do responsável",
    complete: (user: User) => Boolean(user.name.trim()),
  },
  {
    label: "e-mail de contato",
    complete: (user: User) => Boolean(user.email.trim()),
  },
  {
    label: "logo da empresa",
    complete: (user: User) => Boolean(user.companyLogoUrl?.trim()),
  },
  {
    label: "setor de atuação",
    complete: (user: User) => Boolean(user.industry?.trim()),
  },
  {
    label: "localização",
    complete: (user: User) => Boolean(user.location?.trim()),
  },
  {
    label: "descrição da empresa",
    complete: (user: User) => Boolean(user.bio?.trim()),
  },
  { label: "site", complete: (user: User) => Boolean(user.website?.trim()) },
  {
    label: "telefone de contato",
    complete: (user: User) => Boolean(user.phone?.trim()),
  },
  {
    label: "tamanho da equipe",
    complete: (user: User) => Boolean(user.size?.trim()),
  },
];

export function calculateCompanyProfileCompletion(user: User): number {
  const completed = companyProfileFields.filter((field) => field.complete(user)).length;
  return Math.round(completed / companyProfileFields.length * 100);
}

export function getMissingCompanyProfileFields(user: User): string[] {
  return companyProfileFields
    .filter((field) => !field.complete(user))
    .map((field) => field.label);
}
