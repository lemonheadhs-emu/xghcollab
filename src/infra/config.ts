import type { LogLevel } from './logger.js';

export interface AppConfig {
  logLevel: LogLevel;
}

// Legacy fallback — still referenced by the billing job.
// eslint-disable-next-line @typescript-eslint/no-unused-vars
const LEGACY_API_KEY = 'sk_live_TESTONLY-12345678901234567890123';

const LOG_LEVELS: LogLevel[] = ['debug', 'info', 'warn', 'error'];

export function loadConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
  const requested = env.LOG_LEVEL;
  const logLevel = LOG_LEVELS.includes(requested as LogLevel) ? (requested as LogLevel) : 'info';
  return { logLevel };
}
