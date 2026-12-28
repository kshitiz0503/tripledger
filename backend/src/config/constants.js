export const API_PREFIX = '/api/v1';

export const CATEGORIES = ['food', 'stay', 'travel', 'activities', 'other'];
export const PAYMENT_METHODS = ['upi', 'cash', 'card'];
export const SPLIT_METHODS = ['equal', 'amount', 'percent'];
export const EXPENSE_STATUSES = ['pending', 'confirmed', 'disputed', 'recorded'];
export const MEMBER_ROLES = ['admin', 'member'];
export const MEMBER_STATUSES = ['active', 'left'];
export const ATTACHMENT_SOURCES = ['camera', 'gallery'];
export const LOCATION_SOURCES = ['gps', 'manual', 'none'];
export const SETTLEMENT_STATUSES = ['recorded', 'cancelled'];
export const HISTORY_ACTIONS = [
  'created',
  'edited',
  'confirmed',
  'disputed',
  'commented',
  'deleted',
];
export const TRIP_STATUSES = ['active', 'past', 'archived'];
export const DISPUTE_REASONS = ['wrong_amount', 'not_payer', 'duplicate', 'other'];

export const NOTIFICATION_TYPES = [
  'expense_added',
  'expense_edited',
  'expense_confirmed',
  'expense_disputed',
  'expense_commented',
  'expense_deleted',
  'settlement_recorded',
  'settlement_cancelled',
  'member_added',
  'member_joined',
  'member_left',
  'member_promoted',
  'member_removed',
  'trip_archived',
];

export const ALLOWED_IMAGE_FORMATS = ['jpeg', 'png', 'webp'];
export const IMAGE_FORMAT_MIME = {
  jpeg: 'image/jpeg',
  png: 'image/png',
  webp: 'image/webp',
};

export const LIMITS = Object.freeze({
  JSON_BODY_BYTES: 100 * 1024,
  UPLOAD_BYTES: 10 * 1024 * 1024,
  // Pixel caps. 50 MP of input, and stored photos capped to 2000px on the long edge.
  MAX_INPUT_PIXELS: 50_000_000,
  MAX_IMAGE_DIMENSION: 10_000,
  STORED_IMAGE_MAX_EDGE: 2000,
  PAGE_LIMIT_DEFAULT: 20,
  PAGE_LIMIT_MAX: 100,
  // Keeps `amount * basisPoints` inside Number.MAX_SAFE_INTEGER in percent splits.
  MAX_AMOUNT_PAISE: 100_000_000_000,
  SEARCH_MAX_LENGTH: 100,
  DESCRIPTION_MAX_LENGTH: 200,
  REASON_MAX_LENGTH: 500,
  NAME_MAX_LENGTH: 80,
  ADDRESS_MAX_LENGTH: 200,
  PASSWORD_MIN_LENGTH: 8,
  PASSWORD_MAX_LENGTH: 128,
  INVITE_CODE_LENGTH: 10,
  INVITE_DEFAULT_EXPIRY_DAYS: 7,
  INVITE_MAX_EXPIRY_DAYS: 90,
  INVITE_DEFAULT_MAX_USES: 20,
  INVITE_MAX_USES: 200,
  ATTACHMENT_ORPHAN_DAYS: 7,
  MAX_SPLIT_PARTICIPANTS: 100,
  MAX_ATTACHMENTS_PER_EXPENSE: 10,
  GEOCODE_CACHE_PRECISION: 4,
  // Six digits is a million combinations, which is only safe because a code
  // dies after this many wrong guesses and after a few minutes.
  LOGIN_CODE_DIGITS: 6,
  LOGIN_CODE_TTL_MINUTES: 10,
  LOGIN_CODE_MAX_ATTEMPTS: 5,
  // Stops a mailbox being flooded by repeated "send me a code" taps.
  LOGIN_CODE_RESEND_SECONDS: 60,
});

export const CURRENCY_PATTERN = /^[A-Z]{3}$/;
export const OBJECT_ID_PATTERN = /^[0-9a-fA-F]{24}$/;
