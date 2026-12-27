/**
 * Models are never serialised directly. Every field in a response body is
 * listed here by hand, so `passwordHash` has no path to a client.
 */
export const presentUserBasic = (user) => ({
  id: user._id.toString(),
  name: user.name,
  email: user.email ?? null,
});

export const presentProfile = (user) => ({
  id: user._id.toString(),
  name: user.name,
  email: user.email ?? null,
  phone: user.phone ?? null,
  preferences: {
    pushEnabled: user.preferences?.pushEnabled ?? true,
    askLocation: user.preferences?.askLocation ?? true,
    currency: user.preferences?.currency ?? 'INR',
  },
});

export const presentContact = (user) => ({
  id: user._id.toString(),
  name: user.name,
});

/** The `{ id, name }` shape embedded in expenses, balances and settlements. */
export const presentPerson = (user) => ({
  id: user._id.toString(),
  name: user.name,
});
