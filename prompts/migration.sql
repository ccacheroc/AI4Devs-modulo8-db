BEGIN;

-- 1) ENUM types (domain-restricted values as per spec)
-- Note: using Postgres enums ensures DB-level domain integrity
CREATE TYPE application_status AS ENUM (
  'applied','under_review','interviewed','offered','hired','rejected','withdrawn'
);
CREATE TYPE position_status AS ENUM (
  'draft','open','paused','filled','closed','archived'
);
CREATE TYPE employment_type AS ENUM (
  'full_time','part_time','contract','internship','temporary','freelance'
);
CREATE TYPE interview_result AS ENUM (
  'pending','passed','failed','no_show','canceled'
);

-- 2) Tables (columns only). FK constraints added later with ALTER TABLE
-- company
CREATE TABLE company (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name              text NOT NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL
);

-- employee
CREATE TABLE employee (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  company_id        integer NOT NULL,
  name              text NOT NULL,
  email             text NOT NULL,
  role              text NOT NULL,
  is_active         boolean NOT NULL DEFAULT true,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL
);

-- interview_flow
CREATE TABLE interview_flow (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  description       text NOT NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL
);

-- interview_type
CREATE TABLE interview_type (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name              text NOT NULL,
  description       text NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL
);

-- interview_step
CREATE TABLE interview_step (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  interview_flow_id integer NOT NULL,
  interview_type_id integer NOT NULL,
  name              text NOT NULL,
  order_index       integer NOT NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL
);

-- position
CREATE TABLE position (
  id                  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  company_id          integer NOT NULL,
  interview_flow_id   integer NOT NULL,
  title               text NOT NULL,
  description         text NULL,
  status              position_status NOT NULL,
  is_visible          boolean NOT NULL DEFAULT true,
  location            text NULL,
  job_description     text NULL,
  requirements        text NULL,
  responsibilities    text NULL,
  salary_min          numeric(12,2) NULL,
  salary_max          numeric(12,2) NULL,
  employment_type     employment_type NULL,
  benefits            text NULL,
  company_description text NULL,
  application_deadline timestamptz NULL,
  contact_info        text NULL,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  deleted_at          timestamptz NULL,
  -- checks to be enforced now
  CONSTRAINT chk_salary_non_negative CHECK (salary_min IS NULL OR salary_min >= 0),
  CONSTRAINT chk_salary_order CHECK (salary_max IS NULL OR salary_min IS NULL OR salary_max >= salary_min)
);

-- candidate
CREATE TABLE candidate (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  first_name        text NOT NULL,
  last_name         text NOT NULL,
  email             text NOT NULL,
  phone             text NOT NULL,
  address           text NOT NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL
);

-- application
CREATE TABLE application (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  position_id       integer NOT NULL,
  candidate_id      integer NOT NULL,
  application_date  timestamptz NOT NULL,
  status            application_status NOT NULL,
  notes             text NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL
);

-- interview
CREATE TABLE interview (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  application_id    integer NOT NULL,
  interview_step_id integer NOT NULL,
  employee_id       integer NOT NULL,
  interview_date    timestamptz NOT NULL,
  result            interview_result NOT NULL DEFAULT 'pending',
  score             integer NULL,
  notes             text NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz NULL,
  CONSTRAINT chk_score_range CHECK (score IS NULL OR (score >= 0 AND score <= 100))
);

-- 3) UNIQUE constraints per spec (added now)
ALTER TABLE company ADD CONSTRAINT company_name_uq UNIQUE (name);

-- employee unique per company
ALTER TABLE employee ADD CONSTRAINT employee_company_email_uq UNIQUE (company_id, email);

-- interview_type unique name
ALTER TABLE interview_type ADD CONSTRAINT interview_type_name_uq UNIQUE (name);

-- interview_step unique order per flow
ALTER TABLE interview_step ADD CONSTRAINT interview_step_flow_order_uq UNIQUE (interview_flow_id, order_index);

