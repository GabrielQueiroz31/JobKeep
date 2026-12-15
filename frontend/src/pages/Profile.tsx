import { useRef, useState, type FormEvent } from "react";
import {
  Building2,
  Check,
  MapPin,
  Pencil,
  Plus,
  FileText,
  Trash2,
  UserRound,
  X,
} from "lucide-react";
import { useLocation, useNavigate } from "react-router-dom";
import { Button, Modal, PageHeading } from "../components/UI";
import { useStore } from "../store";
import { apiRequest } from "../api";
import type { Education, Experience } from "../types";
import type { ResumeImportDraft } from "../types";
import { formatBRL, formatBRLInput, parseBRLInput, parseLegacySalaryRange } from "../services/compatibility";
import {
  calculateCompanyProfileCompletion,
  calculateProfileCompletion,
  getMissingCompanyProfileFields,
} from "../services/profileCompletion";

const companyFonts = [
  { label: "Arial", value: "Arial, sans-serif" },
  { label: "Arial Black", value: '"Arial Black", sans-serif' },
  { label: "Trebuchet MS", value: '"Trebuchet MS", sans-serif' },
  { label: "Verdana", value: "Verdana, sans-serif" },
  { label: "Tahoma", value: "Tahoma, sans-serif" },
  { label: "Segoe UI", value: '"Segoe UI", sans-serif' },
  { label: "Calibri", value: "Calibri, sans-serif" },
  { label: "Franklin Gothic", value: '"Franklin Gothic Medium", sans-serif' },
  { label: "Gill Sans", value: '"Gill Sans", sans-serif' },
  { label: "Impact", value: "Impact, sans-serif" },
  { label: "Georgia", value: "Georgia, serif" },
  { label: "Times New Roman", value: '"Times New Roman", serif' },
  { label: "Palatino", value: '"Palatino Linotype", serif' },
  { label: "Garamond", value: "Garamond, serif" },
  { label: "Cambria", value: "Cambria, serif" },
  { label: "System UI", value: "system-ui, sans-serif" },
  { label: "Lucida Sans", value: '"Lucida Sans Unicode", sans-serif' },
  { label: "Courier New", value: '"Courier New", monospace' },
  { label: "Lucida Console", value: '"Lucida Console", monospace' },
  { label: "Monospace", value: "monospace" },
];

function MonthYearFields({
  name,
  label,
  value = "",
  allowFuture = false,
}: {
  name: string;
  label: string;
  value?: string;
  allowFuture?: boolean;
}) {
  const [month, setMonth] = useState(value.split("-")[1] || "");
  const currentDate = new Date();
  const currentYear = new Date().getFullYear();
  const maxYear = allowFuture ? currentYear + 5 : currentYear;
  const initialYear = Number(value.split("-")[0]);
  const [year, setYear] = useState(
    initialYear && (allowFuture || initialYear <= currentYear)
      ? String(initialYear)
      : "",
  );
  const years = Array.from({ length: maxYear - (currentYear - 80) + 1 }, (_, index) => maxYear - index);
  const monthOptions = [
    "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
    "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro",
  ];
  const allowedMonthCount = !allowFuture && Number(year) === currentYear
    ? currentDate.getMonth() + 1
    : 12;

  return (
    <label className="field month-year-field">
      <span>{label}</span>
      <div className="month-year-controls">
        <select
          aria-label={`${label}: mês`}
          value={month}
          onChange={(event) => setMonth(event.target.value)}
        >
          <option value="">Mês</option>
          {monthOptions.slice(0, allowedMonthCount).map((month, index) => (
            <option key={month} value={String(index + 1).padStart(2, "0")}>
              {month}
            </option>
          ))}
        </select>
        <select
          id={`${name}-year`}
          aria-label={`${label}: ano`}
          value={year}
          onChange={(event) => {
            const nextYear = event.target.value;
            setYear(nextYear);
            if (!allowFuture && Number(nextYear) === currentYear && Number(month) > currentDate.getMonth() + 1) {
              setMonth("");
            }
          }}
        >
          <option value="">Ano</option>
          {years.map((year) => (
            <option key={year} value={year}>{year}</option>
          ))}
        </select>
        <input
          type="hidden"
          name={name}
          value={month && year ? `${year}-${month}` : ""}
        />
      </div>
    </label>
  );
}

function isFutureMonth(value: string): boolean {
  const match = value.match(/^(\d{4})-(\d{2})$/);
  if (!match) return false;
  const year = Number(match[1]);
  const month = Number(match[2]);
  const now = new Date();
  return year > now.getFullYear() || (year === now.getFullYear() && month > now.getMonth() + 1);
}

