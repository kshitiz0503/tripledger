import { databaseStatus } from '../../config/database.js';

export const checkHealth = () => {
  const database = databaseStatus();
  return {
    status: database === 'connected' ? 'ok' : 'degraded',
    database,
    uptimeSeconds: Math.round(process.uptime()),
  };
};
