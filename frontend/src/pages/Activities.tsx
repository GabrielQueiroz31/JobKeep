import { useState, type FormEvent } from "react";
import { useLocation, useNavigate, useParams } from "react-router-dom";
import {
  ArrowLeft,
  ArrowRight,
  Bell,
  BriefcaseBusiness,
  Check,
  CircleCheck,
  FileText,
  MapPin,
  MessageCircle,
  Send,
  Settings,
  ShieldAlert,
  Trash2,
  Users,
} from "lucide-react";
import { Button, PageHeading, Tag } from "../components/UI";
import { useStore } from "../store";
import { calculateCompatibility, formatBRL } from "../services/compatibility";
import type { ApplicationStatus } from "../types";

const statuses: ApplicationStatus[] = [
  "Enviada",
  "Em análise",
  "Em andamento",
  "Aprovada",
  "Rejeitada",
];

export function ApplicationsPage() {
  const { user, data } = useStore();
  const navigate = useNavigate();
  if (!user) return null;
  const applications = data.applications.filter(
    (item) => item.candidateId === user.id,
  );
  return (
    <>
      <PageHeading
        eyebrow="SUA JORNADA"
        title="Minhas candidaturas"
        description="Acompanhe as oportunidades em que vocÃƒÂª demonstrou interesse."
      />
      <div className="application-list">
        {applications.map((application) => {
          const job = data.jobs.find((item) => item.id === application.jobId);
          if (!job) return null;
          return (
            <article className="application-card card" key={application.id}>
              <span className="job-icon-box">
                <BriefcaseBusiness size={19} />
              </span>
              <div className="application-copy">
                <h2>{job.title}</h2>
                <p>
                  {job.company} Ã‚Â· {job.location}
                </p>
                <small>
                  Atualizada em{" "}
                  {new Date(application.updatedAt).toLocaleDateString("pt-BR")}
                </small>
              </div>
              <Tag tone={application.status === "Aprovada" ? "violet" : "blue"}>
                {application.status}
              </Tag>
            </article>
          );
        })}
        {!applications.length && (
          <div className="empty-state">
            <span>
              <FileText size={22} />
            </span>
            <h3>VocÃƒÂª ainda nÃƒÂ£o se candidatou</h3>
            <p>Quando demonstrar interesse em uma vaga, ela aparecerÃƒÂ¡ aqui.</p>
            <Button onClick={() => navigate("/opportunities")}>
              Explorar vagas <ArrowRight size={16} />
            </Button>
          </div>
        )}
      </div>
    </>
  );
}

