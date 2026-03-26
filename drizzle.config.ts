import type { Config } from 'drizzle-kit';

export default {
  schema: './src/db/schema.ts',
  out: './drizzle/migrations', // folder for migration files
  dialect: 'postgresql',
  dbCredentials: {
    url: process.env.DATABASE_URL!
  },
  migrations: {
    prefix: 'index',
    table: '__drizzle_migrations',
    schema: 'public'
  }
} satisfies Config;
