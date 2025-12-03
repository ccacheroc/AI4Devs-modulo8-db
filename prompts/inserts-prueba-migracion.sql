BEGIN;

-- 1) Company
INSERT INTO "company" (id, "name", "created_at", "updated_at")
VALUES
  (1, 'TechNova Solutions', '2025-01-10 09:00:00', '2025-01-10 09:00:00');

-- 2) Employees (de la misma company)
INSERT INTO "employee" (id, "company_id", "name", "email", "role", "is_active", "created_at", "updated_at")
VALUES
  (1, 1, 'Laura Martínez', 'laura.martinez@technova.com', 'HR Manager', true, '2025-01-10 09:15:00', '2025-01-10 09:15:00'),
  (2, 1, 'Carlos Ruiz',   'carlos.ruiz@technova.com',   'Engineering Manager', true, '2025-01-10 09:20:00', '2025-01-10 09:20:00');

-- 3) Interview flow
INSERT INTO "interview_flow" (id, "description", "created_at", "updated_at")
VALUES
  (1, 'Standard hiring flow for backend/data engineers', '2025-01-10 09:30:00', '2025-01-10 09:30:00');

-- 4) Interview types (catálogo)
INSERT INTO "interview_type" (id, "name", "description", "created_at", "updated_at")
VALUES
  (1, 'Phone screening', 'Short initial HR phone screening', '2025-01-10 09:35:00', '2025-01-10 09:35:00'),
  (2, 'Technical interview', 'In-depth technical interview with coding and system design questions', '2025-01-10 09:36:00', '2025-01-10 09:36:00'),
  (3, 'Culture fit interview', 'Conversation focused on values, communication style and team fit', '2025-01-10 09:37:00', '2025-01-10 09:37:00');

-- 5) Interview steps (los 3 pasos del flujo, con tipos distintos)
INSERT INTO "interview_step" (
  id,
  "interview_flow_id",
  "interview_type_id",
  "name",
  "order_index",
  "created_at",
  "updated_at"
)
VALUES
  (1, 1, 1, 'HR Phone Screen',      1, '2025-01-10 09:40:00', '2025-01-10 09:40:00'),
  (2, 1, 2, 'Technical Interview',  2, '2025-01-10 09:41:00', '2025-01-10 09:41:00'),
  (3, 1, 3, 'Culture Fit Interview',3, '2025-01-10 09:42:00', '2025-01-10 09:42:00');

-- 6) Positions (2 posiciones usando el mismo interview_flow_id = 1)
INSERT INTO "position" (
  id,
  "company_id",
  "interview_flow_id",
  "title",
  "description",
  "status",
  "is_visible",
  "location",
  "job_description",
  "requirements",
  "responsibilities",
  "salary_min",
  "salary_max",
  "employment_type",
  "benefits",
  "company_description",
  "application_deadline",
  "contact_info",
  "created_at",
  "updated_at"
)
VALUES
  (
    1,
    1,
    1,
    'Backend Engineer (Node.js)',
    'Backend engineer working on the core candidate tracking platform.',
    'open'::"PositionStatus",
    true,
    'Alicante, Spain',
    'Design, implement and maintain backend services in Node.js and PostgreSQL.',
    '3+ years of experience with Node.js, REST APIs and relational databases.',
    'Build reliable services, participate in code reviews and collaborate with product and HR.',
    35000.00,
    45000.00,
    'full_time'::"EmploymentType",
    'Private health insurance, flexible hours, hybrid work model.',
    'TechNova Solutions is a growing SaaS company focused on HR-tech.',
    '2025-02-28 23:59:59',
    'jobs@technova.com',
    '2025-01-10 10:00:00',
    '2025-01-10 10:00:00'
  ),
  (
    2,
    1,
    1,
    'Data Engineer',
    'Data engineer to build and maintain analytics pipelines for recruiting insights.',
    'open'::"PositionStatus",
    true,
    'Valencia, Spain',
    'Design and maintain data ingestion pipelines and reporting features.',
    'Experience with SQL, ETL tools and data modeling.',
    'Work with stakeholders to provide reliable analytics and dashboards.',
    38000.00,
    48000.00,
    'full_time'::"EmploymentType",
    'Training budget, remote-friendly policy.',
    'TechNova Solutions uses data to improve hiring decisions for clients.',
    '2025-03-15 23:59:59',
    'jobs@technova.com',
    '2025-01-10 10:05:00',
    '2025-01-10 10:05:00'
  );

