import React from "react";
import ReactDOM from "react-dom/client";
import { BrowserRouter, Navigate, Route, Routes } from "react-router-dom";
import { StoreProvider, useStore } from "./store";
import { AppLayout } from "./components/Layout";
import { LoginPage, RecoverPasswordPage, RegisterPage } from "./pages/Auth";
import {
  CandidateHome,
  JobDetailPage,
  OpportunitiesPage,
} from "./pages/Candidate";
import { DiscoverPage } from "./pages/Discover";
import { CompanyHome, CompanyJobsPage } from "./pages/Company";
import { ProfilePage } from "./pages/Profile";
import { AppErrorBoundary } from "./components/AppErrorBoundary";
import {
  AdminPage,
  ApplicationsPage,
  CandidateDetailsPage,
  ChatPage,
  InterestedCandidatesPage,
  MatchesPage,
  NotificationsPage,
  SettingsPage,
} from "./pages/Activities";
import "./styles.css";
function Protected({
  children,
  role,
}: {
  children: React.ReactNode;
  role?: "candidate" | "company" | "admin";
}) {
  const { user, initializing } = useStore();
  if (initializing) return null;
  if (!user) return <Navigate to="/login" replace />;
  if (role && user.role !== role) return <Navigate to="/" replace />;
  return <>{children}</>;
}
function Home() {
  const { user } = useStore();
  if (user?.role === "company") return <CompanyHome />;
  if (user?.role === "admin") return <AdminPage />;
  return <CandidateHome />;
}
function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/register" element={<RegisterPage />} />
      <Route path="/recover" element={<RecoverPasswordPage />} />
      <Route
        element={
          <Protected>
            <AppLayout />
          </Protected>
        }
      >
        <Route path="/" element={<Home />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route
          path="/discover"
          element={
            <Protected role="candidate">
              <DiscoverPage />
            </Protected>
          }
        />
        <Route
          path="/discover/candidates"
          element={
            <Protected role="company">
              <DiscoverPage />
            </Protected>
          }
        />
        <Route path="/job/:jobId" element={<JobDetailPage />} />
        <Route path="/settings" element={<SettingsPage />} />
        <Route path="/matches" element={<MatchesPage />} />
        <Route path="/chat/:matchId" element={<ChatPage />} />
        <Route path="/notifications" element={<NotificationsPage />} />
        <Route
          path="/opportunities"
          element={
            <Protected role="candidate">
              <OpportunitiesPage />
            </Protected>
          }
        />
        <Route
          path="/opportunities/:jobId"
          element={
            <Protected role="candidate">
              <JobDetailPage />
            </Protected>
          }
        />
        <Route
          path="/applications"
          element={
            <Protected role="candidate">
              <ApplicationsPage />
            </Protected>
          }
        />
        <Route
          path="/jobs"
          element={
            <Protected role="company">
              <CompanyJobsPage />
            </Protected>
          }
        />
        <Route
          path="/interested"
          element={
            <Protected role="company">
              <InterestedCandidatesPage />
            </Protected>
          }
        />
        <Route
          path="/candidates/:candidateId"
          element={
            <Protected role="company">
              <CandidateDetailsPage />
            </Protected>
          }
        />
        <Route
          path="/admin"
          element={
            <Protected role="admin">
              <AdminPage />
            </Protected>
          }
        />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}
ReactDOM.createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <StoreProvider>
      <BrowserRouter>
        <AppErrorBoundary>
          <App />
        </AppErrorBoundary>
      </BrowserRouter>
    </StoreProvider>
  </React.StrictMode>,
);
