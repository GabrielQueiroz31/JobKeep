import { Heart, MessageCircle, Sparkles, X } from "lucide-react";
import { useNavigate } from "react-router-dom";
import { calculateCompatibility } from "../services/compatibility";
import { useStore } from "../store";

export function MatchCelebration() {
  const { user, data, newMatch, clearNewMatch, markNotificationRead } = useStore();
  const navigate = useNavigate();
  if (!newMatch || !user) return null;
  const activeMatch = newMatch;
  const activeUser = user;

  const candidate = data.users.find((person) => person.id === activeMatch.candidateId);
  const job = data.jobs.find((item) => item.id === activeMatch.jobId);
  const companyName = job?.company ?? "Empresa";
  const counterpart = activeUser.role === "candidate"
    ? companyName
    : candidate?.name ?? "Novo talento";
  const score = candidate && job
    ? calculateCompatibility(candidate, job, data.semanticAssessments.find((item) => item.candidateId === candidate.id && item.jobId === job.id)).score
    : activeUser.role === "candidate" && job
      ? calculateCompatibility(activeUser, job, data.semanticAssessments.find((item) => item.candidateId === activeUser.id && item.jobId === job.id)).score
      : 0;

  function acknowledgeMatch() {
    const notificationId = activeMatch.notificationId ?? data.notifications.find(
      (item) => item.type === "match" && item.matchId === activeMatch.id && !item.read,
    )?.id;
    clearNewMatch();
    if (notificationId) void markNotificationRead(notificationId).catch(() => undefined);
  }

  function openChat() {
    const matchId = activeMatch.id;
    acknowledgeMatch();
    navigate(`/chat/${matchId}`);
  }

  function continueExploring() {
    const destination = activeUser.role === "company" ? "/interested" : "/opportunities";
    const state = activeUser.role === "company" ? { jobId: activeMatch.jobId } : undefined;
    acknowledgeMatch();
    navigate(destination, { state });
  }

  return (
    <div className="match-celebration-backdrop" role="presentation">
      <section className="match-celebration" role="dialog" aria-modal="true" aria-labelledby="match-title">
        <button className="match-close" onClick={continueExploring} aria-label="Fechar">
          <X size={18} />
        </button>
        <div className="match-burst" aria-hidden="true">
          <span className="match-orbit match-orbit-one" />
          <span className="match-orbit match-orbit-two" />
          <span className="match-heart"><Heart size={38} fill="currentColor" /></span>
          <Sparkles className="match-spark match-spark-one" size={20} />
          <Sparkles className="match-spark match-spark-two" size={15} />
        </div>
        <span className="eyebrow">CONEXÃO CONFIRMADA</span>
        <h2 id="match-title">É um Match!</h2>
        <p>Você e <b>{counterpart}</b> demonstraram interesse para <b>{job?.title ?? "esta oportunidade"}</b>.</p>
        <div className="match-score-pill">{score}% de compatibilidade</div>
        <div className="match-dialog-actions">
          <button className="btn btn-primary" onClick={openChat}>
            <MessageCircle size={17} /> Enviar mensagem
          </button>
          <button className="btn btn-secondary" onClick={continueExploring}>
            Continuar explorando
          </button>
        </div>
      </section>
    </div>
  );
}
