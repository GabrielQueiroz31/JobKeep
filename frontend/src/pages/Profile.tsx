import { useState, type FormEvent } from "react";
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
import type { Education, Experience } from "../types";
import { formatBRL, formatBRLInput, parseBRLInput, parseLegacySalaryRange } from "../services/compatibility";

function MonthYearFields({
  name,
  label,
  value = "",
}: {
  name: string;
  label: string;
  value?: string;
}) {
  const [month, setMonth] = useState(value.split("-")[1] || "");
  const [year, setYear] = useState(value.split("-")[0] || "");
  const currentYear = new Date().getFullYear();
  const years = Array.from({ length: 86 }, (_, index) => currentYear + 5 - index);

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
          {[
            "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
            "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro",
          ].map((month, index) => (
            <option key={month} value={String(index + 1).padStart(2, "0")}>
              {month}
            </option>
          ))}
        </select>
        <select
          id={`${name}-year`}
          aria-label={`${label}: ano`}
          value={year}
          onChange={(event) => setYear(event.target.value)}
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
  const [experienceEditor, setExperienceEditor] = useState<
    string | "new" | null
  >(null);
  const [educationEditor, setEducationEditor] = useState<string | "new" | null>(
    null,
  );
  if (!user) return null;
  const currentUser = user;
  const candidate = currentUser.role === "candidate";
  const skills = currentUser.skills ?? [];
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
  async function uploadResume(file?: File) {
    if (!file) return;
    if (file.type !== "application/pdf") {
      setError("Envie o currículo em formato PDF.");
      return;
    }
    if (file.size > 1_500_000) {
      setError("O arquivo deve ter no máximo 1,5 MB.");
      return;
    }
    const reader = new FileReader();
    reader.onload = async () => {
      try {
        await updateUser({
          ...currentUser,
          resume: {
            name: file.name,
            mimeType: file.type,
            size: file.size,
            dataUrl: String(reader.result),
          },
        });
        setError("");
      } catch (uploadError) {
        setError(
          uploadError instanceof Error
            ? uploadError.message
            : "Não foi possível salvar o currículo.",
        );
      }
    };
    reader.readAsDataURL(file);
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
  const experienceToEdit = currentUser.experiences?.find(
    (item) => item.id === experienceEditor,
  );
  const educationToEdit = currentUser.educationItems?.find(
    (item) => item.id === educationEditor,
  );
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
            <h2>Conta criada! Vamos completar seu perfil.</h2>
            <p>
              Adicione suas habilidades, experiências e preferências para
              receber recomendações de vagas mais alinhadas com você.
            </p>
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
            {candidate ? <UserRound size={32} /> : <Building2 size={32} />}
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
                {candidate
                  ? Math.min(
                      100,
                      Math.round(
                        35 +
                          skills.length * 9 +
                          (user.experience ? 12 : 0) +
                          (user.education ? 8 : 0) +
                          (user.bio ? 10 : 0),
                      ),
                    )
                  : Math.min(
                      100,
                      Math.round(
                        45 +
                          (user.bio ? 15 : 0) +
                          (user.website ? 10 : 0) +
                          (user.industry ? 15 : 0),
                      ),
                    )}
                %
              </b>
            </div>
            <div className="completion-track">
              <span
                style={{
                  width: `${candidate ? Math.min(100, 35 + skills.length * 9 + (user.experience ? 12 : 0) + (user.education ? 8 : 0) + (user.bio ? 10 : 0)) : Math.min(100, 45 + (user.bio ? 15 : 0) + (user.website ? 10 : 0) + (user.industry ? 15 : 0))}%`,
                }}
              />
            </div>
            <small>Um perfil completo chama mais atenção.</small>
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
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">DOCUMENTOS</span>
                    <h2>Currículo</h2>
                  </div>
                </header>
                {user.resume?.dataUrl ? (
                  <div className="resume-row">
                    <FileText size={19} />
                    <div>
                      <b>{user.resume.name}</b>
                      <small>
                        {(user.resume.size / 1024).toFixed(0)} KB · PDF
                      </small>
                    </div>
                    <a
                      className="text-link"
                      href={user.resume.dataUrl}
                      download={user.resume.name}
                    >
                      Baixar
                    </a>
                    <button
                      className="mini-edit"
                      onClick={() => void removeResume()}
                      aria-label="Remover currículo"
                    >
                      <Trash2 size={15} />
                    </button>
                  </div>
                ) : (
                  <p className="muted-empty">
                    Anexe um currículo em PDF de até 1,5 MB.
                  </p>
                )}
                <label className="resume-upload">
                  <FileText size={16} />
                  <span>
                    {user.resume
                      ? "Substituir currículo"
                      : "Selecionar currículo PDF"}
                  </span>
                  <input
                    type="file"
                    accept="application/pdf,.pdf"
                    onChange={(event) =>
                      void uploadResume(event.target.files?.[0])
                    }
                  />
                </label>
              </section>
            </>
          ) : (
            <>
              <section className="card detail-card">
                <header className="card-title">
                  <div>
                    <span className="eyebrow">NOSSA HISTÓRIA</span>
                    <h2>Sobre a empresa</h2>
                  </div>
                  <button
                    className="mini-edit"
                    onClick={() => setEditing(true)}
                    title="Editar descrição"
                  >
                    <Pencil size={15} />
                  </button>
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
                  <button
                    className="mini-edit"
                    onClick={() => setEditing(true)}
                    title="Editar dados"
                  >
                    <Pencil size={15} />
                  </button>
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
      </div>
      {experienceEditor !== null && (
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
              <MonthYearFields name="startDate" label="In?cio" value={experienceToEdit?.startDate} />
              <MonthYearFields name="endDate" label="Fim" value={experienceToEdit?.endDate} />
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
              <MonthYearFields name="startDate" label="In?cio" value={educationToEdit?.startDate} />
              <MonthYearFields name="endDate" label="Conclus?o" value={educationToEdit?.endDate} />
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
