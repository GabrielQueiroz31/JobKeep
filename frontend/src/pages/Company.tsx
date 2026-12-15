import { useMemo, useRef, useState } from "react";
import {
  ArrowRight,
  BriefcaseBusiness,
  Check,
  MapPin,
  Plus,
  Users,
} from "lucide-react";
import { Link } from "react-router-dom";
import { useNavigate } from "react-router-dom";
import { Button, PageHeading } from "../components/UI";
import { useStore } from "../store";
import type { Job } from "../types";
import { formatBRLInput, parseBRLInput, parseLegacySalaryRange } from "../services/compatibility";
function CompanyJob({
  job,
  onEdit,
  onDelete,
  interested,
  allowDelete = true,
}: {
  job: Job;
  onEdit: () => void;
  onDelete: () => void;
  interested: number;
  allowDelete?: boolean;
}) {
  return (
    <article className="company-job-card">
      <div className="company-job-main">
        <span className="job-icon-box">
          <BriefcaseBusiness size={19} />
        </span>
        <div>
          <h3>
            <Link to={`/job/${job.id}`}>{job.title}</Link>
          </h3>
          <div className="job-meta company-meta">
            <span>
              <MapPin size={14} />
              {job.location}
            </span>
            <span>{job.mode}</span>
            <span>{job.level}</span>
          </div>
        </div>
      </div>
      <div className="company-job-stats">
        <span className="job-status">
          <i /> Publicada
        </span>
        <span className="candidate-count">
          <Users size={15} />
          {interested} interessados
        </span>
      </div>
      <div className="company-card-actions">
        <button className="text-action" onClick={onEdit}>
          Editar
        </button>
        {allowDelete && (
          <button className="text-action danger-text" onClick={onDelete}>
            Excluir
          </button>
        )}
      </div>
    </article>
  );
}
export function CompanyHome() {
  const { user, data } = useStore();
  const navigate = useNavigate();
  const jobs = data.jobs.filter((x) => x.companyId === user?.id);
  const interested = data.interests.filter(
    (x) => x.action === "like" && jobs.some((j) => j.id === x.jobId),
  );
  const avg = jobs.length
    ? Math.round(
        jobs.reduce(
          (a, j) => a + data.interests.filter((x) => x.jobId === j.id).length,
          0,
        ) / jobs.length,
      )
    : 0;
  return (
    <>
      <div className="company-welcome">
        <div>
          <span className="welcome-kicker">
            <BriefcaseBusiness size={14} /> PAINEL DA EMPRESA
          </span>
          <h1>Olá, {user?.companyName || user?.name}.</h1>
          <p>Encontre pessoas que vão crescer junto com a sua equipe.</p>
          <Link className="welcome-link" to="/jobs">
            Gerenciar suas vagas <ArrowRight size={15} />
          </Link>
        </div>
        <div className="company-welcome-art">
          <span className="cw-orb cw-one" />
          <span className="cw-orb cw-two" />
          {user?.companyLogoUrl ? <img className="company-welcome-logo" src={user.companyLogoUrl} alt="Logo da empresa" /> : <Users size={55} />}
        </div>
      </div>
      <div className="stat-grid">
        <div className="stat-card">
          <span className="stat-icon stat-blue">
            <BriefcaseBusiness size={18} />
          </span>
          <div>
            <small>Vagas publicadas</small>
            <b>{jobs.length}</b>
          </div>
          <span className="stat-caption">oportunidades ativas</span>
        </div>
        <div className="stat-card">
          <span className="stat-icon stat-violet">
            <Users size={18} />
          </span>
          <div>
            <small>Talentos interessados</small>
            <b>{interested.length}</b>
          </div>
          <span className="stat-caption">demonstraram interesse</span>
        </div>
        <div className="stat-card">
          <span className="stat-icon stat-green">
            <Check size={18} />
          </span>
          <div>
            <small>Média por oportunidade</small>
            <b>{avg}</b>
          </div>
          <span className="stat-caption">interesses recebidos</span>
        </div>
      </div>
      <div className="section-heading">
        <div>
          <span className="eyebrow">VISÃO GERAL</span>
          <h2>Suas vagas recentes</h2>
          <p>Acompanhe as oportunidades que você está divulgando.</p>
        </div>
        <Link to="/jobs" className="text-link">
          Ver todas <ArrowRight size={15} />
        </Link>
      </div>
      <div className="company-job-list">
        {jobs.slice(0, 3).map((job) => (
          <CompanyJob
            key={job.id}
            job={job}
            interested={
              data.interests.filter(
                (x) => x.jobId === job.id && x.action === "like",
              ).length
            }
            onEdit={() => navigate("/jobs")}
            onDelete={() => {}}
            allowDelete={false}
          />
        ))}
      </div>
      <div className="profile-tip">
        <span className="tip-icon">
          <Users size={18} />
        </span>
        <div>
          <b>Uma boa descrição atrai as pessoas certas.</b>
          <p>
            Conte sobre a cultura, os desafios e o que torna sua empresa
            especial.
          </p>
        </div>
        <Link to="/profile">
          Editar perfil <ArrowRight size={15} />
        </Link>
      </div>
    </>
  );
}
export function CompanyJobsPage() {
  const { user, data, saveJob, deleteJob } = useStore();
  const [query, setQuery] = useState("");
  const jobs = useMemo(
    () =>
      data.jobs.filter(
        (j) =>
          j.companyId === user?.id &&
          `${j.title} ${j.area}`.toLowerCase().includes(query.toLowerCase()),
      ),
    [data.jobs, user, query],
  );
  const [editing, setEditing] = useState<Job | null | false>(false);
  const [error, setError] = useState("");
  const [savingJob, setSavingJob] = useState(false);
  const [logoPreview, setLogoPreview] = useState(user?.companyLogoUrl ?? "");
  const [bannerColor, setBannerColor] = useState(user?.companyBannerColor ?? "#4f46e5");
  const logoInput = useRef<HTMLInputElement>(null);
  function openJobForm(job: Job | null) {
    setEditing(job);
    setLogoPreview(job?.logoUrl ?? user?.companyLogoUrl ?? "");
    setBannerColor(job?.bannerColor ?? user?.companyBannerColor ?? "#4f46e5");
    if (logoInput.current) logoInput.current.value = "";
    setError("");
  }
  function readLogo(file?: File) {
    if (!file) return;
    if (!/^image\/(png|jpeg|webp)$/.test(file.type)) {
      setError("Escolha uma imagem PNG, JPG ou WebP.");
      if (logoInput.current) logoInput.current.value = "";
      return;
    }
    if (file.size > 1024 * 1024) {
      setError("A logo deve ter no máximo 1 MB.");
      if (logoInput.current) logoInput.current.value = "";
      return;
    }
    const reader = new FileReader();
    reader.onload = () => { setLogoPreview(String(reader.result ?? "")); setError(""); };
    reader.onerror = () => setError("Não foi possível ler o arquivo da logo.");
    reader.readAsDataURL(file);
  }
  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (savingJob) return;
    const f = new FormData(e.currentTarget);
    const title = String(f.get("title")).trim();
    if (!title) {
      setError("Informe o título da vaga.");
      return;
    }
    const salaryMin = parseBRLInput(f.get("salaryMin"));
    const salaryMax = parseBRLInput(f.get("salaryMax"));
    if ((salaryMin === null) !== (salaryMax === null)) {
      setError("Informe o mínimo e o máximo da faixa salarial.");
      return;
    }
    if (
      (salaryMin !== null && salaryMin < 0) ||
      (salaryMax !== null && salaryMax < 0) ||
      (salaryMin !== null && salaryMax !== null && salaryMin > salaryMax)
    ) {
      setError("Informe uma faixa salarial válida, sem valores negativos.");
      return;
    }
    setSavingJob(true);
    try {
      await saveJob({
        id: editing ? editing.id : crypto.randomUUID(),
        companyId: user!.id,
        company: user!.companyName || user!.name,
        title,
        area: String(f.get("area")),
        location: String(f.get("location")),
        mode: String(f.get("mode")),
        level: String(f.get("level")),
        salary: salaryMin === null || salaryMax === null
          ? ""
          : `R$ ${salaryMin} - R$ ${salaryMax}`,
        salaryMin: salaryMin ?? undefined,
        salaryMax: salaryMax ?? undefined,
        salaryConfidential: f.get("salaryConfidential") === "on",
        education: String(f.get("education")),
        experienceYears: Number(f.get("experienceYears")) || undefined,
        description: String(f.get("description")),
        requirements: String(f.get("requirements")),
        logoUrl: logoPreview,
        bannerUrl: editing ? editing.bannerUrl ?? "" : "",
        bannerColor,
        createdAt: editing ? editing.createdAt : new Date().toISOString(),
      });
      setEditing(false);
      setError("");
    } catch (saveError) {
      setError(
        saveError instanceof Error
          ? saveError.message
          : "Falha ao salvar vaga.",
      );
    } finally {
      setSavingJob(false);
    }
  }
  const legacySalary = parseLegacySalaryRange(
    editing && editing.salary ? editing.salary : undefined,
  );
  return (
    <>
      <PageHeading
        eyebrow="RECRUTAMENTO"
        title="Gerenciar vagas"
        description="Publique e acompanhe as oportunidades da sua empresa."
        action={
          <Button type="button" onClick={() => openJobForm(null)}>
            <Plus size={17} /> Nova vaga
          </Button>
        }
      />
      <div className="management-toolbar">
        <div className="search-box">
          <input
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Buscar vaga por título ou área"
          />
        </div>
        <span className="total-label">
          {jobs.length}{" "}
          {jobs.length === 1 ? "vaga publicada" : "vagas publicadas"}
        </span>
      </div>
      <div className="company-job-list management-list">
        {jobs.map((j) => (
          <CompanyJob
            key={j.id}
            job={j}
            interested={
              data.interests.filter(
                (x) => x.jobId === j.id && x.action === "like",
              ).length
            }
            onEdit={() => openJobForm(j)}
            onDelete={() => {
              if (window.confirm(`Excluir a vaga “${j.title}”?`))
                void deleteJob(j.id).catch(() =>
                  setError("Não foi possível excluir a vaga."),
                );
            }}
          />
        ))}
        {!jobs.length && (
          <div className="empty-state">
            <span>
              <BriefcaseBusiness size={22} />
            </span>
            <h3>
              {query
                ? "Nenhuma vaga encontrada"
                : "Você ainda não publicou vagas"}
            </h3>
            <p>
              {query
                ? "Tente buscar outro cargo ou área."
                : "Crie sua primeira oportunidade para começar a encontrar talentos."}
            </p>
            <Button type="button" onClick={() => openJobForm(null)}>
              <Plus size={16} /> Publicar vaga
            </Button>
          </div>
        )}
      </div>
      {editing !== false && (
        <div
          className="modal-backdrop"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setEditing(false);
          }}
        >
          <section className="modal modal-wide">
            <header className="modal-head">
              <div>
                <span className="eyebrow">NOVA OPORTUNIDADE</span>
                <h2>{editing ? "Editar vaga" : "Publicar uma vaga"}</h2>
              </div>
              <button
                className="icon-button"
                onClick={() => setEditing(false)}
                aria-label="Fechar"
              >
                ×
              </button>
            </header>
            {error && <div className="form-error">{error}</div>}
            <form
              key={editing?.id ?? "new"}
              onSubmit={save}
              className="job-form"
            >
              <label className="field">
                <span>Título da vaga</span>
                <input
                  name="title"
                  defaultValue={editing?.title}
                  placeholder="Ex.: Product Designer Sênior"
                  required
                />
              </label>
              <div className="form-row">
                <label className="field">
                  <span>Área profissional</span>
                  <input
                    name="area"
                    defaultValue={editing?.area}
                    placeholder="Ex.: Design"
                    required
                  />
                </label>
                <label className="field">
                  <span>Nível</span>
                  <select name="level" defaultValue={editing?.level || "Pleno"}>
                    <option>Estágio</option>
                    <option>Júnior</option>
                    <option>Pleno</option>
                    <option>Sênior</option>
                    <option>Especialista</option>
                  </select>
                </label>
              </div>
              <div className="form-row">
                <label className="field">
                  <span>Localização</span>
                  <input
                    name="location"
                    defaultValue={editing?.location}
                    placeholder="Ex.: São Paulo, SP"
                    required
                  />
                </label>
                <label className="field">
                  <span>Modalidade</span>
                  <select name="mode" defaultValue={editing?.mode || "Remoto"}>
                    <option>Remoto</option>
                    <option>Híbrido</option>
                    <option>Presencial</option>
                  </select>
                </label>
              </div>
              <span className="choice-label">Faixa salarial oferecida</span>
              <div className="form-row">
                <label className="field">
                  <span>Salário mínimo (R$)</span>
                  <input
                    name="salaryMin"
                    type="text"
                    inputMode="numeric"
                    defaultValue={formatBRLInput(editing?.salaryMin ?? legacySalary.min)}
                    onChange={(event) => {
                      const digits = event.target.value.replace(/\D/g, "");
                      event.target.value = digits ? formatBRLInput(Number(digits)) : "";
                    }}
                    placeholder="6.000"
                  />
                </label>
                <label className="field">
                  <span>Salário máximo (R$)</span>
                  <input
                    name="salaryMax"
                    type="text"
                    inputMode="numeric"
                    defaultValue={formatBRLInput(editing?.salaryMax ?? legacySalary.max)}
                    onChange={(event) => {
                      const digits = event.target.value.replace(/\D/g, "");
                      event.target.value = digits ? formatBRLInput(Number(digits)) : "";
                    }}
                    placeholder="9.000"
                  />
                </label>
              </div>
              <label className="checkbox-field">
                <input
                  name="salaryConfidential"
                  type="checkbox"
                  defaultChecked={editing?.salaryConfidential ?? false}
                />
                <span>Manter a faixa salarial confidencial para candidatos</span>
              </label>
              <div className="form-row">
                <label className="field">
                  <span>Experiência mínima (anos)</span>
                  <input
                    name="experienceYears"
                    type="number"
                    min="0"
                    defaultValue={editing?.experienceYears}
                    placeholder="3"
                  />
                </label>
                <label className="field">
                  <span>Escolaridade / Formação desejada</span>
                  <input
                    name="education"
                    defaultValue={editing?.education}
                    placeholder="Ex.: Ensino Médio, Técnico em TI ou Superior"
                  />
                </label>
              </div>
              <label className="field">
                <span>Descrição da vaga</span>
                <textarea
                  name="description"
                  defaultValue={editing?.description}
                  placeholder="Conte sobre os desafios e responsabilidades..."
                  rows={4}
                  required
                />
              </label>
              <label className="field">
                <span>Requisitos e habilidades</span>
                <input
                  name="requirements"
                  defaultValue={editing?.requirements}
                  placeholder="Separe as habilidades por vírgula"
                  required
                />
                <small>Use vírgulas para separar os requisitos.</small>
              </label>
              <div className="job-branding-fields">
                <div className="field">
                  <span>Logo da empresa (opcional)</span>
                  <div className="job-logo-picker">
                    {logoPreview ? <img src={logoPreview} alt="Prévia da logo" /> : <span>{user?.companyName?.slice(0, 1) || user?.name.slice(0, 1) || "L"}</span>}
                    <div>
                      <Button type="button" variant="secondary" onClick={() => logoInput.current?.click()}>{logoPreview ? "Trocar arquivo" : "Enviar logo"}</Button>
                      {logoPreview && <Button type="button" variant="secondary" onClick={() => { setLogoPreview(""); if (logoInput.current) logoInput.current.value = ""; }}>Remover</Button>}
                      <small>PNG, JPG ou WebP. Até 1 MB.</small>
                    </div>
                    <input ref={logoInput} type="file" accept="image/png,image/jpeg,image/webp" hidden onChange={(event) => readLogo(event.target.files?.[0])} />
                  </div>
                </div>
                <label className="field">
                  <span>Cor do banner da vaga</span>
                  <div className="job-banner-color-picker">
                    <input type="color" value={bannerColor} onChange={(event) => setBannerColor(event.target.value)} aria-label="Escolher cor do banner" />
                    <input value={bannerColor} onChange={(event) => /^#[0-9a-fA-F]{6}$/.test(event.target.value) && setBannerColor(event.target.value)} aria-label="Código hexadecimal da cor" />
                    <span className="job-banner-preview" style={{ background: bannerColor }} />
                  </div>
                </label>
                <small>A logo e a cor padrão do perfil da empresa já vêm selecionadas. Você pode personalizá-las para esta vaga.</small>
              </div>
              <div className="modal-actions">
                <Button
                  type="button"
                  variant="secondary"
                disabled={savingJob}
                  onClick={() => setEditing(false)}
                >
                  Cancelar
                </Button>
                <Button type="submit" disabled={savingJob} aria-busy={savingJob}>
                  {savingJob ? "Salvando..." : editing ? "Salvar alterações" : "Publicar vaga"}{" "}
                  <ArrowRight size={16} />
                </Button>
              </div>
            </form>
          </section>
        </div>
      )}
    </>
  );
}