export function InterestedCandidatesPage() {
  const { user, data, respondToCandidate, updateApplication } = useStore();
  const navigate = useNavigate();
  const location = useLocation();
  const jobs = data.jobs.filter((job) => job.companyId === user?.id);
  const initialJobId = (location.state as { jobId?: string } | null)?.jobId;
  const [jobId, setJobId] = useState(initialJobId ?? jobs[0]?.id ?? "");
  const [error, setError] = useState("");
  const selectedJob = jobs.find((job) => job.id === jobId);
  const interested = data.interests.filter(
    (item) => item.jobId === jobId && item.action === "like",
  );
  const candidates = interested
    .map((interest) => ({
      user: data.users.find((candidate) => candidate.id === interest.userId),
      interest,
      application: data.applications.find(
        (item) => item.candidateId === interest.userId && item.jobId === jobId,
      ),
      companyInterest: data.companyInterests.find(
        (item) => item.candidateId === interest.userId && item.jobId === jobId,
      ),
    }))
    .filter((item) => item.user);

  async function choose(candidateId: string, action: "like" | "skip") {
    if (!selectedJob) return;
    setError("");
    try {
      await respondToCandidate(candidateId, selectedJob.id, action);
    } catch (requestError) {
      setError(
        requestError instanceof Error
          ? requestError.message
          : "NÃƒÂ£o foi possÃƒÂ­vel registrar a resposta.",
      );
    }
  }

  return (
    <>
      <PageHeading
        eyebrow="SELEÃƒâ€¡ÃƒÆ’O"
        title="Candidatos interessados"
        description="ConheÃƒÂ§a as pessoas que demonstraram interesse nas suas vagas."
      />
      <div className="management-toolbar">
        <select
          className="filter-select"
          value={jobId}
          onChange={(event) => setJobId(event.target.value)}
          aria-label="Selecionar vaga"
        >
          {jobs.map((job) => (
            <option value={job.id} key={job.id}>
              {job.title}
            </option>
          ))}
        </select>
        <span className="total-label">{candidates.length} interessados</span>
      </div>
      {error && <div className="form-error page-error">{error}</div>}
      <div className="candidate-list">
        {candidates.map(
          ({ user: candidate, application, companyInterest }) =>
            candidate && (
              <article className="candidate-card card" key={candidate.id}>
                <div className="candidate-avatar">
                  {candidate.name
                    .split(" ")
                    .map((part) => part[0])
                    .slice(0, 2)
                    .join("")}
                </div>
                <div className="candidate-main">
                  <div className="candidate-title-line">
                    <div>
                      <h2>{candidate.name}</h2>
                      <p>{candidate.title || "Profissional"}</p>
                      {selectedJob && (
                        <span className="candidate-score-label">
                          {calculateCompatibility(candidate, selectedJob).score}% compatÃƒÂ­vel com esta vaga
                        </span>
                      )}
                    </div>
                    <span className="interest-status">
                      {companyInterest?.action === "like" ? (
                        <>
                          <CircleCheck size={14} /> Interesse demonstrado
                        </>
                      ) : companyInterest?.action === "skip" ? (
                        "Perfil recusado"
                      ) : (
                        "Novo perfil"
                      )}
                    </span>
                  </div>
                  <div className="job-meta">
                    <span>
                      <MapPin size={14} />
                      {candidate.location || "Local nÃƒÂ£o informado"}
                    </span>
                    {candidate.salaryMin != null && candidate.salaryMax != null && (
                      <span>PretensÃƒÂ£o: {formatBRL(candidate.salaryMin)} Ã¢â‚¬â€œ {formatBRL(candidate.salaryMax)}</span>
                    )}
                    {(candidate.salaryMin == null || candidate.salaryMax == null) && candidate.salary && (
                      <span>PretensÃƒÂ£o: {candidate.salary}</span>
                    )}
                    {candidate.workMode && <span>{candidate.workMode}</span>}
                  </div>
                  <p className="candidate-bio">
                    {candidate.bio ||
                      "Este profissional ainda nÃƒÂ£o adicionou um resumo."}
                  </p>
                  <div className="job-tags">
                    {(candidate.skills ?? []).slice(0, 5).map((skill) => (
                      <Tag key={skill}>{skill}</Tag>
                    ))}
                  </div>
                  <div className="candidate-actions">
                    <Button
                      variant="secondary"
                      onClick={() =>
                        navigate(`/candidates/${candidate.id}`, {
                          state: { jobId },
                        })
                      }
                    >
                      Ver perfil <ArrowRight size={15} />
                    </Button>
                    {application && (
                      <label className="status-select">
                        <span>Etapa</span>
                        <select
                          value={application.status}
                          onChange={(event) =>
                            void updateApplication(
                              application.id,
                              event.target.value as ApplicationStatus,
                            )
                          }
                        >
                          {statuses.map((status) => (
                            <option key={status}>{status}</option>
                          ))}
                        </select>
                      </label>
                    )}
                    <Button
                      variant="secondary"
                      onClick={() => void choose(candidate.id, "skip")}
                    >
                      Passar
                    </Button>
                    {data.matches.find(
                      (match) =>
                        match.candidateId === candidate.id &&
                        match.jobId === jobId,
                    ) ? (
                      <Button
                        onClick={() => {
                          const match = data.matches.find(
                            (item) =>
                              item.candidateId === candidate.id &&
                              item.jobId === jobId,
                          );
                          if (match) navigate(`/chat/${match.id}`);
                        }}
                      >
                        <MessageCircle size={15} /> Abrir chat
                      </Button>
                    ) : companyInterest?.action === "like" ? (
                      <span className="candidate-score-label">
                        {selectedJob &&
                        calculateCompatibility(candidate, selectedJob).score <
                          50
                          ? `Interesse mÃƒÂºtuo registrado, mas a compatibilidade ÃƒÂ© de ${calculateCompatibility(candidate, selectedJob).score}%. O chat exige pelo menos 50%.`
                          : "Interesse registrado. Se o match nÃƒÂ£o aparecer, atualize a pÃƒÂ¡gina para sincronizar a conversa."}
                      </span>
                    ) : (
                      <Button onClick={() => void choose(candidate.id, "like")}>
                        {companyInterest?.action === "skip" ? "Reconsiderar perfil" : "Demonstrar interesse"} <Check size={15} />
                      </Button>
                    )}
                  </div>
                </div>
              </article>
            ),
        )}
        {!jobs.length && (
          <div className="empty-state">
            <span>
              <BriefcaseBusiness size={22} />
            </span>
            <h3>Publique uma vaga primeiro</h3>
            <p>Depois vocÃƒÂª poderÃƒÂ¡ acompanhar os profissionais interessados.</p>
            <Button onClick={() => navigate("/jobs")}>
              Gerenciar vagas <ArrowRight size={15} />
            </Button>
          </div>
        )}
        {!!jobs.length && !candidates.length && (
          <div className="empty-state">
            <span>
              <Users size={22} />
            </span>
            <h3>Ainda nÃƒÂ£o hÃƒÂ¡ interessados nesta vaga</h3>
            <p>As pessoas que demonstrarem interesse aparecerÃƒÂ£o aqui.</p>
          </div>
        )}
      </div>
    </>
  );
}

