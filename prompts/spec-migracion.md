# prompts/spec-migracion.md

Especificación funcional para implementar el modelo de datos objetivo en PostgreSQL  
Basado en el ERD destino :contentReference[oaicite:0]{index=0} y en las decisiones de migración acordadas :contentReference[oaicite:1]{index=1}.

---

## 0. Alcance

Esta especificación define **cómo debe quedar la base de datos PostgreSQL** tras la migración al ERD objetivo del sistema de seguimiento de talento:

- Tablas y columnas (nombres y tipos conceptuales).
- Claves primarias y **claves únicas razonables**.
- **Índices** recomendados.
- Comentarios de **normalización** y decisiones de diseño.
- Reglas de **integridad referencial y borrado**.

**No** incluye SQL concreto ni el schema Prisma, sólo las reglas necesarias para implementarlos.

---

## 1. Convenciones globales

### 1.1. Esquema y nomenclatura

- Esquema base: `public` (o uno específico si el proyecto lo requiere).
- **Nombres de tablas y columnas en snake_case**, en minúsculas.
- Todas las tablas incluyen campos estándar:
  - `created_at`: `timestamp with time zone`, **NOT NULL**, por defecto `now()`.
  - `updated_at`: `timestamp with time zone`, **NOT NULL**, actualizado automáticamente en UPDATE.
  - `deleted_at`: `timestamp with time zone`, **NULL**, indica borrado lógico (soft delete).

> Recomendación: implementar un **trigger genérico** que actualice `updated_at` en cada `UPDATE` y que las consultas de aplicación filtren por defecto `WHERE deleted_at IS NULL`.

### 1.2. Tipos de datos

- Identificadores `id`: `integer` generado como identidad (surrogate key).
- Cadenas sin límite funcional: `text` (en vez de `varchar(n)`).
- Correos electrónicos, teléfonos, nombres: `text` (validación a nivel de aplicación).
- Dinero (salarios): `numeric(12,2)` (precisión suficiente; ajustable si se prevén salarios muy altos).
- Fechas y tiempos:
  - Campos de evento (solicitudes, entrevistas, deadlines): `timestamp with time zone`.
- Booleanos: `boolean`.

### 1.3. Enums (PostgreSQL)

Se modelan como **tipos enumerados** en PostgreSQL (sin SQL aquí, sólo especificación):

- `application_status`  
  Valores:
  - `applied`
  - `under_review`
  - `interviewed`
  - `offered`
  - `hired`
  - `rejected`
  - `withdrawn`

- `position_status`  
  Valores:
  - `draft`
  - `open`
  - `paused`
  - `filled`
  - `closed`
  - `archived`

- `employment_type`  
  Valores:
  - `full_time`
  - `part_time`
  - `contract`
  - `internship`
  - `temporary`
  - `freelance`

- `interview_result`  
  Valores:
  - `pending`
  - `passed`
  - `failed`
  - `no_show`
  - `canceled`

---

## 2. Especificación por tabla

### 2.1. Tabla `company`

**Propósito**: Empresas para las que se gestionan posiciones e entrevistas.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `name`: `text`, NOT NULL.
- `created_at`, `updated_at`, `deleted_at`: ver convenciones globales.

**Claves y constraints**

- PK: `id`.
- UNIQUE recomendable:
  - `UNIQUE (name)`  
    - Justificación: en la mayoría de escenarios la combinación nombre+espacio de trabajo es única.  
    - Si se prevén empresas homónimas, se puede sustituir por `UNIQUE (name, <campo_localización>)` cuando exista.

**Índices**

- `company_name_uq` (índice único sobre `name`).
- No se prevén otros índices adicionales (tabla pequeña / lookup).

**Normalización**

- Tabla en **3FN**: todos los atributos dependen de la clave `id`.  
- No se identifican dependencias transitivas ni atributos derivados.

---

### 2.2. Tabla `employee`

