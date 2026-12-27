/**
 * Reads the capture time out of a photo's EXIF block, which sharp hands over as
 * raw TIFF bytes. Every read is bounds-checked and any malformed structure
 * returns null, because this parses attacker-supplied bytes: a photo with a
 * broken header must be refused or ignored, never crash the upload.
 *
 * The result is untrusted context, not proof. See `capturedAtSource`.
 */
const TAG_DATE_TIME = 0x0132;
const TAG_EXIF_IFD_POINTER = 0x8769;
const TAG_DATE_TIME_ORIGINAL = 0x9003;
const TAG_DATE_TIME_DIGITIZED = 0x9004;

const TYPE_ASCII = 2;
const ENTRY_BYTES = 12;
// 'YYYY:MM:DD HH:MM:SS' plus the terminating NUL.
const DATE_BYTES = 20;
const EXIF_DATE = /^(\d{4}):(\d{2}):(\d{2}) (\d{2}):(\d{2}):(\d{2})$/;

// sharp hands back the JPEG APP1 payload, which begins with `Exif\0\0`. Every
// offset inside the block is relative to the TIFF header that follows it, so the
// prefix has to go before anything is read.
const EXIF_PREFIX = Buffer.from('Exif\0\0', 'latin1');

const tiffBlock = (buffer) =>
  buffer.subarray(0, EXIF_PREFIX.length).equals(EXIF_PREFIX)
    ? buffer.subarray(EXIF_PREFIX.length)
    : buffer;

const reader = (buffer) => {
  const order = buffer.toString('ascii', 0, 2);
  if (order !== 'II' && order !== 'MM') return null;
  const little = order === 'II';

  return {
    length: buffer.length,
    u16: (at) =>
      at >= 0 && at + 2 <= buffer.length
        ? little
          ? buffer.readUInt16LE(at)
          : buffer.readUInt16BE(at)
        : null,
    u32: (at) =>
      at >= 0 && at + 4 <= buffer.length
        ? little
          ? buffer.readUInt32LE(at)
          : buffer.readUInt32BE(at)
        : null,
    ascii: (at, length) =>
      at >= 0 && at + length <= buffer.length ? buffer.toString('ascii', at, at + length) : null,
  };
};

const toDate = (value) => {
  const match = EXIF_DATE.exec(value.replace(/\0+$/, '').trim());
  if (!match) return null;

  const [, year, month, day, hour, minute, second] = match.map(Number);
  // EXIF carries no time zone, so this is read as UTC and flagged untrusted.
  const date = new Date(Date.UTC(year, month - 1, day, hour, minute, second));
  return Number.isNaN(date.getTime()) ? null : date;
};

const readAsciiTag = (read, entryAt) => {
  if (read.u16(entryAt + 2) !== TYPE_ASCII) return null;

  const count = read.u32(entryAt + 4);
  if (count === null || count < DATE_BYTES - 1) return null;

  const at = count <= 4 ? entryAt + 8 : read.u32(entryAt + 8);
  if (at === null) return null;

  const raw = read.ascii(at, DATE_BYTES - 1);
  return raw === null ? null : toDate(raw);
};

const scanIfd = (read, ifdAt, wanted) => {
  const count = read.u16(ifdAt);
  if (count === null) return { found: null, exifIfdAt: null };

  let found = null;
  let exifIfdAt = null;

  for (let index = 0; index < count; index += 1) {
    const entryAt = ifdAt + 2 + index * ENTRY_BYTES;
    if (entryAt + ENTRY_BYTES > read.length) break;

    const tag = read.u16(entryAt);
    if (tag === null) break;

    if (tag === TAG_EXIF_IFD_POINTER) exifIfdAt = read.u32(entryAt + 8);
    if (!found && wanted.includes(tag)) found = readAsciiTag(read, entryAt);
  }

  return { found, exifIfdAt };
};

export const readExifCapturedAt = (exif) => {
  if (!Buffer.isBuffer(exif) || exif.length < 8) return null;

  try {
    const tiff = tiffBlock(exif);
    const read = reader(tiff);
    if (!read) return null;

    const ifd0At = read.u32(4);
    if (ifd0At === null || ifd0At + 2 > tiff.length) return null;

    const ifd0 = scanIfd(read, ifd0At, [TAG_DATE_TIME]);

    if (ifd0.exifIfdAt !== null && ifd0.exifIfdAt + 2 <= exif.length) {
      const exifIfd = scanIfd(read, ifd0.exifIfdAt, [
        TAG_DATE_TIME_ORIGINAL,
        TAG_DATE_TIME_DIGITIZED,
      ]);
      if (exifIfd.found) return exifIfd.found;
    }

    return ifd0.found;
  } catch {
    return null;
  }
};
