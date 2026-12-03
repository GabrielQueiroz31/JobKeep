import { useRef, useState, type FormEvent, type ReactNode } from "react";
import {
  ArrowLeft,
  ArrowRight,
  BriefcaseBusiness,
  Check,
  Eye,
  EyeOff,
  Sparkles,
  UserRound,
} from "lucide-react";
import { Link, Navigate, useNavigate } from "react-router-dom";
import { Brand } from "../components/Layout";
import { Button, Field } from "../components/UI";
import { useStore } from "../store";
import { apiRequest } from "../api";
import type { Role } from "../types";
function AuthShell({
  children,
  variant = "login",
}: {
  children: ReactNode;
  variant?: "login" | "register";
}) {
  return (
    <div className="auth-layout">
      <section className="auth-form-side">
        <div className="auth-logo">
          <Brand />
        </div>
        <div className="auth-form-wrap">{children}</div>
        <p className="auth-footer">
          © 2025 JobKeep · Conectando pessoas e oportunidades.
        </p>
      </section>
      <aside className="auth-visual">
        <div className="auth-visual-glow" />
        <div className="auth-visual-content">
          <span className="auth-orb">
            <Sparkles size={22} />
          </span>
          <h2>
            {variant === "login" ? (
              <>
                Encontre o lugar onde
                <br />
                seu talento <em>faz diferença.</em>
              </>
            ) : (
              <>
                Sua próxima história
                <br />
                começa com uma <em>conexão.</em>
              </>
            )}
          </h2>
          <p>
            Uma carreira que combina com você começa com uma oportunidade certa.
          </p>
          <div className="testimonial-card">
            <div className="testimonial-top">
              <span className="testimonial-stars">★★★★★</span>
              <span className="testimonial-label">HISTÓRIA REAL</span>
            </div>
            <p>
              “Em duas semanas encontrei uma vaga com a minha cara. O JobKeep
              entendeu o que eu estava buscando.”
            </p>
            <div className="testimonial-user">
              <span className="testimonial-avatar">MC</span>
              <span>
                <b>Mariana Costa</b>
                <small>Product Designer · São Paulo</small>
              </span>
            </div>
          </div>
        </div>
        <div className="auth-visual-foot">
          <Brand light />
          <span>Talento encontra oportunidade.</span>
        </div>
      </aside>
    </div>
  );
}
export function LoginPage() {
  const { user, login } = useStore();
  const go = useNavigate();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [show, setShow] = useState(false);
  const [error, setError] = useState("");
  const [submitting, setSubmitting] = useState(false);
  if (user) return <Navigate to="/" replace />;
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (submitting) return;
    setSubmitting(true);
    setError("");
    try {
      const issue = await login(email.trim(), password);
      if (issue) setError(issue);
      else go("/", { replace: true });
    } catch (loginError) {
      setError(
        loginError instanceof Error
          ? loginError.message
          : "Não foi possível entrar. Tente novamente.",
      );
    } finally {
      setSubmitting(false);
    }
  }
  return (
    <AuthShell>
      <div className="auth-heading">
        <span className="eyebrow">BEM-VINDO DE VOLTA</span>
        <h1>
          Que bom ter você
          <br />
          por aqui<span className="period">.</span>
        </h1>
        <p>Acesse sua conta e continue de onde parou.</p>
      </div>
      <form onSubmit={submit} className="auth-form">
        {error && <div className="form-error">{error}</div>}
        <Field
          label="E-mail"
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          placeholder="voce@email.com"
          required
          autoComplete="email"
        />
        <label className="field">
          <span>Senha</span>
          <div className="password-input">
            <input
              type={show ? "text" : "password"}
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="Sua senha"
              required
              autoComplete="current-password"
            />
            <button
              type="button"
              onClick={() => setShow(!show)}
              aria-label={show ? "Ocultar senha" : "Mostrar senha"}
            >
              {show ? <EyeOff size={18} /> : <Eye size={18} />}
            </button>
          </div>
        </label>
        <Button type="submit" className="auth-submit" disabled={submitting}>
          {submitting ? "Entrando..." : "Entrar na minha conta"} <ArrowRight size={17} />
        </Button>
      </form>
      <div className="forgot-link">
        <Link to="/recover">Esqueceu sua senha?</Link>
      </div>
      <div className="auth-switch">
        Ainda não tem conta?{" "}
        <Link to="/register">
          Criar uma conta <ArrowRight size={14} />
        </Link>
      </div>
    </AuthShell>
  );
}

