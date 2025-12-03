declare module 'prisma/config' {
  /** Tipos mínimos para silenciar TS cuando se importa 'prisma/config' en prisma.config.ts */
  type DefineConfigFn<T = any> = (config: T) => T;
  export const defineConfig: DefineConfigFn;
  export function env(name: string, defaultValue?: string): string;
  export default defineConfig;
}

