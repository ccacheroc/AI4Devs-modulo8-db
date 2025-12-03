```plantuml
@startuml
title Flujo de prompts para la migración de la BD (UML Activity Diagram)

start

partition "1. Entender estado actual del proyecto" {
  :Prompt 1.1 – Analizar schema.prisma\n
Input:\n- archivo prisma/schema.prisma (estado actual)\n
Output:\n- Resumen de modelos/tablas actuales\n- Descripción de cómo encajan en un sistema de seguimiento de talento;
}

partition "2. Analizar ERD objetivo y planificar migración" {
  :Prompt 2 – Crear nueva spec de migración\n
Input:\n- prisma/schema.prisma actual\n- erd-destino.md (ERD objetivo en Mermaid)\n
Output:\n- Lista de conflictos entre schema actual y ERD objetivo\n- Preguntas abiertas para decidir la migración\n- Resumen estructurado de decisiones de migración\n- Fichero prompts/decisiones-migracion.md;
}

partition "3. Arquitecta de BD → Specs y DDL PostgreSQL" {
  :Prompt 3.1 – Spec PostgreSQL (sin SQL todavía)\n
Input:\n- ERD objetivo (erd-destino.md)\n- prompts/decisiones-migracion.md\n
Output:\n- Especificación textual clara de la nueva BD\n  (claves únicas, índices previstos, comentarios de normalización)\n- Fichero prompts/spec-migracion.md;

  :Prompt 3.2 – Generar DDL PostgreSQL\n
Input:\n- prompts/spec-migracion.md\n
Output:\n- Script DDL PostgreSQL completo (CREATE TABLE, FKs, índices, checks…)\n- Comentarios sobre decisiones complejas\n- Fichero prompts/migration.sql (borrador);
}

partition "4. Agente Prisma → Actualizar modelos" {
  :Agente Prisma – Proponer fragmento de schema.prisma\n
Input:\n- prompts/spec-migracion.md (spec textual)\n- prisma/schema.prisma actual\n
Output:\n- Fragmento actualizado de schema.prisma\n  (nuevos modelos + ajustes en los existentes)\n- Indicaciones de dónde integrarlo en el fichero;
}

partition "5. Generar migración Prisma y revisarla" {
  :Ejecutar `npx prisma migrate dev --name add_positions_and_interviews`\n
Input:\n- prisma/schema.prisma actualizado (tras integrar el fragmento propuesto)\n
Output:\n- BD PostgreSQL actualizada con el nuevo esquema\n- Carpeta backend/prisma/migrations/XXXXXXXX_add_positions_and_interviews/\n- Script backend/prisma/migrations/.../migration.sql (definitivo);

  :Prompt 5.1 – Revisión de migration.sql\n
Input:\n- Script migration.sql generado por Prisma\n
Output:\n- Revisión de FKs, índices, constraints y redundancias\n- Propuestas de mejora documentadas SOLO como comentarios;
}

partition "6. Verificación con PGAdmin y datos de prueba" {
  :Levantar Docker y conectar PGAdmin\n
Input:\n- docker-compose.yml\n- Credenciales .env\n
Output:\n- Conexión PGAdmin a la BD PostgreSQL (schema `public`);

  :Verificar estructura en PGAdmin\n
Input:\n- BD actualizada por Prisma\n
Output:\n- Confirmación de existencia de todas las tablas del ERD\n- Verificación de claves foráneas e índices;

  :Prompt 6.1 – Generar script de datos de prueba\n
Input:\n- prisma/schema.prisma actualizado\n- (opcional) migration.sql para chequear tipos\n
Output:\n- Script SQL de INSERT realista con companies,\n  employees, interview_flows, positions, candidates,\n  applications e interviews;

  :Ejecutar inserts y consultas de prueba en PGAdmin\n
Input:\n- Script de INSERT generado\n- BD PostgreSQL\n
Output:\n- Datos de prueba cargados\n- Validación funcional mediante consultas típicas\n  (joins de entrevistas por candidato, posiciones abiertas, etc.);
}

partition "7. Agente Crítico → Impacto en el backend" {
  :Agente Crítico – Analizar impacto en backend\n
Input:\n- prisma/schema.prisma actualizado\n- Rutas actuales y controladores de Express + Prisma\n
Output:\n- Lista de partes del backend potencialmente afectadas\n- Recomendaciones de cambios para no romper funcionalidad\n- Sugerencias de nuevos endpoints para explotar las nuevas entidades;
}

stop

@enduml

```