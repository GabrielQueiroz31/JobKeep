import { useState } from "react";
import {
  ArrowRight,
  ArrowLeft,
  Bookmark,
  BriefcaseBusiness,
  Check,
  Compass,
  MapPin,
  Search,
  Sparkles,
  X,
} from "lucide-react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { Button, PageHeading, Tag } from "../components/UI";
import { useStore } from "../store";
import { calculateCompatibility, formatBRL } from "../services/compatibility";
import type { Job, User } from "../types";
function matchFor(job: Job, candidate: User) {
  return calculateCompatibility(candidate, job).score;
}

function salaryLabel(job: Job, canViewConfidential = false) {
  if (job.salaryConfidential && !canViewConfidential) return "SalÃ¡rio confidencial";
  if (job.salaryMin !== undefined && job.salaryMax !== undefined) {
    return `${formatBRL(job.salaryMin)} â€“ ${formatBRL(job.salaryMax)}`;
  }
  return job.salary || "Faixa nÃ£o informada";
}
function JobCard({
  job,
  match,
  onRespond,
  responded,
}: {
  job: Job;
  match: number;
  onRespond: (action: "like" | "skip") => void;
  responded?: string;
}) {
  const { data, toggleSaved } = useStore();
  const saved = data.savedJobs.includes(job.id);
  const [saveError, setSaveError] = useState("");
  async function toggleSavedSafely() {
    setSaveError("");
    try {
      await toggleSaved(job.id);
    } catch (requestError) {
      setSaveError(requestError instanceof Error ? requestError.message : "Não foi possível salvar a vaga.");
    }
  }
  return (
    <article className="job-card" style={{ fontFamily: job.companyFontFamily || undefined }}>
      {(job.bannerUrl || job.bannerColor) && (
        <div className="job-card-banner" style={{ background: job.bannerColor || undefined }}>
          {job.bannerUrl && <img src={job.bannerUrl} alt="" />}
        </div>
      )}
      <div className="job-card-top">
        <span className="company-logo">
          {job.logoUrl ? <img src={job.logoUrl} alt={`${job.company} logo`} /> : job.company.slice(0, 1)}
        </span>
        <div className="job-heading-copy">
          <h3>
            <Link to={`/opportunities/${job.id}`}>{job.title}</Link>
          </h3>
          <span>{job.company}</span>
        </div>
        <button
          className={`save-job ${saved ? "saved" : ""}`}
          title={saved ? "Remover dos salvos" : "Salvar vaga"}
          aria-label={saved ? "Remover dos salvos" : "Salvar vaga"}
          onClick={() => void toggleSavedSafely()}
        >
          <Bookmark size={18} fill={saved ? "currentColor" : "none"} />
        </button>
      </div>
      <div className="job-meta">
        <span>
          <MapPin size={14} />
          {job.location}
        </span>
        <span>
          <BriefcaseBusiness size={14} />
          {job.mode}
        </span>
        <span className="salary">{salaryLabel(job)}</span>
      </div>
      <p className="job-description">{job.description}</p>
      <div className="job-tags">
        {job.requirements
          .split(",")
          .slice(0, 4)
          .map((tag) => (
            <Tag key={tag}>{tag.trim()}</Tag>
          ))}
      </div>
      <div className="job-card-bottom">
        {saveError && <span className="form-error">{saveError}</span>}
        <span className="match-label">
          <span
            className="match-ring"
            style={{ "--match": `${match}%` } as React.CSSProperties}
          >
            <span />
          </span>
          <span>
            <b>{match}% compatÃ­vel</b>
            <small>com seu perfil</small>
          </span>
        </span>
        {responded ? (
          <span
            className={`response-pill ${responded === "like" ? "response-like" : "response-skip"}`}
          >
            {responded === "like" ? (
              <>
                <Check size={14} /> Interesse enviado
              </>
            ) : (
              <>Oportunidade recusada</>
            )}
          </span>
        ) : (
          <div className="job-actions">
            <Button
              variant="secondary"
              className="icon-action"
              title="NÃ£o tenho interesse"
              aria-label="NÃ£o tenho interesse"
              onClick={() => onRespond("skip")}
            >
              <X size={17} />
            </Button>
            <Button
              className="interest-button"
              onClick={() => onRespond("like")}
            >
              Tenho interesse <ArrowRight size={15} />
            </Button>
          </div>
        )}
      </div>
    </article>
  );
}

