import { signedAttachmentUrl } from '../../shared/crypto.js';

/** `storageKey` is absent by design; it is never part of any response. */
export const presentAttachment = (attachment) => ({
  id: attachment._id.toString(),
  source: attachment.source,
  mimeType: attachment.mimeType,
  size: attachment.size,
  uploadedAt: attachment.createdAt.toISOString(),
});

/** The `{ id, source }` shape embedded in an expense. */
export const presentAttachmentRef = (attachment) => ({
  id: attachment._id.toString(),
  source: attachment.source,
});

export const presentSignedUrl = ({ url, expiresAt }) => ({
  url,
  expiresAt: expiresAt.toISOString(),
});

/** A trip's cover, with a link anyone holding it can open for ten minutes. */
export const presentCover = (attachment) => {
  if (!attachment) return null;

  const id = attachment._id.toString();
  const { url, expiresAt } = signedAttachmentUrl(id);

  return { id, url, expiresAt: expiresAt.toISOString() };
};
