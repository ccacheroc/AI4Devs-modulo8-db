-- 1) Todas las entrevistas de un candidato (por email)
SELECT
  c.id              AS candidate_id,
  c.first_name,
  c.last_name,
  c.email,
  p.id              AS position_id,
  p.title           AS position_title,
  i.id              AS interview_id,
  i.interview_date,
  i.result,
  i.score,
  i.notes,
  s.order_index     AS step_order,
  s.name            AS step_name,
  it.name           AS interview_type,
  e.name            AS interviewer_name
FROM interview i
JOIN application a      ON a.id = i.application_id
JOIN candidate c        ON c.id = a.candidate_id
JOIN position p         ON p.id = a.position_id
JOIN interview_step s   ON s.id = i.interview_step_id
JOIN interview_type it  ON it.id = s.interview_type_id
JOIN employee e         ON e.id = i.employee_id
WHERE c.email = 'ana.lopez@example.com'   -- o bien: WHERE c.id = 1
ORDER BY i.interview_date;

-- resultado: una fila con la única application e interview de ana lópez

-- 2) Posiciones visibles y abiertas con su flujo y pasos
SELECT
  p.id                 AS position_id,
  p.title,
  p.location,
  p.status,
  p.is_visible,
  f.id                 AS interview_flow_id,
  f.description        AS flow_description,
  s.id                 AS step_id,
  s.order_index,
  s.name               AS step_name,
  it.name              AS interview_type
FROM position p
JOIN interview_flow f   ON f.id = p.interview_flow_id
JOIN interview_step s   ON s.interview_flow_id = f.id
JOIN interview_type it  ON it.id = s.interview_type_id
WHERE p.status    = 'open'::"PositionStatus"
  AND p.is_visible = true
  AND p.deleted_at IS NULL
  AND f.deleted_at IS NULL
  AND s.deleted_at IS NULL
ORDER BY
  p.id,
  s.order_index;

-- Resultado: seis filas: dos posiciones abiertas y tres pasos cada una, ordenadas por id y order-index

-- 3) Entrevistas realizadas por un empleado concreto (por email)
SELECT
  e.id              AS employee_id,
  e.name            AS employee_name,
  i.id              AS interview_id,
  i.interview_date,
  i.result,
  i.score,
  c.first_name,
  c.last_name,
  c.email           AS candidate_email,
  p.id              AS position_id,
  p.title           AS position_title,
  s.order_index     AS step_order,
  s.name            AS step_name
FROM interview i
JOIN employee e        ON e.id = i.employee_id
JOIN application a     ON a.id = i.application_id
JOIN candidate c       ON c.id = a.candidate_id
JOIN position p        ON p.id = a.position_id
JOIN interview_step s  ON s.id = i.interview_step_id
WHERE e.email = 'laura.martinez@technova.com'   -- o bien: WHERE e.id = 1
  AND i.deleted_at IS NULL
ORDER BY i.interview_date DESC;

-- Resultado: tres filas correspondientes a las tes entrevistas realizadas por Laura Martínez, ordenadas por fecha descendente