-- optional: unique name within flow (uncomment if desired)
-- ALTER TABLE interview_step ADD CONSTRAINT interview_step_flow_name_uq UNIQUE (interview_flow_id, name);

-- candidate unique email global
ALTER TABLE candidate ADD CONSTRAINT candidate_email_uq UNIQUE (email);

-- application: single application per candidate-position
ALTER TABLE application ADD CONSTRAINT application_position_candidate_uq UNIQUE (position_id, candidate_id);

-- interview: one interview per application per step (attempt_number not present)
ALTER TABLE interview ADD CONSTRAINT interview_application_step_uq UNIQUE (application_id, interview_step_id);

-- 4) Add FOREIGN KEY constraints with ON DELETE policies (in separate ALTERs for clarity)
-- employee.company_id -> company.id ON DELETE CASCADE
ALTER TABLE employee
  ADD CONSTRAINT fk_employee_company FOREIGN KEY (company_id) REFERENCES company(id) ON DELETE CASCADE;

-- interview_flow: no FK needed

-- interview_type: no FK needed

-- interview_step.interview_flow_id -> interview_flow.id ON DELETE CASCADE
ALTER TABLE interview_step
  ADD CONSTRAINT fk_interview_step_flow FOREIGN KEY (interview_flow_id) REFERENCES interview_flow(id) ON DELETE CASCADE;

-- interview_step.interview_type_id -> interview_type.id ON DELETE RESTRICT
ALTER TABLE interview_step
  ADD CONSTRAINT fk_interview_step_type FOREIGN KEY (interview_type_id) REFERENCES interview_type(id) ON DELETE RESTRICT;

-- position.company_id -> company.id ON DELETE RESTRICT (preserve history)
ALTER TABLE position
  ADD CONSTRAINT fk_position_company FOREIGN KEY (company_id) REFERENCES company(id) ON DELETE RESTRICT;

-- position.interview_flow_id -> interview_flow.id ON DELETE RESTRICT
ALTER TABLE position
  ADD CONSTRAINT fk_position_flow FOREIGN KEY (interview_flow_id) REFERENCES interview_flow(id) ON DELETE RESTRICT;

-- application.position_id -> position.id ON DELETE CASCADE (decision in spec)
ALTER TABLE application
  ADD CONSTRAINT fk_application_position FOREIGN KEY (position_id) REFERENCES position(id) ON DELETE CASCADE;

-- application.candidate_id -> candidate.id ON DELETE RESTRICT
ALTER TABLE application
  ADD CONSTRAINT fk_application_candidate FOREIGN KEY (candidate_id) REFERENCES candidate(id) ON DELETE RESTRICT;

-- interview.application_id -> application.id ON DELETE CASCADE
ALTER TABLE interview
  ADD CONSTRAINT fk_interview_application FOREIGN KEY (application_id) REFERENCES application(id) ON DELETE CASCADE;

-- interview.interview_step_id -> interview_step.id ON DELETE RESTRICT
ALTER TABLE interview
  ADD CONSTRAINT fk_interview_step FOREIGN KEY (interview_step_id) REFERENCES interview_step(id) ON DELETE RESTRICT;

-- interview.employee_id -> employee.id ON DELETE RESTRICT
ALTER TABLE interview
  ADD CONSTRAINT fk_interview_employee FOREIGN KEY (employee_id) REFERENCES employee(id) ON DELETE RESTRICT;

-- 5) Indexes (explicit). Note: UNIQUE constraints auto-create indexes; we define additional ones here.

-- employee indexes
CREATE INDEX IF NOT EXISTS employee_company_id_idx ON employee (company_id);
-- partial index for active employees (helps queries filtering active)
CREATE INDEX IF NOT EXISTS employee_is_active_idx ON employee (company_id) WHERE is_active = true;