export function JobDetailPage() {
  const { jobId } = useParams();
  const navigate = useNavigate();
  const { user, data, respond, toggleSaved } = useStore();
  const [actionError, setActionError] = useState("");
  const [savingAction, setSavingAction] = useState(false);
  const foundJob = data.jobs.find((item) => item.id === jobId);
  if (!foundJob || !user) {
    return (
      <div className="empty-state">
        <h3>Esta vaga nÃ£o estÃ¡ mais disponÃ­vel</h3>
        <Button onClick={() => navigate("/opportunities")}>
          Voltar Ã s oportunidades
        </Button>
      </div>
    );
  }
  const job = foundJob;
  const isCandidate = user.role === "candidate";
  const compatibility = isCandidate
    ? calculateCompatibility(user, job)
    : null;
  const saved = data.savedJobs.includes(job.id);
  async function toggleSavedSafely() {
    setActionError("");
    try {
      await toggleSaved(job.id);
    } catch (requestError) {
      setActionError(requestError instanceof Error ? requestError.message : "NÃƒÂ£o foi possÃ­vel atualizar a vaga salva.");
    }
  }
  const interest = data.interests.find(
    (item) => item.userId === user.id && item.jobId === job.id,
  );
  async function respondAndReturn(action: "like" | "skip") {
    setActionError("");
    setSavingAction(true);
    try {
      await respond(job.id, action);
      navigate("/opportunities");
    } catch (requestError) {
      setActionError(requestError instanceof Error ? requestError.message : "Não foi possível registrar sua resposta.");
    } finally {
      setSavingAction(false);
    }
  }
  return (
    <>
      <button className="back-link" onClick={() => navigate(-1)}>
        <ArrowLeft size={16} /> Voltar Ã s oportunidades
      </button>
      <article className="card job-detail-card" style={{ fontFamily: job.companyFontFamily || undefined }}>
        {(job.bannerUrl || job.bannerColor) && (
          <div className="job-detail-banner" style={{ background: job.bannerColor || undefined }}>
            {job.bannerUrl && <img src={job.bannerUrl} alt="" />}
          </div>
        )}
        <div className="job-detail-head">
          <span className="company-logo company-logo-large">
            {job.logoUrl ? <img src={job.logoUrl} alt={`${job.company} logo`} /> : job.company.slice(0, 1)}
          </span>
          <div>
            <span className="eyebrow">{job.company}</span>
            <h1>{job.title}</h1>
            <p>
              {job.area} Â· {job.level}
            </p>
          </div>
          <button
            className={`save-job ${saved ? "saved" : ""}`}
            onClick={() => void toggleSavedSafely()}
            aria-label={saved ? "Remover vaga salva" : "Salvar vaga"}
          >
            <Bookmark size={19} fill={saved ? "currentColor" : "none"} />
          </button>
        </div>
        <div className="job-meta job-detail-meta">
          <span>
            <MapPin size={15} />
            {job.location}
          </span>
          <span>
            <BriefcaseBusiness size={15} />
            {job.mode}
          </span>
          <span className="salary">{salaryLabel(job, user.role === "company" && job.companyId === user.id)}</span>
        </div>
        {compatibility && <div className="compatibility-panel">
          <div className="compatibility-overview">
            <span
              className="match-ring"
              style={
                { "--match": `${compatibility.score}%` } as React.CSSProperties
              }
            >
              <span />
            </span>
            <div>
              <b>{compatibility.score}% de compatibilidade</b>
              <small>Dados ausentes contam como neutros (50%) atÃ© vocÃª completar o perfil. Cobertura atual: {compatibility.coverage}%.</small>
            </div>
          </div>
          <div className="compatibility-factors">
            {compatibility.factors.map((factor) => (
              <div className="factor-row" key={factor.label}>
                <span>{factor.label}</span>
                <div className="factor-track">
                  <span style={{ width: `${factor.score ?? 0}%` }} />
                </div>
                <b>{factor.score === null ? "N/D" : `${factor.score}%`}</b>
                <small className="factor-note">{factor.note}</small>
              </div>
            ))}
          </div>
          {!!compatibility.recommendations.length && (
            <div className="compatibility-recommendations">
              <b>O que pode melhorar</b>
              <ul>
                {compatibility.recommendations.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            </div>
          )}
          {!job.salaryConfidential && compatibility.salary.score !== null && compatibility.salary.score > 0 && (
            <p className="salary-overlap-note">
              Faixa compatÃ­vel: {formatBRL(compatibility.salary.min)} â€“ {formatBRL(compatibility.salary.max)}.
            </p>
          )}
          <small className="simulation-note">
            Pesos: habilidades 35%, experiÃªncia 25%, formaÃ§Ã£o 15%, salÃ¡rio 15% e preferÃªncias 10%.
            Um Match exige interesse mÃºtuo e pelo menos 50% de compatibilidade.
          </small>
        </div>}
        <section className="job-detail-section">
          <h2>Sobre a oportunidade</h2>
          <p>{job.description}</p>
        </section>
        <section className="job-detail-section">
          <h2>Requisitos e competÃªncias</h2>
          <div className="job-tags">
            {job.requirements
              .split(/[,;\n]/)
              .map((item) => item.trim())
              .filter(Boolean)
              .map((item) => (
                <Tag key={item}>{item}</Tag>
              ))}
          </div>
          {job.education && (
            <p className="detail-extra">
              <b>FormaÃ§Ã£o:</b> {job.education}
            </p>
          )}
          {job.experienceYears !== undefined && (
            <p className="detail-extra">
              <b>ExperiÃªncia:</b> a partir de {job.experienceYears} anos
            </p>
          )}
        </section>
        {actionError && <div className="form-error page-error">{actionError}</div>}
        <div className="job-detail-actions">
          {!isCandidate ? (
            <>
              {user.role === "company" && job.companyId === user.id && <Link className="btn btn-secondary" to="/jobs">Gerenciar vaga</Link>}
              {user.role === "company" && job.companyId === user.id && <Link className="btn btn-primary" to="/interested" state={{ jobId: job.id }}>Ver candidatos interessados</Link>}
            </>
          ) : interest ? (
            <span className="response-pill">
              VocÃª{" "}
              {interest.action === "like"
                ? "demonstrou interesse"
                : "recusou esta vaga"}
              .
            </span>
          ) : (
            <>
              <Button
                variant="secondary"
                disabled={savingAction}
                onClick={() => void respondAndReturn("skip")}
              >
                <X size={16} /> NÃ£o tenho interesse
              </Button>
              <Button
                disabled={savingAction}
                onClick={() => void respondAndReturn("like")}
              >
                Tenho interesse <ArrowRight size={16} />
              </Button>
            </>
          )}
        </div>
        {actionError && <div className="form-error page-error">{actionError}</div>}
      </article>
    </>
  );
}
export function CandidateHome() {
  const { user, data, respond } = useStore();
  if (!user) return null;
  const activeJobs = data.jobs.filter(
    (j) =>
      !data.interests.some((x) => x.userId === user.id && x.jobId === j.id),
  ).sort((a, b) => matchFor(b, user) - matchFor(a, user));
  const likes = data.interests.filter(
    (x) => x.userId === user.id && x.action === "like",
  ).length;
  return (
    <>
      <div className="welcome-banner">
        <div className="welcome-art">
          <span className="welcome-spark spark-a">âœ¦</span>
          <span className="welcome-spark spark-b">âœ§</span>
          <span className="welcome-circle circle-a" />
          <span className="welcome-circle circle-b" />
        </div>
        <div className="welcome-copy">
          <span className="welcome-kicker">
            <Sparkles size={14} /> SEU PRÃ“XIMO CAPÃTULO
          </span>
          <h1>
            OlÃ¡, {user.name.split(" ")[0]}! <span>âœ³</span>
          </h1>
          <p>Encontramos novas oportunidades que combinam com o seu talento.</p>
          <Link to="/profile" className="welcome-link">
            Complete seu perfil <ArrowRight size={15} />
          </Link>
        </div>
        <div className="welcome-stat">
          <span>OPORTUNIDADES</span>
          <b>{activeJobs.length}</b>
          <small>para explorar hoje</small>
        </div>
      </div>
      <div className="stat-grid">
        <div className="stat-card">
          <span className="stat-icon stat-blue">
            <Compass size={18} />
          </span>
          <div>
            <small>DisponÃ­veis para vocÃª</small>
            <b>{activeJobs.length}</b>
          </div>
          <span className="stat-caption">novas vagas</span>
        </div>
        <div className="stat-card">
          <span className="stat-icon stat-violet">
            <Sparkles size={18} />
          </span>
          <div>
            <small>Compatibilidade mÃ©dia</small>
            <b>
              {activeJobs.length
                ? Math.round(
                    activeJobs.reduce((a, j) => a + matchFor(j, user), 0) /
                      activeJobs.length,
                  )
                : "â€”"}
              %
            </b>
          </div>
          <span className="stat-caption">com seu perfil</span>
        </div>
        <div className="stat-card">
          <span className="stat-icon stat-green">
            <Check size={18} />
          </span>
          <div>
            <small>Interesses enviados</small>
            <b>{likes}</b>
          </div>
          <span className="stat-caption">atÃ© agora</span>
        </div>
      </div>
      <div className="section-heading">
        <div>
          <span className="eyebrow">FEITAS PARA VOCÃŠ</span>
          <h2>Oportunidades em destaque</h2>
          <p>Vagas alinhadas ao seu perfil e ao que vocÃª busca.</p>
        </div>
        <Link to="/opportunities" className="text-link">
          Ver todas <ArrowRight size={15} />
        </Link>
      </div>
      <div className="job-grid">
        {activeJobs.slice(0, 2).map((j) => (
          <JobCard
            key={j.id}
            job={j}
            match={matchFor(j, user)}
            onRespond={(a) => respond(j.id, a)}
          />
        ))}
      </div>
      <div className="profile-tip">
        <span className="tip-icon">
          <Sparkles size={18} />
        </span>
        <div>
          <b>Um perfil completo aumenta suas chances.</b>
          <p>
            Adicione mais habilidades e experiÃªncias para encontrar vagas ainda
            mais compatÃ­veis.
          </p>
        </div>
        <Link to="/profile">
          Completar perfil <ArrowRight size={15} />
        </Link>
      </div>
    </>
  );
}
export function OpportunitiesPage() {
  const { user, data, respond } = useStore();
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState("Todas");
  const [location, setLocation] = useState("");
  const [area, setArea] = useState("Todas");
  const [salaryLimit, setSalaryLimit] = useState("");
  const [tab, setTab] = useState<"available" | "responses">("available");
  if (!user) return null;
  const mine = data.interests.filter((x) => x.userId === user.id);
  const visible = data.jobs
    .filter((j) =>
      tab === "available"
        ? !mine.some((x) => x.jobId === j.id)
        : mine.some((x) => x.jobId === j.id),
    )
    .filter((j) =>
      `${j.title} ${j.company} ${j.area} ${j.location}`
        .toLowerCase()
        .includes(query.toLowerCase()),
    )
    .filter((j) => filter === "Todas" || j.mode === filter)
    .filter((j) => !area || area === "Todas" || j.area === area)
    .filter(
      (j) =>
        !location || j.location.toLowerCase().includes(location.toLowerCase()),
    )
    .filter(
      (j) =>
        !salaryLimit ||
        j.salaryMax === undefined ||
        j.salaryMax <= Number(salaryLimit),
    );
  const areas = [...new Set(data.jobs.map((job) => job.area).filter(Boolean))];
  return (
    <>
      <PageHeading
        eyebrow="SUA PRÃ“XIMA CONQUISTA"
        title="Explorar vagas"
        description="Descubra oportunidades que combinam com o seu perfil."
      />
      <div className="opportunity-tools">
        <div className="search-box">
          <Search size={17} />
          <input
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Cargo, empresa ou palavra-chave"
          />
        </div>
        <select
          className="filter-select"
          value={filter}
          onChange={(e) => setFilter(e.target.value)}
        >
          <option>Todas</option>
          <option>Remoto</option>
          <option>HÃ­brido</option>
          <option>Presencial</option>
        </select>
        <select
          className="filter-select"
          value={area}
          onChange={(e) => setArea(e.target.value)}
          aria-label="Filtrar por Ã¡rea"
        >
          <option>Todas</option>
          {areas.map((item) => (
            <option key={item}>{item}</option>
          ))}
        </select>
        <input
          className="filter-select"
          value={location}
          onChange={(e) => setLocation(e.target.value)}
          placeholder="LocalizaÃ§Ã£o"
          aria-label="Filtrar por localizaÃ§Ã£o"
        />
        <input
          className="filter-select salary-filter"
          type="number"
          min="0"
          value={salaryLimit}
          onChange={(e) => setSalaryLimit(e.target.value)}
          placeholder="SalÃ¡rio mÃ¡x."
          aria-label="Filtrar pelo salÃ¡rio mÃ¡ximo"
        />
      </div>
      <div className="tabs">
        <button
          className={tab === "available" ? "tab-active" : ""}
          onClick={() => setTab("available")}
        >
          Todas as vagas <span>{data.jobs.length - mine.length}</span>
        </button>
        <button
          className={tab === "responses" ? "tab-active" : ""}
          onClick={() => setTab("responses")}
        >
          Minhas respostas <span>{mine.length}</span>
        </button>
      </div>
      <div className="opportunity-list">
        {visible.map((j) => {
          const interest = mine.find((x) => x.jobId === j.id);
          return (
            <JobCard
              key={j.id}
              job={j}
              match={matchFor(j, user)}
              responded={interest?.action}
              onRespond={(a) => respond(j.id, a)}
            />
          );
        })}
        {!visible.length && (
          <div className="empty-state">
            <span>
              <Search size={22} />
            </span>
            <h3>Nenhuma vaga encontrada</h3>
            <p>
              Tente ajustar seus filtros ou volte mais tarde para ver novas
              oportunidades.
            </p>
            <Button
              variant="secondary"
              onClick={() => {
                setQuery("");
                setFilter("Todas");
                setLocation("");
                setArea("Todas");
                setSalaryLimit("");
              }}
            >
              Limpar filtros
            </Button>
          </div>
        )}
      </div>
    </>
  );
}

export function SavedJobsPage() {
  const { user, data, respond } = useStore();
  if (!user) return null;
  const jobs = data.jobs.filter((job) => data.savedJobs.includes(job.id));
  return (
    <>
      <PageHeading eyebrow="SUAS OPORTUNIDADES" title="Vagas salvas" description="Retome as oportunidades que vocÃª guardou para ver depois." />
      <div className="opportunity-list">
        {jobs.map((job) => {
          const interest = data.interests.find((item) => item.userId === user.id && item.jobId === job.id);
          return <JobCard key={job.id} job={job} match={matchFor(job, user)} responded={interest?.action} onRespond={(action) => respond(job.id, action)} />;
        })}
        {!jobs.length && <div className="empty-state"><span><Bookmark size={22} /></span><h3>Nenhuma vaga salva</h3><p>Use o marcador em uma oportunidade para encontrÃ¡-la aqui.</p><Link className="btn btn-primary" to="/opportunities">Explorar vagas</Link></div>}
      </div>
    </>
  );
}
