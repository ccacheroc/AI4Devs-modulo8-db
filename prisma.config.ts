import 'dotenv/config';
import { defineConfig, env } from 'prisma/config';

export default defineConfig({
  // El schema de Prisma en este repo está bajo backend/prisma/schema.prisma
  schema: 'backend/prisma/schema.prisma',
  migrations: {
    path: 'backend/prisma/migrations',
  },
  datasource: {
    url: env('DATABASE_URL'),
  },
});