**Propósito**: Personas trabajadoras de cada empresa que participan en entrevistas.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `company_id` (FK → `company.id`), NOT NULL.
- `name`: `text`, NOT NULL.
- `email`: `text`, NOT NULL.
- `role`: `text`, NOT NULL (rol interno, no enum por ahora).
- `is_active`: `boolean`, NOT NULL, por defecto `true`.
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- FK: `company_id` → `company.id` (ver políticas de borrado más abajo).
- UNIQUE recomendada:
  - `UNIQUE (company_id, email)`  
    - Justificación: mismo correo no debería repetirse dentro de la misma empresa.  
    - Permite que la misma persona esté (en teoría) asociada a más de una empresa si hiciera falta.

**Índices**

- `employee_company_id_idx` sobre `company_id`.
- `employee_company_email_uq` (índice único sobre `(company_id, email)`).
- `employee_is_active_idx` sobre `is_active` si se filtra frecuentemente por personal activo.

**Normalización**

- 3FN: todos los atributos dependen de `id`.  
- Si se quieren restricciones más fuertes sobre los roles (`role`), podría normalizarse a una tabla de catálogo `employee_role`, pero no es necesario para esta primera versión.

---

### 2.3. Tabla `position`

**Propósito**: Ofertas/posiciones de trabajo publicadas por una empresa.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `company_id` (FK → `company.id`), NOT NULL.
- `interview_flow_id` (FK → `interview_flow.id`), NOT NULL.
- `title`: `text`, NOT NULL.
- `description`: `text`, NULL (descripción corta / interna).
- `status`: `position_status`, NOT NULL (enum).
- `is_visible`: `boolean`, NOT NULL, por defecto `true` (si se muestra públicamente).
- `location`: `text`, NULL.
- `job_description`: `text`, NULL (texto largo de la oferta).
- `requirements`: `text`, NULL.
- `responsibilities`: `text`, NULL.
- `salary_min`: `numeric(12,2)`, NULL.
- `salary_max`: `numeric(12,2)`, NULL.
- `employment_type`: `employment_type`, NULL.
- `benefits`: `text`, NULL.
- `company_description`: `text`, NULL.
- `application_deadline`: `timestamp with time zone`, NULL.
- `contact_info`: `text`, NULL.
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- FKs:
  - `company_id` → `company.id`.
  - `interview_flow_id` → `interview_flow.id`.
- Constraints adicionales:
  - `salary_min <= salary_max` cuando ambos no sean NULL (a implementar vía CHECK).
- No se define, de momento, una UNIQUE “natural” porque:
  - `title` puede repetirse entre empresas o incluso dentro de la misma empresa en distintas fechas.
  - Se recomienda tratar `id` como identificador de negocio de la posición.

**Índices**

- `position_company_id_idx` sobre `company_id`.
- `position_status_idx` sobre `status`.
- `position_visibility_idx` sobre `(status, is_visible)` para filtrar posiciones abiertas y visibles.
- `position_deadline_idx` sobre `application_deadline` para ordenar/filtrar por fecha límite.

**Normalización**

- 3FN respecto a `id`.  
- Atributos como `requirements`, `responsibilities`, `benefits` y `company_description` son textos libres que pueden contener listas; si en el futuro se necesitan consultas estructuradas (p.ej. buscar por un requisito específico), se recomienda:
  - Extraer dichos elementos a tablas secundarias (`position_requirement`, `position_responsibility`, etc.).
- Mantenerlos como `text` es razonable en esta fase para equilibrar simplicidad vs. flexibilidad.

---

### 2.4. Tabla `interview_flow`

**Propósito**: Plantilla de pasos de entrevista asociada a una posición concreta.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `description`: `text`, NOT NULL (descripción del flujo).
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- Asociado 1–1 con `position` a nivel conceptual: cada posición tiene exactamente un flujo.  
  - Esta unicidad se implementa en `position.interview_flow_id` (ver FKs).

**Índices**

- Dado que la consulta típica será desde `position` hacia `interview_flow` por PK/FK, no se necesitan índices adicionales aparte de la PK.

