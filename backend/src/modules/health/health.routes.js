import { Router } from 'express';
import * as controller from './health.controller.js';

export const healthRoutes = Router();

// Endpoint 53 (Public)
healthRoutes.get('/health', controller.get);
