import { respond, respondNoContent } from '../../shared/respond.js';
import { presentAttachment, presentSignedUrl } from './attachment.presenter.js';
import * as attachmentService from './attachment.service.js';

export const upload = async (req, res) => {
  const attachment = await attachmentService.upload({
    trip: req.trip,
    userId: req.user.id,
    file: req.file,
    source: req.valid.body.source,
    capturedAt: req.valid.body.capturedAt,
  });
  respond(res, 201, presentAttachment(attachment));
};

export const signedUrl = async (req, res) => {
  const result = await attachmentService.signedUrlFor({
    attachmentId: req.valid.params.attachmentId,
    userId: req.user.id,
  });
  respond(res, 200, presentSignedUrl(result));
};

/** The only response in the API that is bytes instead of the JSON envelope. */
export const file = async (req, res) => {
  const { attachment, body } = await attachmentService.readSignedFile({
    attachmentId: req.valid.params.attachmentId,
    expires: req.valid.query.expires,
    signature: req.valid.query.signature,
  });

  res.setHeader('Content-Type', attachment.mimeType);
  res.setHeader('Content-Length', String(body.length));
  res.setHeader('Cache-Control', 'private, no-store');
  res.status(200).end(body);
};

export const remove = async (req, res) => {
  await attachmentService.remove({
    attachmentId: req.valid.params.attachmentId,
    userId: req.user.id,
  });
  respondNoContent(res);
};
