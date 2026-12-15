import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";
import { apiRequest, getToken, setToken } from "./api";
import { normalizeUser } from "./services/normalizeUser";
import type {
  Application,
  ApplicationStatus,
  AppNotification,
  ChatMessage,
  CompanyInterest,
  Interest,
  Job,
  JobMatch,
  Store,
  User,
} from "./types";

const emptyStore: Store = {
  users: [],
  jobs: [],
  interests: [],
  companyInterests: [],
  savedJobs: [],
  applications: [],
  matches: [],
  messages: [],
  notifications: [],
  semanticAssessments: [],
  session: null,
};

interface Bootstrap {
  user: User;
  users?: User[];
  jobs: Job[];
  interests: Interest[];
  savedJobs: string[];
  companyInterests?: CompanyInterest[];
  applications?: Application[];
  matches?: JobMatch[];
  messages?: ChatMessage[];
  notifications?: AppNotification[];
  semanticAssessments?: Store["semanticAssessments"];
}

interface ContextValue {
  data: Store;
  user: User | null;
  initializing: boolean;
  newMatch: JobMatch | null;
  clearNewMatch: () => void;
  register: (user: User) => Promise<string | null>;
  login: (email: string, password: string) => Promise<string | null>;
  logout: () => void;
  updateUser: (user: User) => Promise<void>;
  saveJob: (job: Job) => Promise<void>;
  deleteJob: (id: string) => Promise<void>;
  respond: (jobId: string, action: "like" | "skip") => Promise<void>;
  toggleSaved: (jobId: string) => Promise<void>;
  respondToCandidate: (
    candidateId: string,
    jobId: string,
    action: "like" | "skip",
  ) => Promise<void>;
  updateApplication: (id: string, status: ApplicationStatus) => Promise<void>;
  sendMessage: (matchId: string, content: string) => Promise<void>;
  markNotificationRead: (id: string) => Promise<void>;
  markAllNotificationsRead: () => Promise<void>;
  deleteAccount: () => Promise<void>;
  adminSetUserActive: (id: string, active: boolean) => Promise<void>;
  adminDeleteUser: (id: string) => Promise<void>;
  adminDeleteJob: (id: string) => Promise<void>;
  restoreDemo: () => Promise<void>;
}

const StoreContext = createContext<ContextValue | null>(null);