export function CandidateDetailsPage() {
  const { candidateId } = useParams();
  const location = useLocation();
  const navigate = useNavigate();
  const { user, data, respondToCandidate } = useStore();
  const [actionError, setActionError] = useState("");
  const [savingAction, setSavingAction] = useState(false);
  const candidate = data.users.find((item) => item.id === candidateId);
  const locationState = location.state as { jobId?: string } | null;
  const job = data.jobs.find(
    (item) => item.id === locationState?.jobId && item.companyId === user?.id,
  ) ?? data.jobs.find((item) =>
    item.companyId === user?.id && data.interests.some((interest) =>
      interest.userId === candidateId && interest.jobId === item.id && interest.action === "like",
    ),
  );
  const compatibility = job && candidate
    ? calculateCompatibility(candidate, job)
    : null;
  async function respond(action: "like" | "skip") {
    if (!job || !candidate) return;
    setActionError("");
    setSavingAction(true);
    try {
      await respondToCandidate(candidate.id, job.id, action);
    } catch (requestError) {
      setActionError(requestError instanceof Error ? requestError.message : "NÃƒÆ’Ã‚Â£o foi possÃƒÆ’Ã‚Â­vel registrar a resposta.");
    } finally {
      setSavingAction(false);
    }
  }
  if (!candidate || candidate.role !== "candidate")
    return (
      <div className="empty-state">
        <h3>Perfil nÃƒÂ£o encontrado</h3>
      </div>
    );
  return (
    <>
      <button className="back-link" onClick={() => navigate("/interested", { state: { jobId: job?.id } })}>
        <ArrowLeft size={16} /> Voltar aos interessados
      </button>
      <div className="profile-layout candidate-profile-layout">
        <aside className="profile-summary card">
          <div className="profile-avatar-large avatar-candidate">
            {candidate.name
              .split(" ")
              .map((part) => part[0])
              .slice(0, 2)
              .join("")}
          </div>
          <h2>{candidate.name}</h2>
          <p className="profile-title">{candidate.title || "Profissional"}</p>
          <span className="profile-location">
            <MapPin size={15} />
            {candidate.location || "Local nÃƒÂ£o informado"}
          </span>
          <span className="profile-email">{candidate.email}</span>
          {candidate.resume?.dataUrl && (
            <a
              className="resume-download"
              href={candidate.resume.dataUrl}
              download={candidate.resume.name}
            >
              <FileText size={15} /> Baixar currÃƒÂ­culo
            </a>
          )}
          {job && (
            <div className="profile-actions">
              <Button
                disabled={savingAction}
                onClick={() => void respond("like")}
              >
                Tenho interesse <Check size={15} />
              </Button>
              <Button
                variant="secondary"
                disabled={savingAction}
                onClick={() => void respond("skip")}
              >
                Passar
              </Button>
            </div>
          )}
          {actionError && <div className="form-error">{actionError}</div>}
        </aside>
        <div className="profile-details">
          <section className="card detail-card">
            <header className="card-title">
              <div>
                <span className="eyebrow">PERFIL PROFISSIONAL</span>
                <h2>Sobre {candidate.name.split(" ")[0]}</h2>
              </div>
            </header>
            <p className="bio-text">
              {candidate.bio || "Resumo nÃƒÂ£o informado."}
            </p>
            {compatibility && job && (
              <div className="candidate-compatibility-summary">
                <b>{compatibility.score}% compatÃƒÂ­vel com {job.title}</b>
                {compatibility.factors.map((factor) => (
                  <p key={factor.label}>
                    {factor.label}: {factor.score === null ? "sem dados" : `${factor.score}%`} Ã¢â‚¬â€ {factor.note}
                  </p>
                ))}
                {!!compatibility.recommendations.length && (
                  <ul>{compatibility.recommendations.map((item) => <li key={item}>{item}</li>)}</ul>
                )}
              </div>
            )}
            <div className="inline-facts">
              <span>PretensÃƒÂ£o: {candidate.salaryMin != null && candidate.salaryMax != null ? `${formatBRL(candidate.salaryMin)} Ã¢â‚¬â€œ ${formatBRL(candidate.salaryMax)}` : candidate.salary || "NÃƒÂ£o informada"}</span>
              <span>{candidate.workMode || "Modalidade nÃƒÂ£o informada"}</span>
            </div>
          </section>
          <section className="card detail-card">
            <header className="card-title">
              <div>
                <span className="eyebrow">COMPETÃƒÅ NCIAS</span>
                <h2>Habilidades</h2>
              </div>
            </header>
            <div className="skill-list">
              {(candidate.skills ?? []).map((skill) => (
                <Tag key={skill}>{skill}</Tag>
              ))}
            </div>
          </section>
          <section className="card detail-card">
            <header className="card-title">
              <div>
                <span className="eyebrow">TRAJETÃƒâ€œRIA</span>
                <h2>ExperiÃƒÂªncias</h2>
              </div>
            </header>
            {candidate.experiences?.map((experience) => (
              <div className="timeline-item" key={experience.id}>
                <span className="timeline-dot" />
                <div>
                  <h3>
                    {experience.role} Ã‚Â· {experience.company}
                  </h3>
                  <p>
                    {experience.startDate} Ã¢â‚¬â€ {experience.endDate || "atual"}
                  </p>
                  <p>{experience.description}</p>
                </div>
              </div>
            ))}
            {candidate.experience && <p>{candidate.experience}</p>}
            {!candidate.experiences?.length && !candidate.experience && (
              <p className="muted-empty">Nenhuma experiÃƒÂªncia informada.</p>
            )}
          </section>
          <section className="card detail-card">
            <header className="card-title">
              <div>
                <span className="eyebrow">FORMAÃƒâ€¡ÃƒÆ’O</span>
                <h2>EducaÃƒÂ§ÃƒÂ£o</h2>
              </div>
            </header>
            {candidate.educationItems?.map((item) => (
              <div className="timeline-item" key={item.id}>
                <span className="timeline-dot timeline-dot-violet" />
                <div>
                  <h3>{item.course}</h3>
                  <p>
                    {item.institution} Ã‚Â· {item.level} Ã‚Â· {item.startDate} Ã¢â‚¬â€{" "}
                    {item.endDate}
                  </p>
                </div>
              </div>
            ))}
            {candidate.education && <p>{candidate.education}</p>}
          </section>
        </div>
      </div>
    </>
  );
}

