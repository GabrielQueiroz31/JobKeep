import type { Education, Experience, User } from "../types";

function parseStoredArray(value: unknown): unknown[] {
  if (Array.isArray(value)) return value;
  if (typeof value !== "string" || !value.trim()) return [];

  const text = value.trim();
  try {
    const parsed: unknown = JSON.parse(text);
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    // A legacy profile may contain plain comma-separated text.
    return text.startsWith("{") && text.endsWith("}")
      ? text
          .slice(1, -1)
          .split(",")
          .map((item) => item.trim().replace(/^"|"$/g, ""))
          .filter(Boolean)
      : text.split(/[,;\n]/).map((item) => item.trim()).filter(Boolean);
  }
}

function parseObjectArray<T extends object>(value: unknown): T[] {
  return parseStoredArray(value).filter(
    (item): item is T => item !== null && typeof item === "object",
  );
}

export function normalizeUser(user: User): User {
  return {
    ...user,
    skills: parseStoredArray(user.skills).filter(
      (item): item is string => typeof item === "string",
    ),
    preferredAreas: parseStoredArray(user.preferredAreas).filter(
      (item): item is string => typeof item === "string",
    ),
    experiences: parseObjectArray<Experience>(user.experiences),
    educationItems: parseObjectArray<Education>(user.educationItems),
  };
}
