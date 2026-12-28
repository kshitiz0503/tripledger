import { z } from 'zod';
import { MEMBER_ROLES } from '../../config/constants.js';
import { objectId, tripIdParams } from '../../shared/schemas.js';

const memberParams = z.object({ tripId: objectId, userId: objectId }).strict();

export const listMembersSchema = { params: tripIdParams };

export const addMemberSchema = {
  params: tripIdParams,
  body: z.object({ userId: objectId }).strict(),
};

export const changeRoleSchema = {
  params: memberParams,
  body: z.object({ role: z.enum(MEMBER_ROLES) }).strict(),
};

export const removeMemberSchema = { params: memberParams };

export const muteTripSchema = {
  params: tripIdParams,
  body: z.object({ muted: z.boolean() }).strict(),
};