export function MatchesPage() {
  const { user, data } = useStore();
  const navigate = useNavigate();
  const matches = data.matches.filter(
    (match) => match.candidateId === user?.id || match.companyId === user?.id,
  );
  return (
    <>
      <PageHeading
        eyebrow="CONEXÃƒâ€¢ES"
        title="Matches"
        description="As conversas ficam disponÃƒÂ­veis quando candidato e empresa demonstram interesse mÃƒÂºtuo."
      />
      <div className="match-list">
        {matches.map((match) => {
          const job = data.jobs.find((item) => item.id === match.jobId);
          const candidate = data.users.find((item) => item.id === match.candidateId);
          const compatibility = candidate && job
            ? calculateCompatibility(candidate, job)
            : null;
          const otherId =
            match.candidateId === user?.id
              ? match.companyId
              : match.candidateId;
          const other = data.users.find((item) => item.id === otherId);
          return (
            <article className="match-card card" key={match.id}>
              <span className="match-avatar">
                {(
                  other?.companyName ||
                  other?.name ||
                  job?.company ||
                  "J"
                ).slice(0, 1)}
              </span>
              <div className="match-copy">
                <h2>{other?.companyName || other?.name || job?.company}</h2>
                <p>{job?.title || "Oportunidade"}</p>
                <small>
                  Match em{" "}
                  {new Date(match.createdAt).toLocaleDateString("pt-BR")}
                </small>
                {compatibility && (
                  <div className="match-details">
                    <span>{compatibility.score}% compatÃƒÂ­vel</span>
                    {job?.salaryConfidential && user?.role === "candidate" ? (
                      <span>Faixa salarial confidencial</span>
                    ) : compatibility.salary.score === null ? (
                      <span>Faixa salarial nÃƒÂ£o informada</span>
                    ) : compatibility.salary.score === 0 ? (
                      <span>Sem interseÃƒÂ§ÃƒÂ£o salarial</span>
                    ) : (
                      <span>Faixa em comum: {formatBRL(compatibility.salary.min)} Ã¢â‚¬â€œ {formatBRL(compatibility.salary.max)}</span>
                    )}
                  </div>
                )}
              </div>
              <Button onClick={() => navigate(`/chat/${match.id}`)}>
                <MessageCircle size={16} /> Abrir conversa
              </Button>
            </article>
          );
        })}
        {!matches.length && (
          <div className="empty-state">
            <span>
              <MessageCircle size={22} />
            </span>
            <h3>Seus matches aparecerÃƒÂ£o aqui</h3>
            <p>
              Quando houver interesse dos dois lados, uma conversa serÃƒÂ¡
              liberada.
            </p>
          </div>
        )}
      </div>
    </>
  );
}

