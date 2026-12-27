import { respond, respondNoContent } from '../../shared/respond.js';
import { presentAuthResult } from './auth.presenter.js';
import * as authService from './auth.service.js';

export const register = async (req, res) => {
  const result = await authService.register(req.valid.body);
  respond(res, 201, presentAuthResult(result));
};

export const login = async (req, res) => {
  const result = await authService.login(req.valid.body);
  respond(res, 200, presentAuthResult(result));
};

export const requestLoginCode = async (req, res) => {
  await authService.requestLoginCode(req.valid.body);
  // Always the same answer, so nobody can tell which addresses have an account.
  respond(res, 200, { sent: true });
};

export const loginWithCode = async (req, res) => {
  const result = await authService.loginWithCode(req.valid.body);
  respond(res, 200, presentAuthResult(result));
};

export const refresh = async (req, res) => {
  const result = await authService.refresh(req.valid.body);
  respond(res, 200, presentAuthResult(result));
};

export const logout = async (req, res) => {
  await authService.logout({ refreshToken: req.valid.body.refreshToken, userId: req.user.id });
  respondNoContent(res);
};
