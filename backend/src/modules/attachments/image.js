import sharp from 'sharp';
import { ALLOWED_IMAGE_FORMATS, IMAGE_FORMAT_MIME, LIMITS } from '../../config/constants.js';
import { ApiError } from '../../shared/ApiError.js';
import { readExifCapturedAt } from './exifCapturedAt.js';

const open = (buffer) => sharp(buffer, { limitInputPixels: LIMITS.MAX_INPUT_PIXELS });

/**
 * Decides whether the bytes really are an image, reads the capture time out of
 * the metadata, then re-encodes. The re-encode is what strips EXIF — including
 * GPS — and what guarantees nothing disguised as a photo survives, since sharp
 * only copies metadata when asked to.
 */
export const processImage = async (buffer) => {
  let metadata;
  try {
    metadata = await open(buffer).metadata();
  } catch {
    throw ApiError.unsupportedFile();
  }

  if (!ALLOWED_IMAGE_FORMATS.includes(metadata.format)) throw ApiError.unsupportedFile();
  if (!metadata.width || !metadata.height) throw ApiError.unsupportedFile();
  if (metadata.width > LIMITS.MAX_IMAGE_DIMENSION || metadata.height > LIMITS.MAX_IMAGE_DIMENSION) {
    throw ApiError.unsupportedFile(
      `Photos must be no more than ${LIMITS.MAX_IMAGE_DIMENSION} pixels on a side.`,
    );
  }

  const capturedAt = readExifCapturedAt(metadata.exif);

  let body;
  try {
    body = await open(buffer)
      // `rotate()` with no argument applies the EXIF orientation before that
      // orientation is dropped, so the stored photo is the right way up.
      .rotate()
      .resize({
        width: LIMITS.STORED_IMAGE_MAX_EDGE,
        height: LIMITS.STORED_IMAGE_MAX_EDGE,
        fit: 'inside',
        withoutEnlargement: true,
      })
      .toFormat(metadata.format)
      .toBuffer();
  } catch {
    throw ApiError.unsupportedFile();
  }

  return {
    body,
    format: metadata.format,
    mimeType: IMAGE_FORMAT_MIME[metadata.format],
    size: body.length,
    capturedAt,
  };
};
