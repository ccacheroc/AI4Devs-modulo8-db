# Decisiones de migración: schema actual -> ERD destino

Resumen ejecutivo
- Objetivo: Extender el schema Prisma existente (Candidate, Education, WorkExperience, Resume) para soportar el ERD destino (Company, Employee, Position, InterviewFlow, InterviewStep, InterviewType, Application, Interview).
- Principio: Evitar pérdidas de datos; aplicar constraints NOT NULL/UNIQUE sólo después de backfill; usar enums para estados y Decimal para salarios.

Decisiones técnicas propuestas
1) Nuevos modelos a crear (Prisma):
   - Company
   - Employee
   - Position
   - InterviewFlow
   - InterviewStep
   - InterviewType
   - Application
   - Interview

2) Mapping de tipos y recomendaciones:
   - salary_min / salary_max -> Decimal @db.Numeric(12,2) (si se requiere precisión monetaria).
   - Fechas de tipo date en ERD -> DateTime en Prisma (si no hay requisito explícito para dateSQL).
   - score -> Int.
   - text -> String (sin límite) en Prisma.
   - boolean -> Boolean.
   - numeric -> Decimal o Float; se recomienda Decimal para dinero.
   - Añadir createdAt DateTime @default(now()) y updatedAt DateTime @updatedAt en modelos críticos.

3) Nullability y cardinalidad:
   - POSITION.interview_flow: obligatorio (relation no-nula).
   - INTERVIEW_STEP.interview_type: obligatorio.
   - APPLICATION.position y APPLICATION.candidate: obligatorios.
   - INTERVIEW.application, interview_step, employee: obligatorios.
   - Candidate.phone/address: mantener nullable inicialmente (backfill requerido) salvo confirmación contraria.

4) Enums a crear (sugeridos):
   - ApplicationStatus { applied, under_review, interviewed, offered, rejected, hired }
   - PositionStatus { draft, open, closed, paused }
   - EmploymentType { full_time, part_time, contract, internship, temporary }
   - InterviewResult { pending, passed, failed, no_show, canceled }
   (Confirmar valores reales antes de aplicar).

5) Convenciones de nombres:
   - Mantener nombres camelCase en Prisma (positionId, companyId) y mapear columnas a snake_case con @map("company_id") si DB debe usar snake_case.
   - Recomendar establecer política consistente para todo el proyecto.

6) Reglas de integridad y borrado:
   - COMPANY -> EMPLOYEE: ON DELETE RESTRICT (recomendado) o CASCADE si se desea limpieza automática.
   - POSITION -> APPLICATION -> INTERVIEW: preferir RESTRICT para preservar historial.
   - Documentar y confirmar la política; implementarla en migraciones SQL manuales si Prisma no expone la opción deseada.

7) Estrategia de migración de datos (pasos):
   Fase 0: Preparación
     - Hacer backup completo.
     - Crear listas de validación de emails y datos incompletos.

   Fase 1: Schema incremental
     - Añadir nuevos modelos (sin aplicar NOT NULL/UNIQUE estrictos que rompan rows existentes).
     - Añadir enums y columnas opcionales.

   Fase 2: Backfill y normalización
     - Rellenar company/employee/position con datos por defecto o mapeos desde fuentes existentes (si procede).
     - Para Candidate.phone/address opt-in: normalizar y rellenar; si no hay datos, mantener NULL.

   Fase 3: Aplicar constraints
     - Una vez datos limpios, aplicar NOT NULL y UNIQUE donde corresponda (usar migraciones separadas).

   Fase 4: Post-migración
     - Crear índices (email, status, application_date).
     - Ejecutar tests de integridad y reconciliación.
     - Ejecutar pruebas de rendimiento con volumen representativo.

8) Scripts y artefactos a producir
   - Prisma schema actualizado con nuevos modelos y enums.
   - Migration SQL scripts para backfill (node/python scripts o SQL con transacciones).
   - Tests unitarios para repositorios (fakes) y pruebas de integración ligeras.
   - ADR (breve) explicando decisiones de enums y reglas de borrado.

Decisiones: 
- Candidate.phone y Candidate.address NOT NULL en la nueva especificación
- Se mantiene Candidate.email UNIQUE globalmente 
- Valores posibles para los enums application.status, position.status, employment_type, interview.result: 
enum ApplicationStatus {
  applied
  under_review
  interviewed
  offered
  hired
  rejected
  withdrawn
}

enum PositionStatus {
  draft
  open
  paused
  filled
  closed
  archived
}

enum EmploymentType {
  full_time
  part_time
  contract
  internship
  temporary
  freelance
}

enum InterviewResult {
  pending
  passed
  failed
  no_show
  canceled
}

- Convención de columnas en BD: snake_case (mapear en Prisma), para evitar problemas cuando se usa pgAdmin u otras herramientas SQL.
- Política de borrado: CASCADE para COMPANY->EMPLOYEE y POSITION->APPLICATION
- Agregar createdAt/updatedAt a todos los modelos y soft delete (deletedAt) para auditoría