export function ChatPage() {
  const { matchId } = useParams();
  const navigate = useNavigate();
  const { user, data, sendMessage } = useStore();
  const [content, setContent] = useState("");
  const [error, setError] = useState("");
  const match = data.matches.find((item) => item.id === matchId);
  const messages = data.messages.filter((item) => item.matchId === matchId);
  const job = data.jobs.find((item) => item.id === match?.jobId);
  const otherId =
    match?.candidateId === user?.id ? match?.companyId : match?.candidateId;
  const other = data.users.find((item) => item.id === otherId);
  async function submit(event: FormEvent) {
    event.preventDefault();
    const text = content.trim();
    if (!match || !text) return;
    try {
      await sendMessage(match.id, text);
      setContent("");
      setError("");
    } catch (sendError) {
      setError(
        sendError instanceof Error
          ? sendError.message
          : "NÃƒÂ£o foi possÃƒÂ­vel enviar a mensagem.",
      );
    }
  }
  if (!match)
    return (
      <div className="empty-state">
        <h3>Conversa indisponÃƒÂ­vel</h3>
        <p>O chat sÃƒÂ³ pode ser aberto apÃƒÂ³s um match.</p>
      </div>
    );
  return (
    <section className="chat-panel card">
      <header className="chat-header">
        <button
          className="icon-button"
          onClick={() => navigate(-1)}
          aria-label="Voltar"
        >
          <ArrowLeft size={18} />
        </button>
        <span className="match-avatar">
          {(other?.companyName || other?.name || "J").slice(0, 1)}
        </span>
        <div>
          <b>{other?.companyName || other?.name || "ConexÃƒÂ£o JobKeep"}</b>
          <small>{job?.title}</small>
        </div>
      </header>
      <div className="chat-messages">
        {messages.map((message) => (
          <div
            className={`chat-bubble ${message.senderId === user?.id ? "chat-mine" : ""}`}
            key={message.id}
          >
            <p>{message.content}</p>
            <small>
              {new Date(message.createdAt).toLocaleString("pt-BR", {
                dateStyle: "short",
                timeStyle: "short",
              })}
            </small>
          </div>
        ))}
        {!messages.length && (
          <div className="chat-empty">
            O match aconteceu. Envie uma mensagem para comeÃƒÂ§ar a conversa.
          </div>
        )}
      </div>
      {error && <div className="form-error">{error}</div>}
      <form className="chat-compose" onSubmit={submit}>
        <input
          value={content}
          onChange={(event) => setContent(event.target.value)}
          placeholder="Escreva uma mensagem..."
          maxLength={2000}
          aria-label="Mensagem"
        />
        <Button type="submit" disabled={!content.trim()}>
          <Send size={16} /> Enviar
        </Button>
      </form>
    </section>
  );
}

