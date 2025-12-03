// backend/prisma.config.ts

// Carga las variables de entorno desde .env
import 'dotenv/config'
import { defineConfig, env } from 'prisma/config'

type Env = {
  DATABASE_URL: string
}

export default defineConfig({
  // Ruta de tu schema relativa a la carpeta donde ejecutas `npx prisma ...`
  // En tu caso: backend/prisma/schema.prisma
  schema: 'prisma/schema.prisma',

  // Opcional, pero recomendable dejarlo explícito
  migrations: {
    path: 'prisma/migrations',
  },

  // OJO: es `datasource`, no `datasources`
  datasource: {
    // URL de la BD real
    url: env('DATABASE_URL')
  },
})
