const TOKEN_KEY = "jobkeep-token";
const API_BASE_URL = (import.meta.env.VITE_API_BASE_URL || "/api").replace(/\/$/, "");

export function getToken() {
  return localStorage.getItem(TOKEN_KEY);
}

export function setToken(token: string | null) {
  if (token) localStorage.setItem(TOKEN_KEY, token);
  else localStorage.removeItem(TOKEN_KEY);
}

export async function apiRequest<T>(path: string, options: RequestInit = {}) {
  const token = getToken();
  const headers = new Headers(options.headers);
  if (options.body && !(options.body instanceof FormData)) headers.set("Content-Type", "application/json");
  if (token) headers.set("Authorization", `Bearer ${token}`);

  let response: Response;
  try {
    response = await fetch(`${API_BASE_URL}${path}`, { ...options, headers });
  } catch {
    throw new Error("Não foi possível conectar ao JobKeep. Confira se a API está em execução e tente novamente.");
  }
  if (response.status === 204) return undefined as T;

  const payload = (await response.json().catch(() => ({}))) as {
    error?: string;
  };
  if (!response.ok) {
    if (response.status === 401) setToken(null);
    const message = payload.error || (response.status >= 500
      ? `O servidor do JobKeep teve uma falha temporária (${response.status}). Tente novamente em instantes.`
      : `Não foi possível concluir a operação (${response.status}).`);
    throw new Error(message);
  }
  return payload as T;
}
