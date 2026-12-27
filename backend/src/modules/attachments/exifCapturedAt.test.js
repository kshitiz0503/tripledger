import sharp from 'sharp';
import { describe, expect, it } from 'vitest';
import { jpegWithExifAndGps } from '../../../tests/helpers/images.js';
import { readExifCapturedAt } from './exifCapturedAt.js';

const exifOf = async (buffer) => (await sharp(buffer).metadata()).exif;

describe('readExifCapturedAt', () => {
  it('reads DateTimeOriginal out of a real photo', async () => {
    const exif = await exifOf(await jpegWithExifAndGps());

    expect(readExifCapturedAt(exif)?.toISOString()).toBe('2026-12-26T20:42:00.000Z');
  });

  it('returns null when the photo carries no EXIF at all', async () => {
    const plain = await sharp({
      create: { width: 8, height: 8, channels: 3, background: '#000' },
    })
      .jpeg()
      .toBuffer();

    expect(readExifCapturedAt(await exifOf(plain))).toBeNull();
  });

  it.each([
    ['not a buffer', 'II*\0'],
    ['empty', Buffer.alloc(0)],
    ['too short', Buffer.from('II*')],
    ['an unknown byte order', Buffer.concat([Buffer.from('XX'), Buffer.alloc(32)])],
    [
      'an IFD offset past the end',
      Buffer.concat([Buffer.from('II*\0'), Buffer.from([255, 255, 0, 0])]),
    ],
    [
      'a truncated entry',
      Buffer.concat([Buffer.from('II*\0'), Buffer.from([8, 0, 0, 0]), Buffer.from([2, 0, 3, 0])]),
    ],
  ])('returns null for %s instead of throwing', (_label, input) => {
    expect(readExifCapturedAt(input)).toBeNull();
  });

  it('returns null for an unparseable date value', async () => {
    const exif = await exifOf(await jpegWithExifAndGps({ dateTimeOriginal: 'not-a-date-at-all' }));

    expect(readExifCapturedAt(exif)).toBeNull();
  });

  it('survives random bytes', () => {
    for (let seed = 0; seed < 200; seed += 1) {
      const bytes = Buffer.alloc(64);
      for (let index = 0; index < bytes.length; index += 1) {
        bytes[index] = (seed * 31 + index * 17) % 256;
      }
      bytes.write(seed % 2 === 0 ? 'II' : 'MM', 0, 'ascii');

      expect(() => readExifCapturedAt(bytes)).not.toThrow();
    }
  });
});
