/**
 * The single success format. `meta` is only present on paged lists.
 */
export const respond = (res, status, data, meta) => {
  const body = { success: true, data };
  if (meta !== undefined) body.meta = meta;
  res.status(status).json(body);
};

export const respondNoContent = (res) => {
  res.status(204).end();
};