export function StoreProvider({ children }: { children: ReactNode }) {
  const [data, setData] = useState<Store>(emptyStore);
  const [initializing, setInitializing] = useState(true);
  const [newMatch, setNewMatch] = useState<JobMatch | null>(null);

  const applyBootstrap = useCallback((result: Bootstrap) => {
    const sessionUser = normalizeUser(result.user);
    setData({
      ...emptyStore,
      users: (result.users ?? [result.user]).map(normalizeUser),
      jobs: result.jobs,
      interests: result.interests,
      companyInterests: result.companyInterests ?? [],
      savedJobs: result.savedJobs,
      applications: result.applications ?? [],
      matches: result.matches ?? [],
      messages: result.messages ?? [],
      notifications: result.notifications ?? [],
      semanticAssessments: result.semanticAssessments ?? [],
      session: sessionUser.id,
    });
    const pendingMatchNotice = (result.notifications ?? []).find(
      (item) => item.type === "match" && !item.read && item.matchId,
    );
    const pendingMatch = pendingMatchNotice
      ? (result.matches ?? []).find((item) => item.id === pendingMatchNotice.matchId)
      : undefined;
    if (pendingMatch && pendingMatchNotice) {
      setNewMatch((current) => current ?? { ...pendingMatch, notificationId: pendingMatchNotice.id });
    }
  }, []);

  const loadSession = useCallback(async () => {
    const result = await apiRequest<Bootstrap>("/bootstrap");
    applyBootstrap(result);
    return result;
  }, [applyBootstrap]);

  const establishSession = useCallback(async (token: string, returnedUser: User) => {
    setToken(token);
    const sessionUser = normalizeUser(returnedUser);
    setData({ ...emptyStore, users: [sessionUser], session: sessionUser.id });
    try {
      await loadSession();
    } catch {
      // O perfil básico retornado pela autenticação mantém a sessão utilizável.
    }
  }, [loadSession]);

  const refresh = useCallback(async () => {
    return loadSession();
  }, [loadSession]);

  useEffect(() => {
    if (!getToken()) {
      setInitializing(false);
      return;
    }
    loadSession()
      .catch(() => {
        setToken(null);
        setData(emptyStore);
      })
      .finally(() => setInitializing(false));
  }, [loadSession]);

  const user = data.users.find((item) => item.id === data.session) ?? null;

  const value = useMemo<ContextValue>(
    () => ({
      data,
      user,
      initializing,
      newMatch,
      clearNewMatch: () => setNewMatch(null),
      register: async (newUser) => {
        try {
          const result = await apiRequest<{ token: string; user: User }>("/auth/register", {
            method: "POST",
            body: JSON.stringify(newUser),
          });
          await establishSession(result.token, result.user);
          return null;
        } catch (error) {
          return error instanceof Error
            ? error.message
            : "Não foi possível criar a conta.";
        }
      },
      login: async (email, password) => {
        try {
          const result = await apiRequest<{ token: string; user: User }>("/auth/login", {
            method: "POST",
            body: JSON.stringify({ email, password }),
          });
          await establishSession(result.token, result.user);
          return null;
        } catch (error) {
          return error instanceof Error
            ? error.message
            : "Não foi possível entrar.";
        }
      },
      logout: () => {
        setToken(null);
        setData(emptyStore);
        setNewMatch(null);
      },
      updateUser: async (updatedUser) => {
        const result = await apiRequest<{ user: User }>("/me", {
          method: "PATCH",
          body: JSON.stringify(updatedUser),
        });
        setData((current) => ({
          ...current,
          users: current.users.map((item) =>
            item.id === result.user.id ? normalizeUser(result.user) : item,
          ),
        }));
      },
      saveJob: async (job) => {
        const exists = data.jobs.some((item) => item.id === job.id);
        await apiRequest(exists ? `/jobs/${job.id}` : "/jobs", {
          method: exists ? "PUT" : "POST",
          body: JSON.stringify(job),
        });
        await refresh();
      },
      deleteJob: async (id) => {
        await apiRequest(`/jobs/${id}`, { method: "DELETE" });
        await refresh();
      },
      respond: async (jobId, action) => {
        const result = await apiRequest<{ match: JobMatch | null }>(`/jobs/${jobId}/interest`, {
          method: "PUT",
          body: JSON.stringify({ action }),
        });
        if (result?.match) setNewMatch(result.match);
        if (user) {
          setData((current) => ({
            ...current,
            interests: [
              ...current.interests.filter((item) => !(item.userId === user.id && item.jobId === jobId)),
              { userId: user.id, jobId, action },
            ],
          }));
        }
        void refresh().catch(() => undefined);
      },
      toggleSaved: async (jobId) => {
        const saved = data.savedJobs.includes(jobId);
        await apiRequest(`/jobs/${jobId}/saved`, {
          method: saved ? "DELETE" : "PUT",
        });
        await refresh();
      },
      respondToCandidate: async (candidateId, jobId, action) => {
        const result = await apiRequest<{ match: JobMatch | null }>(`/jobs/${jobId}/company-interest`, {
          method: "PUT",
          body: JSON.stringify({ candidateId, action }),
        });
        await refresh();
        if (result?.match) setNewMatch(result.match);
      },
      updateApplication: async (id, status) => {
        await apiRequest(`/applications/${id}`, {
          method: "PATCH",
          body: JSON.stringify({ status }),
        });
        await refresh();
      },
      sendMessage: async (matchId, content) => {
        await apiRequest(`/matches/${matchId}/messages`, {
          method: "POST",
          body: JSON.stringify({ content }),
        });
        await refresh();
      },
      markNotificationRead: async (id) => {
        await apiRequest(`/notifications/${id}/read`, { method: "PATCH" });
        await refresh();
      },
      markAllNotificationsRead: async () => {
        await apiRequest("/notifications/read-all", { method: "POST" });
        await refresh();
      },
      deleteAccount: async () => {
        await apiRequest("/me", { method: "DELETE" });
        setToken(null);
        setData(emptyStore);
      },
      adminSetUserActive: async (id, active) => {
        await apiRequest(`/admin/users/${id}/active`, {
          method: "PATCH",
          body: JSON.stringify({ active }),
        });
        await refresh();
      },
      adminDeleteUser: async (id) => {
        await apiRequest(`/admin/users/${id}`, { method: "DELETE" });
        await refresh();
      },
      adminDeleteJob: async (id) => {
        await apiRequest(`/admin/jobs/${id}`, { method: "DELETE" });
        await refresh();
      },
      restoreDemo: async () => {
        await apiRequest("/admin/demo/restore", { method: "POST" });
        await refresh();
      },
    }),
    [data, establishSession, initializing, loadSession, newMatch, refresh, user],
  );

  return (
    <StoreContext.Provider value={value}>{children}</StoreContext.Provider>
  );
}

export function useStore() {
  const context = useContext(StoreContext);
  if (!context) throw new Error("StoreProvider ausente");
  return context;
}
