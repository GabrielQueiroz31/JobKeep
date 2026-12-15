CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('candidate', 'company', 'admin')),
  title TEXT,
  location TEXT,
  phone TEXT,
  salary TEXT,
  salary_min INTEGER,
  salary_max INTEGER,
  work_mode TEXT,
  preferred_areas TEXT[] NOT NULL DEFAULT '{}',
  bio TEXT,
  skills TEXT[] NOT NULL DEFAULT '{}',
  experience TEXT,
  education TEXT,
  experience_items JSONB NOT NULL DEFAULT '[]',
  education_items JSONB NOT NULL DEFAULT '[]',
  projects JSONB NOT NULL DEFAULT '[]',
  certifications TEXT[] NOT NULL DEFAULT '{}',
  resume_name TEXT,
  resume_mime_type TEXT,
  resume_size INTEGER,
  resume_data_url TEXT,
  profile_photo_url TEXT,
  company_name TEXT,
  website TEXT,
  industry TEXT,
  company_size TEXT,
  company_logo_url TEXT,
  company_banner_color TEXT NOT NULL DEFAULT '#4f46e5',
  company_font_family TEXT NOT NULL DEFAULT 'Arial, sans-serif',
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE users ADD COLUMN IF NOT EXISTS preferred_areas TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE users ADD COLUMN IF NOT EXISTS company_logo_url TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS company_banner_color TEXT NOT NULL DEFAULT '#4f46e5';
ALTER TABLE users ADD COLUMN IF NOT EXISTS company_font_family TEXT NOT NULL DEFAULT 'Arial, sans-serif';
ALTER TABLE users ADD COLUMN IF NOT EXISTS salary_min INTEGER;
ALTER TABLE users ADD COLUMN IF NOT EXISTS salary_max INTEGER;
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_salary_range_check;
ALTER TABLE users ADD CONSTRAINT users_salary_range_check CHECK (
  (salary_min IS NULL AND salary_max IS NULL) OR
  (salary_min IS NOT NULL AND salary_max IS NOT NULL AND salary_min >= 0 AND salary_max >= salary_min)
);
ALTER TABLE users ADD COLUMN IF NOT EXISTS experience_items JSONB NOT NULL DEFAULT '[]';
ALTER TABLE users ADD COLUMN IF NOT EXISTS education_items JSONB NOT NULL DEFAULT '[]';
ALTER TABLE users ADD COLUMN IF NOT EXISTS projects JSONB NOT NULL DEFAULT '[]';
ALTER TABLE users ADD COLUMN IF NOT EXISTS certifications TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE users ADD COLUMN IF NOT EXISTS resume_name TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS resume_mime_type TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS resume_size INTEGER;
ALTER TABLE users ADD COLUMN IF NOT EXISTS resume_data_url TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS profile_photo_url TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS active BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE users ADD CONSTRAINT users_role_check CHECK (role IN ('candidate', 'company', 'admin'));

CREATE TABLE IF NOT EXISTS jobs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  area TEXT NOT NULL,
  location TEXT NOT NULL,
  mode TEXT NOT NULL CHECK (mode IN ('Remoto', 'Híbrido', 'Presencial')),
  level TEXT NOT NULL,
  salary TEXT NOT NULL DEFAULT '',
  salary_min INTEGER,
  salary_max INTEGER,
  salary_confidential BOOLEAN NOT NULL DEFAULT FALSE,
  education TEXT,
  experience_years INTEGER,
  description TEXT NOT NULL,
  requirements TEXT NOT NULL,
  logo_url TEXT,
  banner_url TEXT,
  banner_color TEXT NOT NULL DEFAULT '#4f46e5',
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE jobs ADD COLUMN IF NOT EXISTS salary_min INTEGER;
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS salary_max INTEGER;
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS salary_confidential BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE jobs DROP CONSTRAINT IF EXISTS jobs_salary_range_check;
ALTER TABLE jobs ADD CONSTRAINT jobs_salary_range_check CHECK (
  (salary_min IS NULL AND salary_max IS NULL) OR
  (salary_min IS NOT NULL AND salary_max IS NOT NULL AND salary_min >= 0 AND salary_max >= salary_min)
);
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS education TEXT;
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS experience_years INTEGER;
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS active BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS logo_url TEXT;
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS banner_url TEXT;
ALTER TABLE jobs ADD COLUMN IF NOT EXISTS banner_color TEXT NOT NULL DEFAULT '#4f46e5';

CREATE TABLE IF NOT EXISTS interests (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  action TEXT NOT NULL CHECK (action IN ('like', 'skip')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, job_id)
);

CREATE TABLE IF NOT EXISTS saved_jobs (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, job_id)
);

CREATE TABLE IF NOT EXISTS company_interests (
  company_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  candidate_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  action TEXT NOT NULL CHECK (action IN ('like', 'skip')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (company_id, candidate_id, job_id)
);

CREATE TABLE IF NOT EXISTS applications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  candidate_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'Enviada'
    CHECK (status IN ('Enviada', 'Em análise', 'Em andamento', 'Aprovada', 'Rejeitada')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (candidate_id, job_id)
);

CREATE TABLE IF NOT EXISTS matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  candidate_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  company_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (candidate_id, job_id)
);

CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('match', 'message', 'application', 'job', 'system')),
  match_id UUID REFERENCES matches(id) ON DELETE CASCADE,
  read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE notifications ADD COLUMN IF NOT EXISTS match_id UUID REFERENCES matches(id) ON DELETE CASCADE;

CREATE TABLE IF NOT EXISTS compatibility_assessments (
  candidate_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  content_hash TEXT NOT NULL,
  matched_skills JSONB NOT NULL DEFAULT '[]',
  experience_relevance INTEGER NOT NULL DEFAULT 50 CHECK (experience_relevance BETWEEN 0 AND 100),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (candidate_id, job_id)
);

CREATE INDEX IF NOT EXISTS jobs_company_id_idx ON jobs(company_id);
CREATE INDEX IF NOT EXISTS jobs_active_created_idx ON jobs(active, created_at DESC);
CREATE INDEX IF NOT EXISTS interests_job_id_idx ON interests(job_id);
CREATE INDEX IF NOT EXISTS applications_job_id_idx ON applications(job_id);
CREATE INDEX IF NOT EXISTS matches_company_id_idx ON matches(company_id);
CREATE INDEX IF NOT EXISTS messages_match_created_idx ON messages(match_id, created_at);
CREATE INDEX IF NOT EXISTS notifications_user_created_idx ON notifications(user_id, created_at DESC);
