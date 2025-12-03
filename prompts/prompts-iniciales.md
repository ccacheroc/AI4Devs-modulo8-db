# Proceso
## 1. Enteder el estado actual del proyecto: revisar schema.prisma 

### Prompt 1.1 (ask)

Input: archivo schema.prisma actual

Rol: Eres una experta en Prisma, PlantUML y PostgreSQL. Te paso el contenido de mi archivo `schema.prisma`. Quiero que:
1) Resumas qué tablas/modelos hay ahora mismo.
2) Me indiques, a alto nivel, cómo encajan con un sistema de seguimiento de talento.

```mermaid
erDiagram
    Candidate ||--o{ Education      : "has"
    Candidate ||--o{ WorkExperience : "has"
    Candidate ||--o{ Resume         : "has"

    Candidate {
        INT    id PK
        STRING firstName
        STRING lastName
        STRING email
        STRING phone
        STRING address
    }

    Education {
        INT      id PK
        STRING   institution
        STRING   title
        DATETIME startDate
        DATETIME endDate
        INT      candidateId FK
    }

    WorkExperience {
        INT      id PK
        STRING   company
        STRING   position
        STRING   description
        DATETIME startDate
        DATETIME endDate
        INT      candidateId FK
    }

    Resume {
        INT      id PK
        STRING   filePath
        STRING   fileType
        DATETIME uploadDate
        INT      candidateId FK
    }

```

## 2. Analizar ERD objetivo y planificar migración

### Prompt 2 – Creación de nueva spec (edit)
Input: schema.prisma actual y nuevo ERD objetivo en mermaid (erd-destino.md)


Rol: Eres una experta en Prisma y PostgreSQL. Te paso el contenido de mi archivo `schema.prisma`. Quiero que:
1) Me señales cualquier posible conflicto que veas con este nuevo ERD.
2) Me preguntes cómo lo debes solucionar
3) Me indiques cualquier información adicional que necesites para poder generar una spec de la nueva bd que sea precisa y esté completa.
4) Generes un resumen estructurado con todas las decisiones de migración necesarias para pasar del schema actual al nuevo ERD.
5) Guardes las decisiones de migración en fichero prompts/decisiones-migracion.md

### Nota: 
A pesar de que no se lo he dicho, el edit me ha añadido notas de migración al fichero schema.prisma. He tenido que quitarlas manualmente después.

## 3. Agente Arquitecta de BD → generar un DDL PostgreSQL limpio (con índices, claves únicas, etc.).

### Prompt 3.1 (edit)
Input: erd-destino.md y decisiones-migracion.md

Rol: Eres una arquitecta de bases de datos PostgreSQL senior.

Te paso:
1) Un diagrama ERD en mermaid con el ERD objetivo: erd-destino.md.
2) Las decisiones de migración que he tomado para pasar del schema actual al nuevo ERD: decisiones-migracion.md.

Objetivo:
- Generar unas specs claras y completas para implementar la nueva base de datos en PostgreSQL que incluyan:
  - Claves únicas razonables.
  - Índices explícitos.
  - Comentarios sobre normalización.
- NO quiero todavía el schema ni el SQL final. Solo quiero una spec textual clara, lista para implementarse.
- Guarda las specs en el fichero prompts/spec-migracion.md

### Nota: 
el gpt5 mini no me generaba el fichero (me lo generaba vacío). Lo he hecho con 5.1 thinking, fuera del entorno. 
IMPORTANTE: REVISIÓN HUMANA EN ESTE PUNTO. 

### Prompt 3.2. Ahora sí: pasar a SQL  (Edit)

Rol: Eres una arquitecta de bases de datos experta en PostgreSQL para aplicaciones SaaS con tráfico real.

Input:
- Especificación textual (spec-migracion.md).
- Requisitos:
  - Base de datos: PostgreSQL.
  - Coherente con el uso de Prisma como ORM (tipos estándar).
  - Definir:
    - CREATE TABLE con tipos adecuados.
    - PRIMARY KEY y FOREIGN KEY.
    - CONSTRAINTS de unicidad y checks razonables (por ejemplo salary_min <= salary_max).
    - INDEX para todas las FKs y para campos de búsqueda típica (email, position.status, etc.).

Output:

- Generar/Actualizar fichero prompts/migration.sql que contenga: 
1) Script SQL completo y ordenado (primero tablas sin FKs, luego añade FKs si hace falta).
2)  Comentarios breves explicando decisiones de diseño complejas.



## 4. Agente Prisma → traducir la spec (no el DDL) a modelos Prisma integrados con el schema actual.

### Prompt 4.1 Agente Prisma (Ask)

Rol: Eres una experta en Prisma (versión 7) trabajando contra PostgreSQL.

