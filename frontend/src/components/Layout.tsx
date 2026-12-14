import { Link, NavLink, Outlet, useNavigate } from "react-router-dom";
import {
  BriefcaseBusiness,
  Building2,
  Bell,
  ChevronDown,
  Compass,
  FileText,
  LayoutDashboard,
  LogOut,
  MessageCircle,
  Menu,
  Settings,
  Bookmark,
  Users,
  UserRound,
  X,
} from "lucide-react";
import { useState } from "react";
import { useStore } from "../store";
import { MatchCelebration } from "./MatchCelebration";
import logoDark from "../assets/jobkeep-logo.png";
import logoLight from "../assets/jobkeep-logo-light.png";

export function Brand({
  light = false,
  className = "",
}: {
  light?: boolean;
  className?: string;
}) {
  return (
    <Link to="/" aria-label="JobKeep, voltar ao início" className={`brand ${light ? "brand-light" : ""} ${className}`.trim()}>
      <img
        className="brand-logo"
        src={light ? logoLight : logoDark}
        alt="JobKeep"
      />
    </Link>
  );
}
export function AppLayout() {
  const { user, logout } = useStore();
  const go = useNavigate();
  const [open, setOpen] = useState(false);
  if (!user) return null;
  const nav =
    user.role === "candidate"
      ? [
          { to: "/", label: "Início", icon: LayoutDashboard, end: true },
          { to: "/opportunities", label: "Explorar vagas", icon: Compass },
          { to: "/saved", label: "Vagas salvas", icon: Bookmark },
          { to: "/applications", label: "Candidaturas", icon: FileText },
          { to: "/matches", label: "Matches e chat", icon: MessageCircle },
          { to: "/notifications", label: "Notificações", icon: Bell },
          { to: "/profile", label: "Meu perfil", icon: UserRound },
          { to: "/settings", label: "Configurações", icon: Settings },
        ]
      : user.role === "company"
        ? [
            { to: "/", label: "Visão geral", icon: LayoutDashboard, end: true },
            { to: "/jobs", label: "Gerenciar vagas", icon: BriefcaseBusiness },
            { to: "/interested", label: "Candidatos", icon: Users },
            { to: "/matches", label: "Matches e chat", icon: MessageCircle },
            { to: "/notifications", label: "Notificações", icon: Bell },
            { to: "/profile", label: "Perfil da empresa", icon: Building2 },
            { to: "/settings", label: "Configurações", icon: Settings },
          ]
        : [
            {
              to: "/admin",
              label: "Visão geral",
              icon: LayoutDashboard,
              end: true,
            },
            { to: "/notifications", label: "Notificações", icon: Bell },
            { to: "/settings", label: "Configurações", icon: Settings },
          ];
  function exit() {
    logout();
    go("/login");
  }
  return (
    <div className="app-shell">
      <aside className={`sidebar ${open ? "sidebar-open" : ""}`}>
        <div className="side-brand">
          <Brand />
        </div>
        <div className="side-workspace">
          <div className="workspace-icon">
            {user.role === "candidate" && user.profilePhotoUrl ? <img src={user.profilePhotoUrl} alt="" /> : user.role === "company"
              ? (user.companyName || user.name).slice(0, 1)
              : user.name.slice(0, 1)}
          </div>
          <div className="workspace-text">
            <b>
              {user.role === "company"
                ? user.companyName || user.name
                : user.name}
            </b>
            <small>
              {user.role === "candidate"
                ? "Conta de candidato"
                : user.role === "company"
                  ? "Conta de empresa"
                  : "Administração"}
            </small>
          </div>
          <ChevronDown size={15} />
        </div>
        <nav className="side-nav">
          {nav.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.end}
              onClick={() => setOpen(false)}
              className={({ isActive }) =>
                `nav-link ${isActive ? "nav-active" : ""}`
              }
            >
              <item.icon size={18} />
              {item.label}
            </NavLink>
          ))}
        </nav>
        <div className="sidebar-bottom">
          <div className="help-box">
            <span className="help-dot" />
            <b>Seu próximo passo começa aqui.</b>
            <p>Encontre uma oportunidade que combina com você.</p>
          </div>
          <button className="nav-link logout-button" onClick={exit}>
            <LogOut size={18} />
            Sair da conta
          </button>
        </div>
      </aside>
      {open && (
        <button
          className="mobile-scrim"
          onClick={() => setOpen(false)}
          aria-label="Fechar menu"
        />
      )}
      <div className="main-column">
        <header className="topbar">
          <button
            className="mobile-toggle"
            onClick={() => setOpen(!open)}
            aria-label="Abrir menu"
          >
            {open ? <X /> : <Menu />}
          </button>
          <div className="topbar-crumb">
            {user.role === "candidate"
              ? "Área do candidato"
              : user.role === "company"
                ? "Área da empresa"
                : "Área administrativa"}
          </div>
          <button className="account-pill" onClick={() => go("/profile")}>
            <span className="avatar">
              {user.profilePhotoUrl ? <img src={user.profilePhotoUrl} alt="" /> : user.name
                .split(" ")
                .map((x) => x[0])
                .slice(0, 2)
                .join("")}
            </span>
            <span className="account-name">{user.name}</span>
          </button>
        </header>
        <main className="page-content">
          <Outlet />
        </main>
      </div>
      <MatchCelebration />
    </div>
  );
}