**Normalización**

- 3FN; `description` depende sólo de `id`.

---

### 2.5. Tabla `interview_type`

**Propósito**: Catálogo de tipos de entrevista (telefónica, técnica, cultural, etc.).

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `name`: `text`, NOT NULL (p.ej. “screening telefónico”, “entrevista técnica 1”).
- `description`: `text`, NULL.
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- UNIQUE recomendada:
  - `UNIQUE (name)` (suponiendo que los nombres se mantendrán únicos en el sistema).

**Índices**

- `interview_type_name_uq` (índice único sobre `name`).

**Normalización**

- Tabla de catálogo, en 3FN.  
- Si se necesitan tipos específicos por empresa, podría ampliarse con `company_id` más adelante.

---

### 2.6. Tabla `interview_step`

**Propósito**: Pasos concretos de un flujo de entrevistas.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `interview_flow_id` (FK → `interview_flow.id`), NOT NULL.
- `interview_type_id` (FK → `interview_type.id`), NOT NULL.
- `name`: `text`, NOT NULL (p.ej. “Entrevista técnica senior”, “HR screening”).
- `order_index`: `integer`, NOT NULL (posición del paso en el flujo, empieza típicamente en 1).
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- FKs:
  - `interview_flow_id` → `interview_flow.id`.
  - `interview_type_id` → `interview_type.id`.
- UNIQUE:
  - `UNIQUE (interview_flow_id, order_index)`  
    - Garantiza que no haya dos pasos con el mismo orden en un flujo.
  - `UNIQUE (interview_flow_id, name)` (opcional, si se quiere forzar nombres únicos dentro del flujo).

**Índices**

- `interview_step_flow_order_uq` (índice único sobre `(interview_flow_id, order_index)`).
- `interview_step_flow_id_idx` sobre `interview_flow_id` para recuperar todos los pasos de un flujo ordenados por `order_index`.

**Normalización**

- 3FN: todos los atributos dependen de la clave `id` o de la combinación `(interview_flow_id, order_index)`.

---

### 2.7. Tabla `candidate`

**Propósito**: Candidatos que aplican a posiciones.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `first_name`: `text`, NOT NULL.
- `last_name`: `text`, NOT NULL.
- `email`: `text`, NOT NULL.
- `phone`: `text`, NOT NULL.  *(se ha decidido que sea NOT NULL en la nueva especificación)*.
- `address`: `text`, NOT NULL.  *(también NOT NULL según la decisión de migración)*.
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- UNIQUE:
  - `UNIQUE (email)`  
    - Justificación: un mismo email identifica a un único candidato globalmente en el sistema (decisión acordada).
- Se deja `phone` sin UNIQUE para evitar problemas con números compartidos (familiares, etc.), salvo que el negocio requiera lo contrario.

**Índices**

- `candidate_email_uq` (índice único sobre `email`).
- `candidate_last_name_idx` sobre `last_name` para búsquedas por apellido.
- Opcional: `candidate_name_full_idx` sobre `(last_name, first_name)` para búsquedas combinadas.

**Normalización**

- 3FN: todos los atributos dependen de `id`.  
- `address` se mantiene como `text` por simplicidad.
  - Si se necesitan consultas geográficas (por ciudad, país, etc.), podría descomponerse en campos normalizados (`street`, `city`, `zip_code`, `country`, etc.) o apoyarse en una tabla `candidate_address`.

---

### 2.8. Tabla `application`

**Propósito**: Solicitudes de un candidato a una posición concreta.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `position_id` (FK → `position.id`), NOT NULL.
- `candidate_id` (FK → `candidate.id`), NOT NULL.
- `application_date`: `timestamp with time zone`, NOT NULL.
- `status`: `application_status`, NOT NULL (enum).
- `notes`: `text`, NULL (comentarios sobre la solicitud).
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- FKs:
  - `position_id` → `position.id`.
  - `candidate_id` → `candidate.id`.