Input:
- Especificación textual de la BD (spec-migracion.md).
- El contenido actual de mi `schema.prisma`.

Objetivo:
- Generar solo la parte de `schema.prisma` necesaria para:
  - Añadir los nuevos modelos necesarios
  - Mantener compatibles los modelos existentes 
- Usar:
  - @id, @default(autoincrement()), @relation, @unique, @@index y @@unique apropiados.
  - Nombres de relaciones claros.
- Output:
  - Proponer el fragmento actualizado de `schema.prisma`, indicando dónde integrarlo.

### Nota
No le digo a la IA que modifique schema.prisma, sino que proponga el fragmento nuevo para integrarlo yo tras revisarlo.
Interacciono con la IA para corregir cualquie posible error y aclarar dudas sobre relaciones, nombres, etc.

### Prompt 4.2 Self-reflection (Ask)
Eres una experta en Prisma (versión 7) trabajando contra PostgreSQL.  
Revisa la nueva versión de schema.prisma y dime cualquier problema que encuentres

### Validar esquema prisma: archivo .env y prisma.config.ts tienen que estar dentro de la carpeta donde ejecutamos estos comandos. 
npx prisma format
npx prisma validate
Nota: me dio errores que tuve que arreglar manualmente. 
Se empeña en añadir url/shadowDatabaseUrl en datasource, que con la versión 7 no funciona.


## 5. Generar migración con npx prisma migrate dev y revisar el SQL resultante.
cd backend
npx prisma migrate dev --name add_positions_and_interviews

Esto:

- Actualiza la BD.
- Crea una carpeta backend/prisma/migrations/XXXXXXXX_add_positions_and_interviews/.
- Dentro está el migrations.sql de la entrega

### Prompt 5.1 Revisión de migration.sql

Rol: Eres una arquitecta de BD que revisa una migración de Prisma para PostgreSQL.

Input:
- Script SQL definitivo generado automáticamente por Prisma para esta migración.

Objetivo:
- Revisar si:
  - Las FKs son correctas y con índices adecuados.
  - No hay redundancias claras.
  - No se han creado constraints absurdas.
- Si detectas mejoras, proponlas SOLO como comentarios, sin modificar el SQL (ya que lo genera Prisma).

### Nota: 
Esto sirve para: 
- Detectar errores gordos (p.ej. columnas mal tipadas en schema → arreglar schema y regenerar migración).
- Justificar tus decisiones en tu cabeza

## 6. Verificar con PGAdmin: estructura, claves foráneas, índices, insertar datos de prueba y lanzar consultas.
Levanta docker y comprueba conexión
docker-compose up -d

Y luego en PGAdmin:
- Conecta a localhost:5432 con las credenciales de tu .env. 
- Navega al esquema usado por Prisma (normalmente public).

Comprueba:

- Existen todas las tablas del ERD.
- Claves foráneas están correctamente definidas (PGAdmin → Constraints).
- Índices en FKs y campos de búsqueda (email, status…).


### Prompt 6.1 Insertar datos de prueba y lanzar consultas

Rol: Eres una experta en test de BD para aplicaciones de selección de personal.

Input: migrations.sql dentro de carpeta backend/prisma/migrations/XXXXXXXX_add_positions_and_interviews/
Objetivo:

- Generar un pequeño script SQL (insert) para:
  - 1 company
  - 2 employees
  - 1 interview_flow con 3 interview_steps de tipos distintos
  - 2 positions que usen ese flujo
  - 2 candidates
  - 3 applications (1 rechazada, 2 en curso)
  - 3–4 interviews con resultados y scores

Restricciones:
- Tiene que respetar exactamente la estructura de tablas y tipos de mi BD
- Sin datos absurdos, que parezcan realistas.


### Nota
Ejecutas ese script en PGAdmin (Query tool) y luego lanzas algunas consultas manuales (con ayuda de IA si quieres) para comprobar joins típicos:

- “Todas las entrevistas de un candidato”.
- “Posiciones visibles y abiertas con su flujo y pasos”.
- “Entrevistas realizadas por un empleado concreto”.

Esto demuestra que el modelo soporta el flujo completo.


## 7. Agente Crítico → revisar normalización, nombres, consistencia.

### Prompt: Impacto en el backend

Rol: Eres una desarrolladora backend senior con Express + Prisma.

Te paso:
- Definición de modelos Prisma actualizada (schema.prisma).
- Lista de rutas actuales (o código de `routes` + controladores).

Objetivo:
- Indicar qué partes del backend podrían verse afectadas por la nueva estructura:
  - Si hay que tocar algo en candidatos para no romper nada.
  - Sugerir endpoints futuros (no hace falta implementarlos ahora) para explotar las nuevas entidades.




