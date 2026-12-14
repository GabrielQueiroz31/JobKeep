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
