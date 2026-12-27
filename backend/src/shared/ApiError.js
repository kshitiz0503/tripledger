/**
 * The single error type in the codebase. Every failing path throws one of these;
 * `errorHandler` is the only place that turns one into a response body.
 */
export class ApiError extends Error {
  constructor(status, code, message, fields) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
    this.fields = fields;
  }

  static validation(message = 'Check the highlighted fields.', fields) {
    return new ApiError(400, 'VALIDATION_ERROR', message, fields);
  }

  static splitMismatch(message) {
    return new ApiError(400, 'SPLIT_MISMATCH', message);
  }

  static reasonRequired(message = 'Give a reason for this change.') {
    return new ApiError(400, 'REASON_REQUIRED', message, { reason: 'Required' });
  }

  static unauthenticated(message = 'Sign in to continue.') {
    return new ApiError(401, 'UNAUTHENTICATED', message);
  }

  static forbidden() {
    return new ApiError(403, 'FORBIDDEN', 'You are not allowed to do this.');
  }

  static notFound(what = 'Item') {
    return new ApiError(404, 'NOT_FOUND', `${what} not found.`);
  }

  static conflict(message) {
    return new ApiError(409, 'CONFLICT', message);
  }

  static inviteExpired(message = 'This invite has expired or was revoked.') {
    return new ApiError(410, 'INVITE_EXPIRED', message);
  }

  static fileTooLarge(message = 'Photos must be 10 MB or smaller.') {
    return new ApiError(413, 'FILE_TOO_LARGE', message);
  }

  static unsupportedFile(message = 'Upload a JPEG, PNG or WebP image.') {
    return new ApiError(415, 'UNSUPPORTED_FILE', message);
  }

  static rateLimited(message = 'Too many requests. Try again in a little while.') {
    return new ApiError(429, 'RATE_LIMITED', message);
  }

  static server(message = 'Something went wrong. Please try again.') {
    return new ApiError(500, 'SERVER_ERROR', message);
  }
}
