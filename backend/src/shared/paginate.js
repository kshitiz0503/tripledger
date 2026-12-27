import { LIMITS } from '../config/constants.js';

/** Turns validated query values into the shape Mongoose queries need. */
export const paginate = ({ page = 1, limit = LIMITS.PAGE_LIMIT_DEFAULT } = {}) => ({
  page,
  limit,
  skip: (page - 1) * limit,
});

export const pageMeta = ({ page, limit }, total) => ({ page, limit, total });
