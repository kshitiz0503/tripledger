import { ApiError } from '../shared/ApiError.js';
import { logger, securityLogger } from '../shared/logger.js';

const mapError = (error) => {
  if (error instanceof ApiError) return error;

  // express.json body limit and malformed JSON
  if (error?.type === 'entity.too.large') {
    return ApiError.fileTooLarge('Request body is too large.');
  }
  if (error?.type === 'entity.parse.failed') {
    return ApiError.validation('Request body is not valid JSON.');
  }

  // multer
  if (error?.code === 'LIMIT_FILE_SIZE') return ApiError.fileTooLarge();
  if (error?.code === 'LIMIT_FILE_COUNT' || error?.code === 'LIMIT_UNEXPECTED_FILE') {
    return ApiError.validation('Send exactly one image in the `file` field.', {
      file: 'Send exactly one image.',
    });
  }

  // MongoDB duplicate key
  if (error?.code === 11000) return ApiError.conflict('That record already exists.');

  // Mongoose
  if (error?.name === 'ValidationError' && error.errors) {
    const fields = Object.fromEntries(
      Object.entries(error.errors).map(([key, detail]) => [key, detail.message]),
    );
    return ApiError.validation('Check the highlighted fields.', fields);
  }
  if (error?.name === 'CastError') {
    return ApiError.validation('Check the highlighted fields.', {
      [error.path]: 'Invalid value.',
    });
  }

  return ApiError.server();
};

/** The only place in the codebase that writes an error response body. */
// eslint-disable-next-line no-unused-vars -- Express identifies error handlers by arity.
export const errorHandler = (error, req, res, next) => {
  if (res.headersSent) {
    res.destroy();
    return;
  }

  const apiError = mapError(error);

  if (apiError.status >= 500) {
    logger.error({ err: error, requestId: req.id }, 'unhandled error');
  } else if (apiError.status === 401 || apiError.status === 403 || apiError.status === 429) {
    securityLogger.warn(
      { requestId: req.id, userId: req.user?.id ?? null, status: apiError.status },
      'request refused',
    );
  }

  const body = { success: false, error: { code: apiError.code, message: apiError.message } };
  if (apiError.fields) body.error.fields = apiError.fields;

  res.status(apiError.status).json(body);
};

export const notFoundHandler = (_req, _res, next) => {
  next(ApiError.notFound('Route'));
};