export function NotificationsPage() {
  const { data, markAllNotificationsRead, markNotificationRead } = useStore();
  const [error, setError] = useState("");
  async function runNotificationAction(action: () => Promise<void>) {
    setError("");
    try {
      await action();
    } catch (requestError) {
      setError(requestError instanceof Error ? requestError.message : "NÃ£o foi possÃ­vel atualizar as notificaÃ§Ãµes.");
    }
  }
  const unread = data.notifications.filter((item) => !item.read).length;
  return (
    <>
      <PageHeading
        eyebrow="ATUALIZAÃƒâ€¡Ãƒâ€¢ES"
        title="NotificaÃƒÂ§ÃƒÂµes"
        description="Acompanhe novidades sobre interesses, matches e candidaturas."
        action={
          unread > 0 ? (
            <Button
              variant="secondary"
              onClick={() => void runNotificationAction(markAllNotificationsRead)}
            >
              Marcar todas como lidas
            </Button>
          ) : undefined
        }
      />
      {error && <div className="form-error page-error">{error}</div>}
      <div className="notification-list">
        {data.notifications.map((item) => (
          <article
            className={`notification-card card ${item.read ? "notification-read" : ""}`}
            key={item.id}
          >
            <span className={`notification-icon notification-${item.type}`}>
              <Bell size={17} />
            </span>
            <div>
              <h2>{item.title}</h2>
              <p>{item.message}</p>
              <small>
                {new Date(item.createdAt).toLocaleString("pt-BR", {
                  dateStyle: "short",
                  timeStyle: "short",
                })}
              </small>
            </div>
            {!item.read && (
              <button
                className="text-action"
                onClick={() => void runNotificationAction(() => markNotificationRead(item.id))}
              >
                Marcar lida
              </button>
            )}
          </article>
        ))}
        {!data.notifications.length && (
          <div className="empty-state">
            <span>
              <Bell size={22} />
            </span>
            <h3>Nenhuma notificaÃƒÂ§ÃƒÂ£o por enquanto</h3>
            <p>Novidades da sua conta aparecerÃƒÂ£o aqui.</p>
          </div>
        )}
      </div>
    </>
  );
}

