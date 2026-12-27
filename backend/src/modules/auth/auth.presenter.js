import { presentUserBasic } from '../users/user.presenter.js';

export const presentAuthResult = ({ user, accessToken, refreshToken }) => ({
  user: presentUserBasic(user),
  accessToken,
  refreshToken,
});
