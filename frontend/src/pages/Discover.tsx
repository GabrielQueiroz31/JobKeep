import { useState, type KeyboardEvent, type PointerEvent } from "react";
import {
  BriefcaseBusiness,
  Heart,
  MapPin,
  Sparkles,
  UserRound,
  X,
} from "lucide-react";
import { Link } from "react-router-dom";
import { Button, PageHeading, Tag } from "../components/UI";
import { useStore } from "../store";
import { calculateCompatibility, formatBRL } from "../services/compatibility";
import type { Job, User } from "../types";

const SWIPE_THRESHOLD = 105;

interface SwipeCard {
  id: string;
  job: Job;
  candidate?: User;
}

export function DiscoverPage() {
  const { user, data, respond, respondToCandidate } = useStore();
  const [selectedJobId, setSelectedJobId] = useState("");
  const [drag, setDrag] = useState<{ pointerId: number; startX: number } | null>(
    null,
  );
  const [dragX, setDragX] = useState(0);
  const [leaving, setLeaving] = useState<{ id: string; action: "like" | "skip" } | null>(
    null,
  );
  const [pending, setPending] = useState(false);
  const [error, setError] = useState("");

  if (!user) return null;

  const companyJobs = data.jobs.filter(
    (job) => job.companyId === user.id && job.active !== false,
  );
  const selectedJob =
    companyJobs.find((job) => job.id === selectedJobId) ?? companyJobs[0];
  const cards: SwipeCard[] =
    user.role === "candidate"
      ? data.jobs
          .filter(
            (job) =>
              job.active !== false &&
              job.companyId !== user.id &&
              !data.interests.some(
                (interest) =>
                  interest.userId === user.id && interest.jobId === job.id,
              ),
          )
          .sort(
            (first, second) =>
              calculateCompatibility(user, second).score -
              calculateCompatibility(user, first).score,
          )
          .map((job) => ({ id: job.id, job }))
      : selectedJob
        ? data.interests
            .filter(
              (interest) =>
                interest.jobId === selectedJob.id &&
                interest.action === "like" &&
                !data.companyInterests.some(
                  (decision) =>
                    decision.candidateId === interest.userId &&
                    decision.jobId === selectedJob.id,
                ),
            )
            .map((interest) => ({
              id: `${interest.userId}-${selectedJob.id}`,
              job: selectedJob,
              candidate: data.users.find(
                (candidate) => candidate.id === interest.userId,
              ),
            }))
            .filter(
              (card): card is SwipeCard & { candidate: User } =>
                card.candidate !== undefined && card.candidate.active !== false,
            )
            .sort(
              (first, second) =>
                calculateCompatibility(second.candidate, selectedJob).score -
                calculateCompatibility(first.candidate, selectedJob).score,
            )
        : [];

  const current = cards[0];

  async function decide(action: "like" | "skip") {
    if (!current || !user || pending) return;
    setPending(true);
    setError("");
    setLeaving({ id: current.id, action });
    try {
      if (user.role === "candidate") {
        await respond(current.job.id, action);
      } else if (current.candidate) {
        await respondToCandidate(current.candidate.id, current.job.id, action);
      }
      setDrag(null);
      setDragX(0);
      setLeaving(null);
    } catch (requestError) {
      setLeaving(null);
      setDrag(null);
      setDragX(0);
      setError(
        requestError instanceof Error
          ? requestError.message
          : "Não foi possível registrar sua decisão. Tente novamente.",
      );
    } finally {
      setPending(false);
    }
  }

  function onPointerDown(event: PointerEvent<HTMLElement>) {
    if (pending || event.button !== 0) return;
    event.currentTarget.setPointerCapture(event.pointerId);
    setDrag({ pointerId: event.pointerId, startX: event.clientX });
  }

  function onPointerMove(event: PointerEvent<HTMLElement>) {
    if (!drag || drag.pointerId !== event.pointerId) return;
    const distance = event.clientX - drag.startX;
    if (Math.abs(distance) > 8) event.preventDefault();
    setDragX(distance);
  }

  function onPointerUp(event: PointerEvent<HTMLElement>) {
    if (!drag || drag.pointerId !== event.pointerId) return;
    const distance = event.clientX - drag.startX;
    setDrag(null);
    if (distance >= SWIPE_THRESHOLD) {
      void decide("like");
    } else if (distance <= -SWIPE_THRESHOLD) {
      void decide("skip");
    } else {
      setDragX(0);
    }
  }

  function onPointerCancel() {
    setDrag(null);
    setDragX(0);
  }

  function onDeckKeyDown(event: KeyboardEvent<HTMLElement>) {
    if (
      event.target instanceof HTMLElement &&
      event.target.closest("input, select, textarea, button, a")
    ) {
      return;
    }
    if (event.key === "ArrowLeft") {
      event.preventDefault();
      void decide("skip");
    } else if (event.key === "ArrowRight") {
      event.preventDefault();
      void decide("like");
    }
  }

  return (
    <>
      <PageHeading
        eyebrow={user.role === "candidate" ? "SUA PRÓXIMA OPORTUNIDADE" : "NOVOS TALENTOS"}
        title={user.role === "candidate" ? "Descobrir vagas" : "Descobrir candidatos"}
        description={
          user.role === "candidate"
            ? "Deslize para demonstrar interesse ou passe para a próxima oportunidade."
            : "Avalie quem já demonstrou interesse em uma das suas vagas."
        }
      />

      {user.role === "company" && (
        <label className="discover-job-select">
          <span>Vaga</span>
          <select
            value={selectedJob?.id ?? ""}
            onChange={(event) => setSelectedJobId(event.target.value)}
            aria-label="Selecionar vaga para descobrir candidatos"
            disabled={!companyJobs.length}
          >
            {companyJobs.map((job) => (
              <option value={job.id} key={job.id}>
                {job.title}
              </option>
            ))}
          </select>
        </label>
      )}

      {error && (
        <div className="form-error page-error" role="alert">
          {error}
        </div>
      )}

      {!cards.length ? (
        <div className="empty-state discover-empty">
          <span>
            {user.role === "candidate" ? (
              <Sparkles size={22} />
            ) : (
              <UserRound size={22} />
            )}
          </span>
          <h3>
            {user.role === "company" && !companyJobs.length
              ? "Publique uma vaga para começar"
              : user.role === "candidate"
                ? "Você viu todas as oportunidades por enquanto"
                : "Não há novos candidatos para esta vaga"}
          </h3>
          <p>
            {user.role === "company" && !companyJobs.length
              ? "Depois, você poderá avaliar os profissionais interessados."
              : "Novas oportunidades e interesses aparecerão aqui."}
          </p>
          {user.role === "company" && !companyJobs.length && (
            <Link className="btn btn-primary" to="/jobs">
              <BriefcaseBusiness size={16} /> Gerenciar vagas
            </Link>
          )}
          {user.role === "candidate" && (
            <Link className="btn btn-secondary" to="/opportunities">
              Ver lista de oportunidades
            </Link>
          )}
        </div>
      ) : (
        <section
          className="discover-panel"
          aria-label="Fila de descoberta"
          tabIndex={0}
          onKeyDown={onDeckKeyDown}
        >
          <div className="discover-progress">
            <span>
              {cards.length} {cards.length === 1 ? "perfil" : "perfis"} na fila
            </span>
            <span>Use ← para passar e → para curtir</span>
          </div>
          <div className="swipe-deck">
            {cards.slice(0, 3).reverse().map((card, index) => {
              const isTop = index === cards.slice(0, 3).length - 1;
              const offset = cards.slice(0, 3).length - 1 - index;
              const compatibility = card.candidate
                ? calculateCompatibility(card.candidate, card.job).score
                : calculateCompatibility(user, card.job).score;
              const isLeaving = leaving?.id === card.id;
              const translation = isLeaving
                ? leaving.action === "like"
                  ? "translateX(125%) rotate(16deg)"
                  : "translateX(-125%) rotate(-16deg)"
                : isTop && drag
                  ? `translateX(${dragX}px) rotate(${dragX * 0.045}deg)`
                  : undefined;
              const opacity = isTop && drag
                ? Math.min(Math.abs(dragX) / SWIPE_THRESHOLD, 1)
                : 0;
              return (
                <article
                  className={`swipe-card ${isTop ? "swipe-card-top" : ""} ${isLeaving ? "swipe-card-leaving" : ""}`}
                  key={card.id}
                  style={{
                    zIndex: index + 1,
                    transform: translation,
                    "--card-offset": offset,
                    transition: isTop && drag ? "none" : undefined,
                  } as React.CSSProperties}
                  onPointerDown={isTop ? onPointerDown : undefined}
                  onPointerMove={isTop ? onPointerMove : undefined}
                  onPointerUp={isTop ? onPointerUp : undefined}
                  onPointerCancel={isTop ? onPointerCancel : undefined}
                  aria-label={
                    card.candidate
                      ? `${card.candidate.name}, ${card.job.title}`
                      : `${card.job.title}, ${card.job.company}`
                  }
                >
                  <div
                    className="swipe-indicator swipe-indicator-like"
                    style={{ opacity: dragX > 0 ? opacity : 0 }}
                    aria-hidden="true"
                  >
                    <Heart size={20} /> CURTIR
                  </div>
                  <div
                    className="swipe-indicator swipe-indicator-pass"
                    style={{ opacity: dragX < 0 ? opacity : 0 }}
                    aria-hidden="true"
                  >
                    <X size={20} /> PASSAR
                  </div>
                  {card.candidate ? (
                    <div className="swipe-card-content">
                      <div className="swipe-card-avatar">
                        {card.candidate.name
                          .split(" ")
                          .map((part) => part[0])
                          .slice(0, 2)
                          .join("")}
                      </div>
                      <span className="eyebrow">PROFISSIONAL INTERESSADO</span>
                      <h2>{card.candidate.name}</h2>
                      <p className="swipe-card-subtitle">
                        {card.candidate.title || "Profissional"}
                      </p>
                      <div className="swipe-card-meta">
                        <span>
                          <MapPin size={15} />
                          {card.candidate.location || "Local não informado"}
                        </span>
                        <span>
                          <BriefcaseBusiness size={15} />
                          {card.job.title}
                        </span>
                      </div>
                      <p className="swipe-card-bio">
                        {card.candidate.bio ||
                          "Este profissional ainda não adicionou um resumo."}
                      </p>
                      <div className="job-tags">
                        {(card.candidate.skills ?? []).slice(0, 6).map((skill) => (
                          <Tag key={skill}>{skill}</Tag>
                        ))}
                      </div>
                    </div>
                  ) : (
                    <div className="swipe-card-content">
                      <span className="swipe-company-avatar">
                        {card.job.company.slice(0, 1)}
                      </span>
                      <span className="eyebrow">{card.job.company}</span>
                      <h2>{card.job.title}</h2>
                      <p className="swipe-card-subtitle">
                        {card.job.area} · {card.job.level}
                      </p>
                      <div className="swipe-card-meta">
                        <span>
                          <MapPin size={15} />
                          {card.job.location}
                        </span>
                        <span>
                          <BriefcaseBusiness size={15} />
                          {card.job.mode}
                        </span>
                      </div>
                      {!card.job.salaryConfidential && (
                        <p className="swipe-card-salary">
                          {card.job.salaryMin !== undefined &&
                          card.job.salaryMax !== undefined
                            ? `${formatBRL(card.job.salaryMin)} – ${formatBRL(card.job.salaryMax)}`
                            : card.job.salary || "Faixa salarial não informada"}
                        </p>
                      )}
                      <p className="swipe-card-bio">{card.job.description}</p>
                      <div className="job-tags">
                        {card.job.requirements
                          .split(/[,;\n]/)
                          .map((item) => item.trim())
                          .filter(Boolean)
                          .slice(0, 6)
                          .map((skill) => (
                            <Tag key={skill}>{skill}</Tag>
                          ))}
                      </div>
                    </div>
                  )}
                  <div className="swipe-card-score">
                    <Sparkles size={15} />
                    {compatibility}% compatível
                  </div>
                </article>
              );
            })}
          </div>
          <div className="swipe-actions">
            <Button
              variant="secondary"
              className="swipe-action-pass"
              aria-label="Passar este perfil (seta para esquerda)"
              onClick={() => void decide("skip")}
              disabled={pending}
            >
              <X size={21} />
              {pending && leaving?.action === "skip" ? "Registrando..." : "Passar"}
            </Button>
            <Button
              className="swipe-action-like"
              aria-label="Demonstrar interesse (seta para direita)"
              onClick={() => void decide("like")}
              disabled={pending}
            >
              <Heart size={19} fill="currentColor" />
              {pending && leaving?.action === "like"
                ? "Registrando..."
                : "Tenho interesse"}
            </Button>
          </div>
          <p className="swipe-hint">
            Arraste o card ou use os botões. Matches exigem interesse mútuo e
            compatibilidade mínima de 50%.
          </p>
        </section>
      )}
    </>
  );
}