- UNIQUE:
  - `UNIQUE (position_id, candidate_id)`  
    - Justificación: un candidato sólo puede tener **una solicitud activa** por posición.  
    - Si en el futuro se quieren múltiples solicitudes del mismo candidato a la misma posición (p.ej. re-aplicaciones), habría que añadir un campo adicional (p.ej. `application_cycle` o similar).

**Índices**

- `application_position_id_idx` sobre `position_id`.
- `application_candidate_id_idx` sobre `candidate_id`.
- `application_status_idx` sobre `status`.
- `application_date_idx` sobre `application_date` (ordenación por fecha).

**Normalización**

- 3FN: todos los atributos dependen de `id`.  
- El uso de `application_status` como enum evita una tabla de catálogo adicional y al mismo tiempo restringe el dominio de valores.

---

### 2.9. Tabla `interview`

**Propósito**: Entrevistas concretas asociadas a una solicitud y a un paso de flujo.

**Columnas**

- `id` (PK): `integer`, identidad, NOT NULL.
- `application_id` (FK → `application.id`), NOT NULL.
- `interview_step_id` (FK → `interview_step.id`), NOT NULL.
- `employee_id` (FK → `employee.id`), NOT NULL (entrevistador principal).
- `interview_date`: `timestamp with time zone`, NOT NULL.
- `result`: `interview_result`, NOT NULL (enum).
- `score`: `integer`, NULL (puntuación cuantitativa).
- `notes`: `text`, NULL (observaciones qualitativas).
- `created_at`, `updated_at`, `deleted_at`.

**Claves y constraints**

- PK: `id`.
- FKs:
  - `application_id` → `application.id`.
  - `interview_step_id` → `interview_step.id`.
  - `employee_id` → `employee.id`.
- UNIQUE recomendada:
  - `UNIQUE (application_id, interview_step_id)`  
    - Justificación: una solicitud debería tener como máximo **una entrevista** por cada paso del flujo.
    - Si se quieren varias entrevistas por paso (por ejemplo, repetir una técnica), se podría añadir un campo `attempt_number` a la clave única.

**Índices**

- `interview_application_id_idx` sobre `application_id`.
- `interview_step_id_idx` sobre `interview_step_id`.
- `interview_employee_id_idx` sobre `employee_id`.
- `interview_date_idx` sobre `interview_date`.

**Normalización**

- 3FN: todos los atributos dependen de `id`.  
- `score` opcional permite que algunas entrevistas no tengan evaluación numérica.

---

## 3. Integridad referencial y política de borrado

### 3.1. Relaciones principales

1. `employee.company_id` → `company.id`  
   - ON DELETE: **CASCADE** (según decisión de migración).  
   - Efecto: borrar una `company` elimina automáticamente sus `employees`.
   - Comentario: al existir `deleted_at` se recomienda usar borrado lógico en producción. El CASCADE aplica principalmente en entornos de prueba o en limpieza controlada.

2. `position.company_id` → `company.id`  
   - ON DELETE: **RESTRICT** (recomendado).  
   - Justificación: impedir borrar una empresa que tiene posiciones asociadas (incluso archivadas), preservando el historial de ofertas.

3. `position.interview_flow_id` → `interview_flow.id`  
   - ON DELETE: **RESTRICT**.  
   - Una posición no debería dejar de tener flujo de entrevistas. Si se quiere cambiar el flujo se hace vía UPDATE, no borrando.

4. `interview_step.interview_flow_id` → `interview_flow.id`  
   - ON DELETE: **CASCADE**.  
   - Si se borra un flujo que ya no está asociado a ninguna posición, también se borran sus pasos.

5. `interview_step.interview_type_id` → `interview_type.id`  
   - ON DELETE: **RESTRICT**.  
   - No borrar tipos de entrevista que ya estén usados; en su lugar, marcarlos como inactivos o usar soft delete.

