import sharp from 'sharp';

const solid = (format, { width = 40, height = 30 } = {}) =>
  sharp({ create: { width, height, channels: 3, background: '#c0392b' } })
    .toFormat(format)
    .toBuffer();

export const jpegBuffer = (options) => solid('jpeg', options);
export const pngBuffer = (options) => solid('png', options);
export const webpBuffer = (options) => solid('webp', options);

/**
 * A JPEG carrying the two things an uploaded photo must be stripped of: a GPS
 * position and a capture time. Used to prove re-encoding removes the first and
 * that the second is read out before it goes.
 */
export const jpegWithExifAndGps = async ({
  dateTimeOriginal = '2026:12:26 20:42:00',
  latitude = '32/1 15/1 10/1',
} = {}) => {
  const base = await jpegBuffer();
  return sharp(base)
    .withExif({
      IFD0: { Software: 'trip-expense-tests' },
      IFD2: { DateTimeOriginal: dateTimeOriginal },
      IFD3: { GPSLatitudeRef: 'N', GPSLatitude: latitude },
    })
    .jpeg()
    .toBuffer();
};
