export type Role = "candidate" | "company" | "admin";
export type InterestAction = "like" | "skip";
export type ApplicationStatus =
  "Enviada" | "Em análise" | "Em andamento" | "Aprovada" | "Rejeitada";

export interface Experience {
  id: string;
  role: string;
  company: string;
  location?: string;
  startDate: string;
  endDate: string;
  description: string;
}

export interface Education {
  id: string;
  course: string;
  institution: string;
  level: string;
  startDate: string;
  endDate: string;
}

export interface ResumeAsset {
  name: string;
  mimeType: string;
  size: number;
  dataUrl: string;
}

export interface User {
  id: string;
  name: string;
  email: string;
  role: Role;
  password?: string;
  title?: string;
  location?: string;
  phone?: string;
  salary?: string;
  salaryMin?: number | null;
  salaryMax?: number | null;
  workMode?: string;
  preferredAreas?: string[];
  bio?: string;
  skills?: string[];
  experience?: string;
  education?: string;
  experiences?: Experience[];
  educationItems?: Education[];
  projects?: ResumeImportDraft["projects"];
  certifications?: string[];
  resume?: ResumeAsset | null;
  profilePhotoUrl?: string;
  companyName?: string;
  website?: string;
  industry?: string;
  size?: string;
  companyLogoUrl?: string;
  companyBannerColor?: string;
  companyFontFamily?: string;
  createdAt?: string;
  active?: boolean;
}

export interface ResumeImportDraft {
  resume?: ResumeAsset;
  title: string;
  location: string;
  bio: string;
  skills: string[];
  experiences: Experience[];
  educationItems: Education[];
  projects: { id: string; title: string; description: string; technologies: string[]; url: string }[];
  certifications: string[];
}

export interface Job {
  id: string;
  companyId: string;
  company: string;
  title: string;
  area: string;
  location: string;
  mode: string;
  level: string;
  salary: string;
  salaryMin?: number;
  salaryMax?: number;
  salaryConfidential?: boolean;
  education?: string;
  experienceYears?: number;
  description: string;
  requirements: string;
  logoUrl?: string;
  bannerUrl?: string;
  bannerColor?: string;
  companyFontFamily?: string;
  createdAt: string;
  active?: boolean;
}

export interface Interest {
  userId: string;
  jobId: string;
  action: InterestAction;
  createdAt?: string;
}

export interface CompanyInterest {
  companyId: string;
  candidateId: string;
  jobId: string;
  action: InterestAction;
  createdAt: string;
}

export interface Application {
  id: string;
  candidateId: string;
  jobId: string;
  status: ApplicationStatus;
  createdAt: string;
  updatedAt: string;
}

export interface JobMatch {
  id: string;
  candidateId: string;
  companyId: string;
  jobId: string;
  createdAt: string;
  notificationId?: string;
}

export interface ChatMessage {
  id: string;
  matchId: string;
  senderId: string;
  content: string;
  createdAt: string;
}

export interface AppNotification {
  id: string;
  userId: string;
  title: string;
  message: string;
  type: "match" | "message" | "application" | "job" | "system";
  read: boolean;
  matchId?: string | null;
  createdAt: string;
}

export interface Store {
  users: User[];
  jobs: Job[];
  interests: Interest[];
  companyInterests: CompanyInterest[];
  savedJobs: string[];
  applications: Application[];
  matches: JobMatch[];
  messages: ChatMessage[];
  notifications: AppNotification[];
  semanticAssessments: { candidateId: string; jobId: string; matchedSkills: string[]; experienceRelevance: number | null }[];
  session: string | null;
}