export function SettingsPage() {
  const { user, deleteAccount } = useStore();
  const navigate = useNavigate();
  const [error, setError] = useState("");
  function downloadProfile() {
    if (!user) return;
    const { password: _password, ...safeUser } = user;
    const url = URL.createObjectURL(
      new Blob([JSON.stringify(safeUser, null, 2)], {
        type: "application/json",
      }),
    );
    const anchor = document.createElement("a");
    anchor.href = url;
    anchor.download = "jobkeep-meus-dados.json";
    anchor.click();
    URL.revokeObjectURL(url);
  }
  async function removeAccount() {
    if (
      !window.confirm(
        "Excluir sua conta e os dados relacionados do JobKeep? Esta aÃƒÂ§ÃƒÂ£o nÃƒÂ£o pode ser desfeita.",
      )
    )
      return;
    try {
      await deleteAccount();
      navigate("/register", { replace: true });
    } catch (deleteError) {
      setError(
        deleteError instanceof Error
          ? deleteError.message
          : "NÃƒÂ£o foi possÃƒÂ­vel excluir a conta.",
      );
    }
  }
  return (
    <>
      <PageHeading
        eyebrow="CONTA"
        title="ConfiguraÃƒÂ§ÃƒÂµes"
        description="Gerencie seus dados e a sua conta."
      />
      {error && <div className="form-error page-error">{error}</div>}
      <div className="settings-grid">
        <section className="card settings-card">
          <span className="settings-icon">
            <Settings size={18} />
          </span>
          <div>
            <h2>Seus dados</h2>
            <p>Baixe uma cÃƒÂ³pia das informaÃƒÂ§ÃƒÂµes bÃƒÂ¡sicas do seu perfil.</p>
          </div>
          <Button variant="secondary" onClick={downloadProfile}>
            Exportar perfil <ArrowRight size={15} />
          </Button>
        </section>
        <section className="card settings-card settings-danger">
          <span className="settings-icon">
            <Trash2 size={18} />
          </span>
          <div>
            <h2>Excluir minha conta</h2>
            <p>
              Remove seu acesso e os dados associados, incluindo vagas ou
              candidaturas relacionadas.
            </p>
          </div>
          <Button variant="danger" onClick={() => void removeAccount()}>
            Excluir conta
          </Button>
        </section>
        <section className="card settings-card">
          <span className="settings-icon">
            <ShieldAlert size={18} />
          </span>
          <div>
            <h2>Dados e privacidade</h2>
            <p>
              Este ÃƒÂ© um protÃƒÂ³tipo. A senha ÃƒÂ© protegida no banco; use apenas
              dados de demonstraÃƒÂ§ÃƒÂ£o.
            </p>
          </div>
        </section>
      </div>
    </>
  );
}