6. `application.position_id` → `position.id`  
   - ON DELETE: **CASCADE** (según decisión de migración).  
   - Efecto: borrar una posición borra todas sus solicitudes.  
   - Comentario crítico:
     - Esto elimina también, en cascada, las entrevistas vinculadas (por la siguiente relación).  
     - Desde perspectiva de auditoría, es más seguro no borrar posiciones que tengan solicitudes reales y utilizar `deleted_at` (soft delete). El CASCADE debe usarse con cuidado.

7. `application.candidate_id` → `candidate.id`  
   - ON DELETE: **RESTRICT** (recomendado).  
   - No se deben borrar candidatos con solicitudes históricas; se aplica soft delete si es necesario.

8. `interview.application_id` → `application.id`  
   - ON DELETE: **CASCADE**.  
   - Efecto: borrar una solicitud borra todas sus entrevistas.

9. `interview.interview_step_id` → `interview_step.id`  
   - ON DELETE: **RESTRICT** (recomendado).  
   - Los pasos de flujo no deberían borrarse si tienen entrevistas asociadas; mejor gestionar cambios creando nuevos pasos.

10. `interview.employee_id` → `employee.id`  
    - ON DELETE: **RESTRICT**.  
    - No borrar empleados que hayan realizado entrevistas; aplicar soft delete o desactivar (`is_active = false`).

### 3.2. Uso práctico del soft delete

- Para preservar historial:
  - En producción, las operaciones de “eliminación” para entidades de negocio (`company`, `position`, `candidate`, `application`, `interview`) deben ser **actualizaciones de `deleted_at`**.
  - Los `DELETE` físicos se reservan para:
    - Datos de prueba.
    - Limpieza masiva previamente analizada.
- Los CASCADE definidos actúan entonces como protección en entornos donde sí se elimina físicamente.

---

## 4. Comentarios de normalización y extensiones futuras

### 4.1. Estado actual

- El modelo está mayoritariamente en **3FN**, con:
  - Claves surrogadas (`id`) para todas las tablas.
  - Relaciones claras y FKs explícitas.
  - Dominios restringidos mediante enums (`status`, `result`, `employment_type`).
- Las principales “desnormalizaciones controladas” son:
  - Textos largos en `position` (`requirements`, `responsibilities`, `benefits`, `company_description`).
  - `address` en `candidate` como texto libre.

### 4.2. Posibles mejoras de normalización (no prioritarias para esta migración)

- **Direcciones de candidatos**  
  Si se van a explotar geográficamente:
  - Crear tabla `candidate_address` con campos desglosados y FK a `candidate`.
- **Requisitos y responsabilidades de posición**
  - Tablas `position_requirement` y `position_responsibility` si se necesita filtrar por elementos individuales (p.ej. “todas las posiciones que requieren Python”).
- **Roles de empleado**
  - Tabla de catálogo `employee_role` si los roles se estandarizan y se usan en reglas de negocio.

---

## 5. Checklist de implementación (para la fase de construcción)

1. Crear tipos enum en PostgreSQL (`application_status`, `position_status`, `employment_type`, `interview_result`) con los valores definidos.
2. Crear tablas en el orden:  
   `company` → `employee` → `interview_flow` → `interview_type` → `interview_step` → `position` → `candidate` → `application` → `interview`.
3. Añadir todas las **PK** y **FK** con las políticas de borrado especificadas.
4. Añadir **UNIQUE constraints**:
   - `company.name`
   - `employee (company_id, email)`
   - `candidate.email`
   - `interview_step (interview_flow_id, order_index)` (+ opcional `(interview_flow_id, name)`)
   - `application (position_id, candidate_id)`
   - `interview (application_id, interview_step_id)`
5. Añadir **índices recomendados** en cada tabla.
6. Implementar trigger(s) para mantener `updated_at`.
7. Asegurar que todas las consultas de la capa de aplicación:
   - Filtran por defecto `deleted_at IS NULL`.
   - Aprovechan los índices definidos para los filtros más habituales.

---