-- 7) Candidates (emails únicos)
INSERT INTO "candidate" (id, "first_name", "last_name", "email", "phone", "address")
VALUES
  (1, 'Ana',   'López',   'ana.lopez@example.com',   '600123456', 'C/ Mayor 10, Alicante'),
  (2, 'Miguel','Sánchez', 'miguel.sanchez@example.com', '600987654', 'Av. Europa 5, Valencia');

-- 8) Applications (3 solicitudes: 1 rechazada, 2 en curso)
-- A1: Ana -> Backend (rechazada)
-- A2: Miguel -> Backend (en revisión)
-- A3: Miguel -> Data Engineer (ya entrevistado)
INSERT INTO "application" (
  id,
  "position_id",
  "candidate_id",
  "application_date",
  "status",
  "notes",
  "created_at",
  "updated_at"
)
VALUES
  (
    1,
    1,
    1,
    '2025-01-11 09:00:00',
    'rejected'::"ApplicationStatus",
    'Rejected after initial HR screening.',
    '2025-01-11 09:00:00',
    '2025-01-18 12:00:00'
  ),
  (
    2,
    1,
    2,
    '2025-01-12 10:30:00',
    'under_review'::"ApplicationStatus",
    'Passed HR screening, awaiting final decision after technical interview.',
    '2025-01-12 10:30:00',
    '2025-01-19 17:00:00'
  ),
  (
    3,
    2,
    2,
    '2025-01-13 11:15:00',
    'interviewed'::"ApplicationStatus",
    'Completed initial interviews, pending feedback consolidation.',
    '2025-01-13 11:15:00',
    '2025-01-20 16:30:00'
  );

-- 9) Interviews (4 entrevistas totales, con resultados y score)
-- I1: Ana, Backend, HR Phone Screen -> resultado "failed"
-- I2: Miguel, Backend, HR Phone Screen -> resultado "passed"
-- I3: Miguel, Backend, Technical Interview -> resultado "pending"
-- I4: Miguel, Data Engineer, HR Phone Screen -> resultado "passed"

INSERT INTO "interview" (
  id,
  "application_id",
  "interview_step_id",
  "employee_id",
  "interview_date",
  "result",
  "score",
  "notes",
  "created_at",
  "updated_at"
)
VALUES
  (
    1,
    1,               -- Ana -> Backend
    1,               -- HR Phone Screen
    1,               -- Laura (HR)
    '2025-01-14 09:00:00',
    'failed'::"InterviewResult",
    2,
    'Candidate showed interest but lacked experience with Node.js and REST APIs.',
    '2025-01-14 09:00:00',
    '2025-01-14 10:00:00'
  ),
  (
    2,
    2,               -- Miguel -> Backend
    1,               -- HR Phone Screen
    1,               -- Laura (HR)
    '2025-01-15 10:00:00',
    'passed'::"InterviewResult",
    4,
    'Strong communication skills and clear motivation to work on backend services.',
    '2025-01-15 10:00:00',
    '2025-01-15 11:00:00'
  ),
  (
    3,
    2,               -- Miguel -> Backend
    2,               -- Technical Interview
    2,               -- Carlos (Engineering Manager)
    '2025-01-17 15:00:00',
    'pending'::"InterviewResult",
    NULL,
    'Technical interview completed, awaiting final scoring from the interviewer.',
    '2025-01-17 15:00:00',
    '2025-01-17 16:30:00'
  ),
  (
    4,
    3,               -- Miguel -> Data Engineer
    1,               -- HR Phone Screen
    1,               -- Laura (HR)
    '2025-01-18 09:30:00',
    'passed'::"InterviewResult",
    5,
    'Excellent background in data projects and very good cultural fit for the team.',
    '2025-01-18 09:30:00',
    '2025-01-18 10:15:00'
  );

COMMIT;
