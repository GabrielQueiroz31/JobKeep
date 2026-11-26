import { Component, type ErrorInfo, type ReactNode } from "react";
import { Link } from "react-router-dom";

interface Props {
  children: ReactNode;
}

interface State {
  error: Error | null;
}

export class AppErrorBoundary extends Component<Props, State> {
  state: State = { error: null };

  static getDerivedStateFromError(error: Error): State {
    return { error };
  }

  componentDidCatch(error: Error, info: ErrorInfo) {
    console.error("Erro ao renderizar o JobKeep:", error, info.componentStack);
  }

  render() {
    if (this.state.error) {
      return (
        <main className="fatal-error-page">
          <section className="card fatal-error-card" role="alert">
            <span className="eyebrow">JOBKEEP</span>
            <h1>Não foi possível abrir esta página.</h1>
            <p>
              Ocorreu um erro ao carregar sua conta. Volte ao login e tente
              novamente. Se o problema continuar, abra o Console do navegador
              para ver o erro técnico.
            </p>
            <details open>
              <summary>Detalhes do erro</summary>
              <pre>
                {this.state.error.message}
                {this.state.error.stack
                  ? `\n\n${this.state.error.stack}`
                  : ""}
              </pre>
            </details>
            <Link className="btn btn-primary" to="/login">
              Voltar ao login
            </Link>
          </section>
        </main>
      );
    }

    return this.props.children;
  }
}
