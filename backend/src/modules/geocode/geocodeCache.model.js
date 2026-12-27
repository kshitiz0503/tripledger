import mongoose from 'mongoose';

const geocodeCacheSchema = new mongoose.Schema(
  {
    // Coordinates rounded to 4 decimals, about 11 m, so nearby expenses in the
    // same place share one lookup.
    key: { type: String, required: true },
    address: { type: String, required: true },
  },
  {
    timestamps: { createdAt: true, updatedAt: false },
    versionKey: false,
    collection: 'geocodeCache',
  },
);

geocodeCacheSchema.index({ key: 1 }, { unique: true });

export const GeocodeCache = mongoose.model('GeocodeCache', geocodeCacheSchema);