export function RecoverPasswordPage() {
  const [email, setEmail] = useState("");
  const [newPassword, setNewPassword] = useState("");
  const [error, setError] = useState("");
  const [done, setDone] = useState(false);

  async function submit(event: FormEvent) {
    event.preventDefault();
    setError("");
    try {
      await apiRequest("/auth/recover", {
        method: "POST",
        body: JSON.stringify({ email, newPassword }),
      });
      setDone(true);
    } catch (requestError) {
      setError(
        requestError instanceof Error
          ? requestError.message
          : "Não foi possível redefinir a senha.",
      );
    }
  }

  return (
    <AuthShell>
      <Link className="back-link" to="/login">
        <ArrowLeft size={16} /> Voltar ao login
      </Link>
      <div className="auth-heading">
        <span className="eyebrow">ACESSO À CONTA</span>
        <h1>Recuperar senha</h1>
        <p>Simulação local de redefinição. Nenhum e-mail será enviado.</p>
      </div>
      {done ? (
        <div className="success-panel">
          <b>Solicitação processada.</b>
          <p>
            Se o e-mail estiver cadastrado, a nova senha foi aplicada. Faça
            login para continuar.
          </p>
          <Link className="text-link" to="/login">
            Ir para o login <ArrowRight size={15} />
          </Link>
        </div>
      ) : (
        <form className="auth-form" onSubmit={submit}>
          {error && <div className="form-error">{error}</div>}
          <Field
            label="E-mail da conta"
            type="email"
            value={email}
            onChange={(event) => setEmail(event.target.value)}
            required
          />
          <Field
            label="Nova senha"
            type="password"
            minLength={6}
            value={newPassword}
            onChange={(event) => setNewPassword(event.target.value)}
            required
          />
          <Button type="submit" className="auth-submit">
            Redefinir senha <ArrowRight size={17} />
          </Button>
        </form>
      )}
    </AuthShell>
  );
}
export function RegisterPage() {
  const { user, register } = useStore();
  const go = useNavigate();
  const [step, setStep] = useState(1);
  const [role, setRole] = useState<Role | null>(null);
  const [form, setForm] = useState({
    name: "",
    email: "",
    password: "",
    companyName: "",
  });
  const [error, setError] = useState("");
  const [show, setShow] = useState(false);
  const [creatingAccount, setCreatingAccount] = useState(false);
  const submissionLock = useRef(false);
  if (user && !creatingAccount) return <Navigate to="/" replace />;
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (step === 1) {
      if (!role) {
        setError("Escolha como deseja usar o JobKeep.");
        return;
      }
      setError("");
      setStep(2);
      return;
    }
    if (!role) return;
    if (submissionLock.current) return;
    submissionLock.current = true;
    const base = {
      id: crypto.randomUUID(),
      name: form.name,
      email: form.email,
      password: form.password,
      role,
    };
    setCreatingAccount(true);
    setError("");
    try {
      const issue = await register(
        role === "company"
          ? { ...base, companyName: form.companyName || form.name }
          : base,
      );
      if (issue) {
        setError(issue);
        setCreatingAccount(false);
        submissionLock.current = false;
      } else {
        go("/profile", { state: { onboarding: true } });
      }
    } catch (requestError) {
      setError(requestError instanceof Error ? requestError.message : "NÃ£o foi possÃ­vel criar a conta. Tente novamente.");
      setCreatingAccount(false);
      submissionLock.current = false;
    }
  }
  return (
    <AuthShell variant="register">
      <Link className="back-link" to="/login">
        <ArrowLeft size={16} /> Voltar ao login
      </Link>
      <div className="auth-heading register-heading">
        <span className="eyebrow">PASSO {step} DE 2</span>
        <h1>{step === 1 ? "Vamos começar." : "Crie seu acesso."}</h1>
        <p>
          {step === 1
            ? "Primeiro, conte como você vai usar o JobKeep."
            : "Só mais alguns dados para criar sua conta."}
        </p>
      </div>
      <div className="progress-line">
        <span style={{ width: step === 1 ? "50%" : "100%" }} />
      </div>
      <form onSubmit={submit} className="auth-form">
        {error && <div className="form-error">{error}</div>}
        {step === 1 ? (
          <>
            <span className="choice-label">Quero entrar como</span>
            <div className="role-grid">
              <button
                type="button"
                className={`role-card ${role === "candidate" ? "role-selected" : ""}`}
                onClick={() => {
                  setRole("candidate");
                  setError("");
                }}
              >
                <span className="role-icon candidate-icon">
                  <UserRound size={21} />
                </span>
                <b>Profissional</b>
                <small>Estou buscando uma oportunidade.</small>
                <span className="role-check">
                  {role === "candidate" && <Check size={14} />}
                </span>
              </button>
              <button
                type="button"
                className={`role-card ${role === "company" ? "role-selected" : ""}`}
                onClick={() => {
                  setRole("company");
                  setError("");
                }}
              >
                <span className="role-icon company-icon">
                  <BriefcaseBusiness size={21} />
                </span>
                <b>Empresa</b>
                <small>Quero encontrar novos talentos.</small>
                <span className="role-check">
                  {role === "company" && <Check size={14} />}
                </span>
              </button>
            </div>
            <Button type="submit" className="auth-submit">
              Continuar <ArrowRight size={17} />
            </Button>
          </>
        ) : (
          <>
            <Field
              label="Seu nome"
              value={form.name}
              onChange={(e) => setForm({ ...form, name: e.target.value })}
              placeholder="Como podemos te chamar?"
              required
              autoComplete="name"
            />
            {role === "company" && (
              <Field
                label="Nome da empresa"
                value={form.companyName}
                onChange={(e) =>
                  setForm({ ...form, companyName: e.target.value })
                }
                placeholder="Nome da empresa"
                required
              />
            )}
            <Field
              label="E-mail"
              type="email"
              value={form.email}
              onChange={(e) => setForm({ ...form, email: e.target.value })}
              placeholder="voce@email.com"
              required
              autoComplete="email"
            />
            <label className="field">
              <span>
                Senha <small>(mínimo 6 caracteres)</small>
              </span>
              <div className="password-input">
                <input
                  type={show ? "text" : "password"}
                  minLength={6}
                  value={form.password}
                  onChange={(e) =>
                    setForm({ ...form, password: e.target.value })
                  }
                  placeholder="Crie uma senha"
                  required
                  autoComplete="new-password"
                />
                <button
                  type="button"
                  onClick={() => setShow(!show)}
                  aria-label="Alternar visibilidade da senha"
                >
                  {show ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </label>
            <div className="register-actions">
              <Button
                type="button"
                variant="secondary"
                onClick={() => {
                  setStep(1);
                  setError("");
                }}
              >
                <ArrowLeft size={16} /> Voltar
              </Button>
              <Button type="submit" disabled={creatingAccount}>
                {creatingAccount ? "Criando conta…" : <>Criar conta <ArrowRight size={17} /></>}
              </Button>
            </div>
          </>
        )}
      </form>
      <div className="auth-switch">
        Já tem uma conta?{" "}
        <Link to="/login">
          Entrar <ArrowRight size={14} />
        </Link>
      </div>
    </AuthShell>
  );
}