export function ProfilePage() {
  const { user, updateUser } = useStore();
  const location = useLocation();
  const navigate = useNavigate();
  const onboarding = Boolean(
    (location.state as { onboarding?: boolean } | null)?.onboarding,
  );
  const [editing, setEditing] = useState(onboarding);
  const [skill, setSkill] = useState("");
  const [error, setError] = useState("");
  const [resumeBusy, setResumeBusy] = useState(false);
  const [companyLogoPreview, setCompanyLogoPreview] = useState(user?.companyLogoUrl ?? "");
  const [profilePhotoPreview, setProfilePhotoPreview] = useState(user?.profilePhotoUrl ?? "");
  const [companyBannerColor, setCompanyBannerColor] = useState(user?.companyBannerColor ?? "#4f46e5");
  const [companyFontFamily, setCompanyFontFamily] = useState(user?.companyFontFamily ?? "Arial, sans-serif");
  const companyLogoInput = useRef<HTMLInputElement>(null);
  const profilePhotoInput = useRef<HTMLInputElement>(null);
  const [experienceEditor, setExperienceEditor] = useState<
    string | "new" | null
  >(null);
  const [educationEditor, setEducationEditor] = useState<string | "new" | null>(
    null,
  );
  const [projectEditor, setProjectEditor] = useState<string | "new" | null>(null);
  const [certificationEditor, setCertificationEditor] = useState<number | "new" | null>(null);
  if (!user) return null;
  const currentUser = user;
  const candidate = currentUser.role === "candidate";
  const skills = currentUser.skills ?? [];
  const profileCompletion = candidate
    ? calculateProfileCompletion(currentUser)
    : calculateCompanyProfileCompletion(currentUser);
  const missingCompanyFields = candidate ? [] : getMissingCompanyProfileFields(currentUser);
  const legacySalary = parseLegacySalaryRange(currentUser.salary);
  async function save(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const next = {
      ...currentUser,
      name: String(f.get("name")),
      location: String(f.get("location")),
      phone: String(f.get("phone")),
      bio: String(f.get("bio")),
      profilePhotoUrl: candidate ? profilePhotoPreview : currentUser.profilePhotoUrl,
    };
    if (candidate) {
      const salaryMin = parseBRLInput(f.get("salaryMin"));
      const salaryMax = parseBRLInput(f.get("salaryMax"));
      if ((salaryMin === null) !== (salaryMax === null)) {
        setError("Informe o mínimo e o máximo da sua pretensão salarial.");
        return;
      }
      if (salaryMin !== null && salaryMax !== null && salaryMin > salaryMax) {
        setError("O salário mínimo não pode ser maior que o máximo.");
        return;
      }
      next.title = String(f.get("title"));
      next.salaryMin = salaryMin;
      next.salaryMax = salaryMax;
      next.salary = salaryMin === null || salaryMax === null
        ? ""
        : `R$ ${salaryMin} - R$ ${salaryMax}`;
      next.workMode = String(f.get("workMode"));
      next.experience = String(f.get("experience"));
      next.education = String(f.get("education"));
      next.preferredAreas = String(f.get("preferredAreas"))
        .split(",")
        .map((area) => area.trim())
        .filter(Boolean);
      next.skills = String(f.get("skills"))
        .split(",")
        .map((s) => s.trim())
        .filter(Boolean);
    } else {
      next.companyName = String(f.get("companyName"));
      next.website = String(f.get("website"));
      next.industry = String(f.get("industry"));
      next.size = String(f.get("size"));
      next.companyLogoUrl = companyLogoPreview;
      next.companyBannerColor = companyBannerColor;
      next.companyFontFamily = companyFontFamily;
    }
    try {
      await updateUser(next);
      setEditing(false);
      setError("");
      if (onboarding) navigate("/profile", { replace: true, state: null });
    } catch (error) {
      setError(
        error instanceof Error ? error.message : "Falha ao salvar perfil.",
      );
    }
  }
  async function addSkill() {
    const value = skill.trim();
    if (!value) return;
    if (skills.some((x) => x.toLowerCase() === value.toLowerCase())) {
      setError("Essa habilidade já está no seu perfil.");
      return;
    }
    try {
      await updateUser({ ...currentUser, skills: [...skills, value] });
      setSkill("");
      setError("");
    } catch (error) {
      setError(
        error instanceof Error ? error.message : "Falha ao salvar habilidade.",
      );
    }
  }
  function removeSkill(name: string) {
    void updateUser({
      ...currentUser,
      skills: skills.filter((x) => x !== name),
    }).catch((error: unknown) =>
      setError(
        error instanceof Error ? error.message : "Falha ao remover habilidade.",
      ),
    );
  }
  async function saveExperience(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const fields = new FormData(event.currentTarget);
    if (isFutureMonth(String(fields.get("startDate") || ""))) {
      setError("A data de início não pode estar no futuro.");
      return;
    }
    const item: Experience = {
      id: experienceEditor === "new" ? crypto.randomUUID() : experienceEditor!,
      role: String(fields.get("role")),
      company: String(fields.get("company")),
      location: String(fields.get("location") || ""),
      startDate: String(fields.get("startDate")),
      endDate: String(fields.get("endDate") || ""),
      description: String(fields.get("description") || ""),
    };
    const current = currentUser.experiences ?? [];
    const experiences =
      experienceEditor === "new"
        ? [...current, item]
        : current.map((entry) => (entry.id === item.id ? item : entry));
    try {
      await updateUser({ ...currentUser, experiences });
      setExperienceEditor(null);
      setError("");
    } catch (saveError) {
      setError(
        saveError instanceof Error
          ? saveError.message
          : "Não foi possível salvar a experiência.",
      );
    }
  }
  async function saveEducation(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const fields = new FormData(event.currentTarget);
    if (isFutureMonth(String(fields.get("startDate") || ""))) {
      setError("A data de início não pode estar no futuro.");
      return;
    }
    const item: Education = {
      id: educationEditor === "new" ? crypto.randomUUID() : educationEditor!,
      course: String(fields.get("course")),
      institution: String(fields.get("institution")),
      level: String(fields.get("level")),
      startDate: String(fields.get("startDate") || ""),
      endDate: String(fields.get("endDate") || ""),
    };
    const current = currentUser.educationItems ?? [];
    const educationItems =
      educationEditor === "new"
        ? [...current, item]
        : current.map((entry) => (entry.id === item.id ? item : entry));
    try {
      await updateUser({ ...currentUser, educationItems });
      setEducationEditor(null);
      setError("");
    } catch (saveError) {
      setError(
        saveError instanceof Error
          ? saveError.message
          : "Não foi possível salvar a formação.",
      );
    }
  }
  async function saveProject(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const project = { id: projectEditor === "new" ? crypto.randomUUID() : projectEditor!, title: String(form.get("title")).trim(), description: String(form.get("description")).trim(), technologies: String(form.get("technologies")).split(",").map((item) => item.trim()).filter(Boolean), url: String(form.get("url")).trim() };
    const projects = [...(currentUser.projects ?? [])];
    const index = projects.findIndex((item) => item.id === project.id);
    if (index < 0) projects.push(project); else projects[index] = project;
    try { await updateUser({ ...currentUser, projects }); setProjectEditor(null); setError(""); }
    catch (cause) { setError(cause instanceof Error ? cause.message : "Não foi possível salvar o projeto."); }
  }
  async function saveCertification(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const value = String(form.get("certification")).trim();
    const certifications = [...(currentUser.certifications ?? [])];
    if (certificationEditor === "new") certifications.push(value); else certifications[certificationEditor!] = value;
    try { await updateUser({ ...currentUser, certifications: [...new Set(certifications.filter(Boolean))] }); setCertificationEditor(null); setError(""); }
    catch (cause) { setError(cause instanceof Error ? cause.message : "Não foi possível salvar a certificação."); }
  }
  async function uploadResume(file?: File) {
    if (!file) return;
    if (file.type !== "application/pdf" || file.size > 1_500_000) {
      setError("Envie um currículo PDF de até 1,5 MB.");
      return;
    }
    setResumeBusy(true);
    setError("");
    try {
      const dataUrl = await new Promise<string>((resolve, reject) => {
        const reader = new FileReader();
        reader.onload = () => resolve(String(reader.result));
        reader.onerror = () => reject(new Error("Não foi possível ler o PDF."));
        reader.readAsDataURL(file);
      });
      const draft = await apiRequest<ResumeImportDraft>("/me/resume/analyze", {
        method: "POST", body: JSON.stringify({ filename: file.name, dataUrl }),
      });
      const replacingResume = Boolean(currentUser.resume);
      const hasExtractedData = Boolean(
        draft.title || draft.location || draft.bio || draft.skills.length ||
        draft.experiences.length || draft.educationItems.length ||
        draft.projects.length || draft.certifications.length,
      );
      if (!hasExtractedData) {
        throw new Error("Não encontrei informações no currículo. O currículo e os dados atuais foram mantidos.");
      }
      await updateUser({
        ...currentUser,
        title: replacingResume ? draft.title : (draft.title || currentUser.title || ""),
        location: replacingResume ? draft.location : (draft.location || currentUser.location || ""),
        bio: replacingResume ? draft.bio : (draft.bio || currentUser.bio || ""),
        skills: replacingResume ? draft.skills : [...new Set([...(currentUser.skills ?? []), ...draft.skills])],
        experiences: replacingResume ? draft.experiences : [...(currentUser.experiences ?? []), ...draft.experiences].filter((item, index, all) => all.findIndex((other) => other.role.toLowerCase() === item.role.toLowerCase() && other.company.toLowerCase() === item.company.toLowerCase() && other.startDate === item.startDate) === index),
        educationItems: replacingResume ? draft.educationItems : [...(currentUser.educationItems ?? []), ...draft.educationItems].filter((item, index, all) => all.findIndex((other) => other.course.toLowerCase() === item.course.toLowerCase() && other.institution.toLowerCase() === item.institution.toLowerCase()) === index),
        projects: replacingResume ? draft.projects : [...(currentUser.projects ?? []), ...draft.projects].filter((item, index, all) => all.findIndex((other) => other.title.toLowerCase() === item.title.toLowerCase()) === index),
        certifications: replacingResume ? draft.certifications : [...new Set([...(currentUser.certifications ?? []), ...draft.certifications])],
        ...(replacingResume ? { experience: "", education: "" } : {}),
        resume: { name: file.name, mimeType: file.type, size: file.size, dataUrl },
      });
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível analisar o currículo.");
    } finally {
      setResumeBusy(false);
    }
  }
  async function removeResume() {
    try {
      await updateUser({ ...currentUser, resume: null });
      setError("");
    } catch (removeError) {
      setError(
        removeError instanceof Error
          ? removeError.message
          : "Não foi possível remover o currículo.",
      );
    }
  }
  async function clearSection(field: "skills" | "experiences" | "educationItems" | "projects" | "certifications", label: string) {
    const confirmed = window.confirm(`Excluir todos os itens de ${label}? Essa ação não pode ser desfeita.`);
    if (!confirmed) return;
    setError("");
    try {
      await updateUser({
        ...currentUser,
        [field]: [],
        ...(field === "experiences" ? { experience: "" } : {}),
        ...(field === "educationItems" ? { education: "" } : {}),
      });
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível excluir os dados do perfil.");
    }
  }
  const experienceToEdit = currentUser.experiences?.find(
    (item) => item.id === experienceEditor,
  );
  const educationToEdit = currentUser.educationItems?.find(
    (item) => item.id === educationEditor,
  );
  const projectToEdit = currentUser.projects?.find((item) => item.id === projectEditor);
  return (
    <>
      <PageHeading
        eyebrow={candidate ? "PERFIL PROFISSIONAL" : "PRESENÇA DA EMPRESA"}
        title={candidate ? "Meu perfil" : "Perfil da empresa"}
        description={
          candidate
            ? "Conte sua história e mostre o que você faz de melhor."
            : "Apresente sua empresa às pessoas que podem fazer parte dela."
        }
        action={
          <Button
            variant={editing ? "secondary" : "primary"}
            onClick={() => {
              setEditing(!editing);
              setError("");
            }}
          >
            {editing ? (
              <>
                <X size={16} /> Cancelar
              </>
            ) : (
              <>
                <Pencil size={16} /> Editar perfil
              </>
            )}
          </Button>
        }
      />
      {onboarding && (
        <section className="onboarding-banner" role="status">
          <span className="onboarding-icon">
            <Check size={19} />
          </span>
          <div>
            <h2>{candidate ? "Conta criada! Vamos completar seu perfil profissional." : "Conta criada! Vamos apresentar sua empresa."}</h2>
            <p>{candidate ? "Adicione suas habilidades, experiências e preferências para receber recomendações de vagas mais alinhadas com você." : "Adicione a identidade e as informações da empresa para atrair talentos e personalizar suas vagas."}</p>
          </div>
          <span className="onboarding-step">1 de 1 · Seu perfil</span>
        </section>
      )}
      {error && !editing && (
        <div className="form-error page-error">{error}</div>
      )}
      <div className="profile-layout">
        <aside className="profile-summary card">
          <div
            className={`profile-avatar-large ${candidate ? "avatar-candidate" : "avatar-company"}`}
          >
            {candidate ? profilePhotoPreview ? <img src={profilePhotoPreview} alt={`Foto de ${user.name}`} /> : <UserRound size={32} /> : user.companyLogoUrl ? <img src={user.companyLogoUrl} alt="Logo da empresa" /> : <Building2 size={32} />}
          </div>
          <h2>{candidate ? user.name : user.companyName || user.name}</h2>
          <p className="profile-title">
            {candidate
              ? user.title || "Adicione seu cargo"
              : user.industry || "Empresa no JobKeep"}
          </p>
          {user.location && (
            <span className="profile-location">
              <MapPin size={15} />
              {user.location}
            </span>
          )}
          <span className="profile-email">{user.email}</span>
          <div className="profile-summary-rule" />
          <div className="profile-completeness">
            <div>
              <span>Perfil {candidate ? "profissional" : "empresarial"}</span>
              <b>
                {profileCompletion}
                %
              </b>
            </div>
            <div className="completion-track">
              <span
                style={{
                  width: `${profileCompletion}%`,
                }}
              />
            </div>
            {candidate ? (
              <small>Um perfil completo chama mais atenção.</small>
            ) : missingCompanyFields.length ? (
              <small>Falta preencher: {missingCompanyFields.join(", ")}.</small>
            ) : (
              <small>Perfil completo! Todos os dados principais da empresa estão preenchidos.</small>
            )}
          </div>
        </aside>
        <div className="profile-details">
          {editing ? (
            <section className="card profile-edit-card">
              <header className="card-title">
                <div>
                  <span className="eyebrow">SUAS INFORMAÇÕES</span>
                  <h2>Editar perfil</h2>
                </div>
              </header>
              {error && <div className="form-error">{error}</div>}
              <form
                key={JSON.stringify({
                  id: user.id,
                  name: user.name,
                  title: user.title,
                  location: user.location,
                  phone: user.phone,
                  salaryMin: user.salaryMin,
                  salaryMax: user.salaryMax,
                  workMode: user.workMode,
                  preferredAreas: user.preferredAreas,
                  skills: user.skills,
                  bio: user.bio,
                  experience: user.experience,
                  education: user.education,
                  companyName: user.companyName,
                  website: user.website,
                  industry: user.industry,
                  size: user.size,
                  experiences: user.experiences,
                  educationItems: user.educationItems,
                })}
                onSubmit={save}
                className="profile-form"
              >
                {candidate && (
                  <section className={`profile-resume-prompt ${onboarding ? "profile-resume-prompt-onboarding" : ""}`}>
                    <div className="profile-resume-icon"><FileText size={21} /></div>
                    <div className="profile-resume-copy">
                      <span className="profile-resume-kicker">{onboarding ? "PRIMEIRO PASSO · OPCIONAL" : "PREENCHA MAIS RÁPIDO"}</span>
                      <h3>Comece pelo seu currículo</h3>
                      <p>Envie um PDF para preencher seu perfil com as informações do currículo. Depois, revise e ajuste os campos se precisar.</p>
                      <small>PDF de até 1,5 MB · Os campos continuam editáveis</small>
                    </div>
                    <label className={`profile-resume-action ${resumeBusy ? "disabled" : ""}`}>
                      <FileText size={16} />
                      <span>{resumeBusy ? "Analisando currículo…" : "Importar currículo PDF"}</span>
                      <input type="file" accept="application/pdf,.pdf" disabled={resumeBusy} onChange={(event) => { void uploadResume(event.target.files?.[0]); event.currentTarget.value = ""; }} />
                    </label>
                  </section>
                )}
                {candidate && (
                  <div className="profile-photo-editor">
                    <div className="profile-photo-preview">{profilePhotoPreview ? <img src={profilePhotoPreview} alt="Prévia da foto de perfil" /> : <UserRound size={25} />}</div>
                    <div><b>Foto de perfil</b><small>PNG, JPG ou WebP · até 1 MB</small></div>
                    <Button type="button" variant="secondary" onClick={() => profilePhotoInput.current?.click()}>{profilePhotoPreview ? "Trocar foto" : "Adicionar foto"}</Button>
                    {profilePhotoPreview && <Button type="button" variant="ghost" onClick={() => setProfilePhotoPreview("")}>Remover</Button>}
                    <input ref={profilePhotoInput} type="file" accept="image/png,image/jpeg,image/webp" hidden onChange={(event) => {
                      const file = event.target.files?.[0];
                      if (!file) return;
                      if (!/^image\/(png|jpeg|webp)$/.test(file.type) || file.size > 1024 * 1024) {
                        setError("Escolha uma foto PNG, JPG ou WebP de até 1 MB.");
                        event.target.value = "";
                        return;
                      }
                      const reader = new FileReader();
                      reader.onload = () => { setProfilePhotoPreview(String(reader.result ?? "")); setError(""); };
                      reader.onerror = () => setError("Não foi possível ler a foto de perfil.");
                      reader.readAsDataURL(file);
                      event.target.value = "";
                    }} />
                  </div>
                )}
                <label className="field">
                  <span>{candidate ? "Nome completo" : "Seu nome"}</span>
                  <input name="name" defaultValue={user.name} required />
                </label>
                {candidate ? (
                  <>
                    <label className="field">
                      <span>Cargo ou área profissional</span>
                      <input
                        name="title"
                        defaultValue={user.title}
                        placeholder="Ex.: Product Designer"
                      />
                    </label>
                    <div className="form-row">
                      <label className="field">
                        <span>Localização</span>
                        <input
                          name="location"
                          defaultValue={user.location}
                          placeholder="Cidade, estado"
                        />
                      </label>
                      <label className="field">
                        <span>Telefone</span>
                        <input
                          name="phone"
                          defaultValue={user.phone}
                          placeholder="(11) 99999-0000"
                        />
                      </label>
                    </div>
                    <div className="form-row">
                      <label className="field">
                        <span>Pretensão salarial mínima (R$)</span>
                        <input
                          name="salaryMin"
                          type="text"
                          inputMode="numeric"
                          defaultValue={formatBRLInput(user.salaryMin ?? legacySalary.min)}
                          onChange={(event) => {
                            const digits = event.target.value.replace(/\D/g, "");
                            event.target.value = digits
                              ? formatBRLInput(Number(digits))
                              : "";
                          }}
                          placeholder="5.000"
                        />
                      </label>
                      <label className="field">
                        <span>Pretensão salarial máxima (R$)</span>
                        <input
                          name="salaryMax"
                          type="text"
                          inputMode="numeric"
                          defaultValue={formatBRLInput(user.salaryMax ?? legacySalary.max)}
                          onChange={(event) => {
                            const digits = event.target.value.replace(/\D/g, "");
                            event.target.value = digits
                              ? formatBRLInput(Number(digits))
                              : "";
                          }}
                          placeholder="10.000"
                        />
                      </label>
                    </div>
                    <div className="form-row">
                      <label className="field">
                        <span>Modalidade preferida</span>
                        <select
                          name="workMode"
                          defaultValue={user.workMode || "Remoto"}
                        >
                          <option>Remoto</option>
                          <option>Híbrido</option>
                          <option>Presencial</option>
                          <option>Indiferente</option>
                        </select>
                      </label>
                    </div>
                    <label className="field">
                      <span>Habilidades</span>
                      <input
                        name="skills"
                        defaultValue={skills.join(", ")}
                        placeholder="Figma, Pesquisa UX, Design System"
                      />
                      <small>Separe as habilidades com vírgulas.</small>
                    </label>
                    <label className="field">
                      <span>Áreas de interesse</span>
                      <input
                        name="preferredAreas"
                        defaultValue={(user.preferredAreas ?? []).join(", ")}
                        placeholder="Ex.: Produto, Design, Tecnologia"
                      />
                      <small>Separe as áreas com vírgulas.</small>
                    </label>
                    <label className="field">
                      <span>Sobre você</span>
                      <textarea
                        name="bio"
                        rows={4}
                        defaultValue={user.bio}
                        placeholder="Conte um pouco sobre sua trajetória..."
                      />
                    </label>
                    <label className="field">
                      <span>Experiência profissional</span>
                      <textarea
                        name="experience"
                        rows={3}
                        defaultValue={user.experience}
                        placeholder="Cargo, empresa e período"
                      />
                    </label>
                    <label className="field">
                      <span>Formação acadêmica</span>
                      <textarea
                        name="education"
                        rows={2}
                        defaultValue={user.education}
                        placeholder="Curso, instituição e período"
                      />
                    </label>
                  </>
                ) : (
                  <>
                    <label className="field">
                      <span>Nome da empresa</span>
                      <input
                        name="companyName"
                        defaultValue={user.companyName}
                        required
                      />
                    </label>
                    <div className="form-row">
                      <label className="field">
                        <span>Setor de atuação</span>
                        <input
                          name="industry"
                          defaultValue={user.industry}
                          placeholder="Ex.: Tecnologia"
                        />
                      </label>
                      <label className="field">
                        <span>Tamanho da equipe</span>
                        <select
                          name="size"
                          defaultValue={user.size || "1–10 colaboradores"}
                        >
                          <option>1–10 colaboradores</option>
                          <option>11–50 colaboradores</option>
                          <option>51–200 colaboradores</option>
                          <option>201–1.000 colaboradores</option>
                          <option>1.000+ colaboradores</option>
                        </select>
                      </label>
                    </div>
                    <div className="form-row">
                      <label className="field">
                        <span>Localização</span>
                        <input
                          name="location"
                          defaultValue={user.location}
                          placeholder="Cidade, estado"
                        />
                      </label>
                      <label className="field">
                        <span>Site da empresa</span>
                        <input
                          name="website"
                          defaultValue={user.website}
                          placeholder="empresa.com.br"
                        />
                      </label>
                    </div>
                    <label className="field">
                      <span>Sobre a empresa</span>
                      <textarea
                        name="bio"
                        rows={5}
                        defaultValue={user.bio}
                        placeholder="Conte o que torna sua empresa especial..."
                      />
                    </label>
                    <label className="field">
                      <span>Telefone de contato</span>
                      <input
                        name="phone"
                        defaultValue={user.phone}
                        placeholder="(11) 99999-0000"
                      />
                    </label>
                    <div className="job-branding-fields">
                      <div className="field">
                        <span>Logo da empresa</span>
                        <div className="job-logo-picker">
                          {companyLogoPreview ? <img src={companyLogoPreview} alt="Prévia da logo da empresa" /> : <span>{user.companyName?.slice(0, 1) || user.name.slice(0, 1)}</span>}
                          <div>
                            <Button type="button" variant="secondary" onClick={() => companyLogoInput.current?.click()}>{companyLogoPreview ? "Trocar logo" : "Enviar logo"}</Button>
                            {companyLogoPreview && <Button type="button" variant="secondary" onClick={() => { setCompanyLogoPreview(""); if (companyLogoInput.current) companyLogoInput.current.value = ""; }}>Remover</Button>}
                            <small>PNG, JPG ou WebP. Até 1 MB.</small>
                          </div>
                          <input ref={companyLogoInput} type="file" accept="image/png,image/jpeg,image/webp" hidden onChange={(event) => {
                            const file = event.target.files?.[0];
                            if (!file) return;
                            if (!/^image\/(png|jpeg|webp)$/.test(file.type) || file.size > 1024 * 1024) {
                              setError("Escolha uma imagem PNG, JPG ou WebP de até 1 MB.");
                              event.target.value = "";
                              return;
                            }
                            const reader = new FileReader();
                            reader.onload = () => { setCompanyLogoPreview(String(reader.result ?? "")); setError(""); };
                            reader.onerror = () => setError("Não foi possível ler o arquivo da logo.");
                            reader.readAsDataURL(file);
                          }} />
                        </div>
                      </div>
                      <label className="field">
                        <span>Cor padrão dos banners das vagas</span>
                        <div className="job-banner-color-picker">
                          <input type="color" value={companyBannerColor} onChange={(event) => setCompanyBannerColor(event.target.value)} aria-label="Escolher cor padrão dos banners" />
                          <input value={companyBannerColor} onChange={(event) => /^#[0-9a-fA-F]{6}$/.test(event.target.value) && setCompanyBannerColor(event.target.value)} aria-label="Código hexadecimal da cor padrão" />
                          <span className="job-banner-preview" style={{ background: companyBannerColor }} />
                        </div>
                      </label>
                      <label className="field">
                        <span>Fonte usada nas vagas</span>
                        <select value={companyFontFamily} onChange={(event) => setCompanyFontFamily(event.target.value)}>
                          {companyFonts.map((font) => <option key={font.value} value={font.value} style={{ fontFamily: font.value }}>{font.label}</option>)}
                        </select>
                        <small style={{ fontFamily: companyFontFamily }}>Prévia: JobKeep — Oportunidades para crescer</small>
                      </label>
                    </div>
                  </>
                )}
                {error && <div className="form-error">{error}</div>}
                <div className="profile-save">
                  <Button type="submit">
                    <Check size={16} /> Salvar alterações
                  </Button>
                </div>
              </form>
            </section>
          ) : candidate ? (
            <>
              <section className="card detail-card resume-import-card">
                <div className="resume-import-copy">
                  <span className="resume-import-icon"><FileText size={22} /></span>
                  <div>
                    <span className="eyebrow">COMECE POR AQUI</span>
                    <h2>Complete seu perfil com seu currículo</h2>
                    <p>Envie seu PDF e a IA do JobKeep identifica suas informações e preenche as seções do perfil para você.</p>
                  </div>
                </div>
                {user.resume?.dataUrl && <div className="resume-row resume-import-current"><FileText size={18} /><div><b>{user.resume.name}</b><small>{(user.resume.size / 1024).toFixed(0)} KB · PDF</small></div><a className="text-link" href={user.resume.dataUrl} download={user.resume.name}>Baixar</a><button className="mini-edit" onClick={() => void removeResume()} aria-label="Remover currículo"><Trash2 size={15} /></button></div>}
                <label className={`resume-upload resume-import-button ${resumeBusy ? "disabled" : ""}`}><FileText size={16} /><span>{resumeBusy ? "Lendo e analisando…" : user.resume ? "Enviar outro currículo PDF" : "Enviar currículo PDF"}</span><input type="file" accept="application/pdf,.pdf" disabled={resumeBusy} onChange={(event) => { void uploadResume(event.target.files?.[0]); event.currentTarget.value = ""; }} /></label>
                <p className="resume-import-note">PDF de até 1,5 MB. Após a análise, você poderá revisar e editar as informações preenchidas.</p>
              </section>
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">SOBRE MIM</span>
                    <h2>Um pouco da minha história</h2>
                  </div>
                  <button
                    className="mini-edit"
                    onClick={() => setEditing(true)}
                    title="Editar sobre você"
                  >
                    <Pencil size={15} />
                  </button>
                </header>
                <p className="bio-text">
                  {user.bio ||
                    "Adicione uma descrição para compartilhar um pouco sobre sua trajetória profissional."}
                </p>
                <div className="inline-facts">
                  <span>
                    <MapPin size={15} />
                    {user.location || "Adicione sua localização"}
                  </span>
                  <span>
                    Pretensão: {user.salaryMin != null && user.salaryMax != null
                      ? `${formatBRL(user.salaryMin)} – ${formatBRL(user.salaryMax)}`
                      : user.salary || "Não informada"}
                  </span>
                  <span className="mode-chip">
                    {user.workMode || "Modalidade não informada"}
                  </span>
                </div>
              </section>
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">O QUE EU SEI FAZER</span>
                    <h2>Habilidades</h2>
                  </div>
                  {skills.length > 0 && <Button variant="danger" onClick={() => void clearSection("skills", "habilidades")}><Trash2 size={15} /> Excluir tudo</Button>}
                  <button
                    className="mini-edit"
                    onClick={() =>
                      document.getElementById("skill-entry")?.focus()
                    }
                    title="Adicionar habilidade"
                  >
                    <Plus size={17} />
                  </button>
                </header>
                <div className="skill-list">
                  {skills.map((s) => (
                    <span className="skill-chip" key={s}>
                      {s}
                      <button
                        onClick={() => removeSkill(s)}
                        aria-label={`Remover ${s}`}
                      >
                        <X size={13} />
                      </button>
                    </span>
                  ))}
                  {!skills.length && (
                    <p className="muted-empty">
                      Adicione suas principais habilidades.
                    </p>
                  )}
                </div>
                <div className="skill-entry">
                  <input
                    id="skill-entry"
                    value={skill}
                    onChange={(e) => setSkill(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === "Enter") {
                        e.preventDefault();
                        addSkill();
                      }
                    }}
                    placeholder="Adicionar uma habilidade..."
                  />
                  <Button variant="secondary" onClick={addSkill}>
                    <Plus size={15} /> Adicionar
                  </Button>
                </div>
              </section>
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">TRAJETÓRIA</span>
                    <h2>Experiência profissional</h2>
                  </div>
                  <Button
                    variant="secondary"
                    onClick={() => setExperienceEditor("new")}
                  >
                    <Plus size={15} /> Adicionar
                  </Button>
                  {((user.experiences?.length ?? 0) > 0 || user.experience) && <Button variant="danger" onClick={() => void clearSection("experiences", "experiências")}><Trash2 size={15} /> Excluir tudo</Button>}
                </header>
                {(user.experiences ?? []).map((item) => (
                  <div
                    className="timeline-item editable-timeline"
                    key={item.id}
                  >
                    <span className="timeline-dot" />
                    <div>
                      <h3>
                        {item.role} · {item.company}
                      </h3>
                      <p>
                        {item.startDate} — {item.endDate || "Atual"}
                        {item.location ? ` · ${item.location}` : ""}
                      </p>
                      <p>{item.description}</p>
                    </div>
                    <div className="timeline-actions">
                      <button
                        className="mini-edit"
                        onClick={() => setExperienceEditor(item.id)}
                        aria-label="Editar experiência"
                      >
                        <Pencil size={14} />
                      </button>
                      <button
                        className="mini-edit"
                        onClick={() =>
                          void updateUser({
                            ...currentUser,
                            experiences: (currentUser.experiences ?? []).filter(
                              (entry) => entry.id !== item.id,
                            ),
                          }).catch((removeError: unknown) =>
                            setError(
                              removeError instanceof Error
                                ? removeError.message
                                : "Falha ao remover experiência.",
                            ),
                          )
                        }
                        aria-label="Remover experiência"
                      >
                        <Trash2 size={14} />
                      </button>
                    </div>
                  </div>
                ))}
                {!user.experiences?.length && user.experience && (
                  <p className="bio-text">{user.experience}</p>
                )}
                {!user.experiences?.length && !user.experience && (
                  <p className="muted-empty">
                    Adicione suas experiências profissionais.
                  </p>
                )}
              </section>
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">FORMAÇÃO</span>
                    <h2>Formação acadêmica</h2>
                  </div>
                  <Button
                    variant="secondary"
                    onClick={() => setEducationEditor("new")}
                  >
                    <Plus size={15} /> Adicionar
                  </Button>
                  {((user.educationItems?.length ?? 0) > 0 || user.education) && <Button variant="danger" onClick={() => void clearSection("educationItems", "formações")}><Trash2 size={15} /> Excluir tudo</Button>}
                </header>
                {(user.educationItems ?? []).map((item) => (
                  <div
                    className="timeline-item editable-timeline"
                    key={item.id}
                  >
                    <span className="timeline-dot timeline-dot-violet" />
                    <div>
                      <h3>{item.course}</h3>
                      <p>
                        {item.institution} · {item.level}
                      </p>
                      <p>
                        {item.startDate} — {item.endDate || "Em andamento"}
                      </p>
                    </div>
                    <div className="timeline-actions">
                      <button
                        className="mini-edit"
                        onClick={() => setEducationEditor(item.id)}
                        aria-label="Editar formação"
                      >
                        <Pencil size={14} />
                      </button>
                      <button
                        className="mini-edit"
                        onClick={() =>
                          void updateUser({
                            ...currentUser,
                            educationItems: (
                              currentUser.educationItems ?? []
                            ).filter((entry) => entry.id !== item.id),
                          }).catch((removeError: unknown) =>
                            setError(
                              removeError instanceof Error
                                ? removeError.message
                                : "Falha ao remover formação.",
                            ),
                          )
                        }
                        aria-label="Remover formação"
                      >
                        <Trash2 size={14} />
                      </button>
                    </div>
                  </div>
                ))}
                {!user.educationItems?.length && user.education && (
                  <p className="bio-text">{user.education}</p>
                )}
                {!user.educationItems?.length && !user.education && (
                  <p className="muted-empty">
                    Adicione sua formação acadêmica.
                  </p>
                )}
              </section>
              <section className="card detail-card"><header className="card-title"><div><span className="eyebrow">PORTFÓLIO</span><h2>Projetos</h2></div>{(user.projects?.length ?? 0) > 0 && <Button variant="danger" onClick={() => void clearSection("projects", "projetos")}><Trash2 size={15}/> Excluir tudo</Button>}<Button variant="secondary" onClick={() => setProjectEditor("new")}><Plus size={15}/> Adicionar</Button></header>{(user.projects ?? []).map((project) => <div className="timeline-item editable-timeline" key={project.id}><span className="timeline-dot"/><div><h3>{project.title}</h3>{project.technologies.length > 0 && <p>{project.technologies.join(" · ")}</p>}<p>{project.description}</p>{project.url && <a className="text-link" href={project.url} target="_blank" rel="noreferrer">Ver projeto</a>}</div><div className="timeline-actions"><button className="mini-edit" onClick={() => setProjectEditor(project.id)} aria-label="Editar projeto"><Pencil size={14}/></button><button className="mini-edit" onClick={() => void updateUser({ ...currentUser, projects: (currentUser.projects ?? []).filter((item) => item.id !== project.id) }).catch((cause: unknown) => setError(cause instanceof Error ? cause.message : "Falha ao remover projeto."))} aria-label="Remover projeto"><Trash2 size={14}/></button></div></div>)}{!user.projects?.length && <p className="muted-empty">Adicione projetos para apresentar seu portfólio.</p>}</section>
              <section className="card detail-card"><header className="card-title"><div><span className="eyebrow">CURSOS E CERTIFICAÇÕES</span><h2>Certificações</h2></div>{(user.certifications?.length ?? 0) > 0 && <Button variant="danger" onClick={() => void clearSection("certifications", "certificações")}><Trash2 size={15}/> Excluir tudo</Button>}<Button variant="secondary" onClick={() => setCertificationEditor("new")}><Plus size={15}/> Adicionar</Button></header>{(user.certifications ?? []).map((item, index) => <div className="certification-row" key={`${item}-${index}`}><p>{item}</p><div className="timeline-actions"><button className="mini-edit" onClick={() => setCertificationEditor(index)} aria-label="Editar certificação"><Pencil size={14}/></button><button className="mini-edit" onClick={() => void updateUser({ ...currentUser, certifications: (currentUser.certifications ?? []).filter((_, itemIndex) => itemIndex !== index) }).catch((cause: unknown) => setError(cause instanceof Error ? cause.message : "Falha ao remover certificação."))} aria-label="Remover certificação"><Trash2 size={14}/></button></div></div>)}{!user.certifications?.length && <p className="muted-empty">Adicione cursos e certificações.</p>}</section>

              </>
          ) : (
            <>
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">NOSSA HISTÓRIA</span>
                    <h2>Sobre a empresa</h2>
                  </div>
                </header>
                <p className="bio-text">
                  {user.bio ||
                    "Apresente sua empresa para atrair talentos que compartilham da sua visão."}
                </p>
                <div className="inline-facts">
                  <span>
                    <MapPin size={15} />
                    {user.location || "Localização não informada"}
                  </span>
                  <span>{user.industry || "Setor não informado"}</span>
                  <span>{user.size || "Tamanho não informado"}</span>
                </div>
              </section>
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">DADOS DA EMPRESA</span>
                    <h2>Informações de contato</h2>
                  </div>
                </header>
                <div className="company-info-grid">
                  <div>
                    <small>Site</small>
                    <b>{user.website || "Não informado"}</b>
                  </div>
                  <div>
                    <small>Responsável</small>
                    <b>{user.name}</b>
                  </div>
                  <div>
                    <small>E-mail de contato</small>
                    <b>{user.email}</b>
                  </div>
                  <div>
                    <small>Telefone</small>
                    <b>{user.phone || "Não informado"}</b>
                  </div>
                </div>
              </section>
            </>
          )}
        </div>
      </div>      {experienceEditor !== null && (
        <Modal
          title={
            experienceEditor === "new"
              ? "Adicionar experiência"
              : "Editar experiência"
          }
          onClose={() => setExperienceEditor(null)}
        >
          <form className="job-form" onSubmit={saveExperience}>
            <label className="field">
              <span>Cargo</span>
              <input
                name="role"
                defaultValue={experienceToEdit?.role}
                required
              />
            </label>
            <label className="field">
              <span>Empresa</span>
              <input
                name="company"
                defaultValue={experienceToEdit?.company}
                required
              />
            </label>
            <div className="form-row">
              <MonthYearFields name="startDate" label="Início" value={experienceToEdit?.startDate} />
              <MonthYearFields name="endDate" label="Fim" value={experienceToEdit?.endDate} allowFuture />
            </div>
            <label className="field">
              <span>Localização</span>
              <input
                name="location"
                defaultValue={experienceToEdit?.location}
              />
            </label>
            <label className="field">
              <span>Descrição</span>
              <textarea
                name="description"
                rows={3}
                defaultValue={experienceToEdit?.description}
              />
            </label>
            <div className="modal-actions">
              <Button
                type="button"
                variant="secondary"
                onClick={() => setExperienceEditor(null)}
              >
                Cancelar
              </Button>
              <Button type="submit">Salvar experiência</Button>
            </div>
          </form>
        </Modal>
      )}
      {projectEditor !== null && <Modal title={projectEditor === "new" ? "Adicionar projeto" : "Editar projeto"} onClose={() => setProjectEditor(null)}><form className="job-form" onSubmit={saveProject}><label className="field"><span>Nome do projeto</span><input name="title" defaultValue={projectToEdit?.title} required /></label><label className="field"><span>Descrição</span><textarea name="description" rows={4} defaultValue={projectToEdit?.description} /></label><label className="field"><span>Tecnologias, separadas por vírgula</span><input name="technologies" defaultValue={projectToEdit?.technologies.join(", ")} /></label><label className="field"><span>Link do projeto</span><input name="url" type="url" defaultValue={projectToEdit?.url} placeholder="https://github.com/..." /></label><div className="modal-actions"><Button type="button" variant="secondary" onClick={() => setProjectEditor(null)}>Cancelar</Button><Button type="submit">Salvar projeto</Button></div></form></Modal>}
      {certificationEditor !== null && <Modal title={certificationEditor === "new" ? "Adicionar certificação" : "Editar certificação"} onClose={() => setCertificationEditor(null)}><form className="job-form" onSubmit={saveCertification}><label className="field"><span>Curso ou certificação</span><input name="certification" defaultValue={certificationEditor === "new" ? "" : currentUser.certifications?.[certificationEditor]} required /></label><div className="modal-actions"><Button type="button" variant="secondary" onClick={() => setCertificationEditor(null)}>Cancelar</Button><Button type="submit">Salvar certificação</Button></div></form></Modal>}
      {educationEditor !== null && (
        <Modal
          title={
            educationEditor === "new" ? "Adicionar formação" : "Editar formação"
          }
          onClose={() => setEducationEditor(null)}
        >
          <form className="job-form" onSubmit={saveEducation}>
            <label className="field">
              <span>Curso</span>
              <input
                name="course"
                defaultValue={educationToEdit?.course}
                required
              />
            </label>
            <label className="field">
              <span>Instituição</span>
              <input
                name="institution"
                defaultValue={educationToEdit?.institution}
                required
              />
            </label>
            <label className="field">
              <span>Nível</span>
              <select
                name="level"
                defaultValue={educationToEdit?.level || "Graduação"}
              >
                <option>Ensino médio</option>
                <option>Técnico</option>
                <option>Graduação</option>
                <option>Pós-graduação</option>
                <option>Mestrado</option>
                <option>Doutorado</option>
              </select>
            </label>
            <div className="form-row">
              <MonthYearFields name="startDate" label="Início" value={educationToEdit?.startDate} />
              <MonthYearFields name="endDate" label="Conclusão" value={educationToEdit?.endDate} allowFuture />
            </div>
            <div className="modal-actions">
              <Button
                type="button"
                variant="secondary"
                onClick={() => setEducationEditor(null)}
              >
                Cancelar
              </Button>
              <Button type="submit">Salvar formação</Button>
            </div>
          </form>
        </Modal>
      )}
    </>
  );
}