-- position indexes
CREATE INDEX IF NOT EXISTS position_company_id_idx ON position (company_id);
CREATE INDEX IF NOT EXISTS position_status_idx ON position (status);
CREATE INDEX IF NOT EXISTS position_visibility_idx ON position (status, is_visible);
CREATE INDEX IF NOT EXISTS position_deadline_idx ON position (application_deadline);

-- Full-text search GIN index for position text search (Spanish dictionary)
-- Decision: use spanish dictionary to improve relevance for Spanish content
CREATE INDEX IF NOT EXISTS position_search_gin ON position USING GIN (
  to_tsvector('spanish', coalesce(title,'') || ' ' || coalesce(description,'') || ' ' || coalesce(job_description,'') || ' ' || coalesce(requirements,''))
);

-- interview_step index
CREATE INDEX IF NOT EXISTS interview_step_flow_id_idx ON interview_step (interview_flow_id);

-- candidate indexes
-- UNIQUE(email) already created index; add last_name index
CREATE INDEX IF NOT EXISTS candidate_last_name_idx ON candidate (last_name);

-- application indexes
CREATE INDEX IF NOT EXISTS application_position_id_idx ON application (position_id);
CREATE INDEX IF NOT EXISTS application_candidate_id_idx ON application (candidate_id);
CREATE INDEX IF NOT EXISTS application_status_idx ON application (status);
CREATE INDEX IF NOT EXISTS application_date_idx ON application (application_date);
CREATE INDEX IF NOT EXISTS application_position_status_idx ON application (position_id, status);

-- interview indexes
CREATE INDEX IF NOT EXISTS interview_application_id_idx ON interview (application_id);
CREATE INDEX IF NOT EXISTS interview_step_id_idx ON interview (interview_step_id);
CREATE INDEX IF NOT EXISTS interview_employee_id_idx ON interview (employee_id);
CREATE INDEX IF NOT EXISTS interview_date_idx ON interview (interview_date);
CREATE INDEX IF NOT EXISTS interview_employee_date_idx ON interview (employee_id, interview_date);

-- 6) Trigger function to update updated_at on row modifications
-- Decision: prefer DB-level trigger to ensure updated_at is consistent even if multiple apps write
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Attach trigger to all business tables to keep updated_at fresh on UPDATE
DO $$
DECLARE
  tbl text;
  tables text[] := ARRAY[
    'company','employee','interview_flow','interview_type','interview_step',
    'position','candidate','application','interview'
  ];
BEGIN
  FOREACH tbl IN ARRAY tables LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_set_updated_at ON %I;', tbl);
    EXECUTE format('CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at();', tbl);
  END LOOP;
END;
$$;

COMMIT;

-- Notes / decisiones complejas:
-- 1) ON DELETE policies: se eligieron CASCADE para employee (company deletion -> employees),
--    CASCADE para position->application and application->interview to follow spec decisions.
--    Se aconseja usar soft-delete (deleted_at) en producción y evitar DELETE físico salvo en limpiezas.
-- 2) Full-text index uses Spanish dictionary to boost relevancy for Spanish content; adjust if multi-lingual.
-- 3) salary checks ensure non-negative and salary_max >= salary_min when both present.
-- 4) UNIQUE constraints for employee (company_id,email) and candidate(email) follow spec:
--    employee allows same email across different companies; candidate enforces global uniqueness.
-- 5) application unique (position_id,candidate_id) enforces una única aplicación por candidato/posición;
--    si se requiere re-aplicar, añadir campo application_cycle o eliminar esta constraint.
-- 6) updated_at is maintained by DB trigger to avoid divergence across application layers.

-- Recomendación operativa:
-- - Crear estas DDLs en una migration transaccional en staging, ejecutar backfill y limpieza de datos,
--   luego aplicar UNIQUE / NOT NULL estrictos si hay datos legacy que romperían constraints.
-- - Crear scripts idempotentes de backfill para normalizar emails (lowercase + trim) y rellenar phone/address
--   o permitir NULL temporalmente antes de imponer NOT NULL.