export function AdminPage() {
  const {
    data,
    adminSetUserActive,
    adminDeleteUser,
    adminDeleteJob,
    restoreDemo,
  } = useStore();
  const [error, setError] = useState("");
  async function runAdminAction(action: () => Promise<void>) {
    setError("");
    try {
      await action();
    } catch (requestError) {
      setError(requestError instanceof Error ? requestError.message : "NÃ£o foi possÃ­vel concluir a aÃ§Ã£o administrativa.");
    }
  }
  async function handleRestoreDemo() {
    if (
      !window.confirm(
        "Restaurar as contas e vagas de demonstraÃƒÂ§ÃƒÂ£o? As alteraÃƒÂ§ÃƒÂµes feitas nos registros demonstrativos serÃƒÂ£o apagadas; suas contas reais serÃƒÂ£o mantidas.",
      )
    )
      return;
    try {
      await restoreDemo();
    } catch (restoreError) {
      setError(
        restoreError instanceof Error
          ? restoreError.message
          : "NÃƒÂ£o foi possÃƒÂ­vel restaurar os dados.",
      );
    }
  }
  return (
    <>
      <PageHeading
        eyebrow="ADMINISTRAÃƒâ€¡ÃƒÆ’O"
        title="Painel administrativo"
        description="Gerencie usuÃƒÂ¡rios e oportunidades cadastrados."
        action={
          <Button variant="secondary" onClick={() => void handleRestoreDemo()}>
            Restaurar demonstraÃƒÂ§ÃƒÂ£o
          </Button>
        }
      />
      {error && <div className="form-error page-error">{error}</div>}
      <div className="stat-grid">
        <div className="stat-card">
          <span className="stat-icon stat-blue">
            <Users size={18} />
          </span>
          <div>
            <small>UsuÃƒÂ¡rios</small>
            <b>{data.users.length}</b>
          </div>
        </div>
        <div className="stat-card">
          <span className="stat-icon stat-violet">
            <BriefcaseBusiness size={18} />
          </span>
          <div>
            <small>Vagas</small>
            <b>{data.jobs.length}</b>
          </div>
        </div>
        <div className="stat-card">
          <span className="stat-icon stat-green">
            <CircleCheck size={18} />
          </span>
          <div>
            <small>Matches</small>
            <b>{data.matches.length}</b>
          </div>
        </div>
      </div>
      <section className="card admin-table-card">
        <header className="card-title">
          <div>
            <span className="eyebrow">CONTAS</span>
            <h2>UsuÃƒÂ¡rios</h2>
          </div>
        </header>
        <div className="admin-table-wrap">
          <table className="admin-table">
            <thead>
              <tr>
                <th>Nome</th>
                <th>E-mail</th>
                <th>Tipo</th>
                <th>Status</th>
                <th>Ações</th>
              </tr>
            </thead>
            <tbody>
              {data.users.map((person) => (
                <tr key={person.id}>
                  <td>{person.name}</td>
                  <td>{person.email}</td>
                  <td>
                    {person.role === "candidate"
                      ? "Candidato"
                      : person.role === "company"
                        ? "Empresa"
                        : "Admin"}
                  </td>
                  <td>{person.active === false ? "Desativada" : "Ativa"}</td>
                  <td>
                    <button
                      className="text-action"
                      disabled={person.id === data.session}
                      onClick={() =>
                        void runAdminAction(() => adminSetUserActive(
                          person.id,
                          person.active === false,
                        ))
                      }
                    >
                      {person.active === false ? "Ativar" : "Desativar"}
                    </button>
                    {person.id !== data.session && (
                      <button
                        className="text-action danger-text"
                        onClick={() => {
                          if (
                            window.confirm(`Excluir a conta ${person.email}?`)
                          )
                            void runAdminAction(() => adminDeleteUser(person.id));
                        }}
                      >
                        Excluir
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
      <section className="card admin-table-card">
        <header className="card-title">
          <div>
            <span className="eyebrow">CONTEÚDO</span>
            <h2>Vagas cadastradas</h2>
          </div>
        </header>
        <div className="admin-table-wrap">
          <table className="admin-table">
            <thead>
              <tr>
                <th>Vaga</th>
                <th>Empresa</th>
                <th>LocalizaÃƒÂ§ÃƒÂ£o</th>
                <th>Ações</th>
              </tr>
            </thead>
            <tbody>
              {data.jobs.map((job) => (
                <tr key={job.id}>
                  <td>{job.title}</td>
                  <td>{job.company}</td>
                  <td>{job.location}</td>
                  <td>
                    <button
                      className="text-action danger-text"
                      onClick={() => {
                        if (window.confirm(`Excluir a vaga ${job.title}?`))
                          void runAdminAction(() => adminDeleteJob(job.id));
                      }}
                    >
                      Excluir
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {!data.jobs.length && (
          <p className="muted-empty">Nenhuma vaga cadastrada.</p>
        )}
      </section>
    </>
  );
}
