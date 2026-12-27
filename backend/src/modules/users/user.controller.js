import { ApiError } from '../../shared/ApiError.js';
import { respond, respondNoContent } from '../../shared/respond.js';
import * as memberService from '../members/member.service.js';
import { presentContact, presentProfile } from './user.presenter.js';
import * as userService from './user.service.js';

export const getMe = async (req, res) => {
  const user = await userService.findById(req.user.id);
  if (!user) throw ApiError.notFound('User');
  respond(res, 200, presentProfile(user));
};

export const updateMe = async (req, res) => {
  const user = await userService.updateProfile(req.user.id, req.valid.body);
  respond(res, 200, presentProfile(user));
};

export const contacts = async (req, res) => {
  const people = await memberService.listContacts({
    userId: req.user.id,
    excludeTripId: req.valid.query.excludeTripId,
  });
  respond(res, 200, people.map(presentContact));
};

export const changePassword = async (req, res) => {
  await userService.changePassword({
    userId: req.user.id,
    keepFamilyId: req.user.sessionFamilyId,
    currentPassword: req.valid.body.currentPassword,
    newPassword: req.valid.body.newPassword,
  });
  respondNoContent(res);
};
