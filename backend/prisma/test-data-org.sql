-- Inserciones de prueba para el schema actual
BEGIN;

INSERT INTO "Candidate" ("firstName","lastName","email","phone","address")
VALUES ('Ana','Gonzalez','ana.gonzalez@example.com','+34123456789','C/ Mayor 1');

INSERT INTO "Candidate" ("firstName","lastName","email")
VALUES ('Luis','Martínez','luis.martinez@example.com');

-- Asumimos serial id autoincrement
-- Recupera ids si lo necesitas; ejemplo asumiendo ids 1 y 2
INSERT INTO "Education" ("institution","title","startDate","endDate","candidateId")
VALUES ('Universidad X','Ingeniería', '2015-09-01', '2019-06-30', 1);

INSERT INTO "WorkExperience" ("company","position","description","startDate","endDate","candidateId")
VALUES ('ACME','Developer','Backend development', '2020-01-01', NULL, 1);

INSERT INTO "Resume" ("filePath","fileType","uploadDate","candidateId")
VALUES ('/files/ana_cv.pdf','application/pdf', now(), 1);

COMMIT;
