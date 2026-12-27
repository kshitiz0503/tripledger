abstract final class ProfileStrings {
  static const title = 'Profile and settings';
  static const loading = 'Loading your profile';
  static const error = 'Could not load your profile';
  static const editName = 'Edit name';
  static const name = 'Name';
  static const saveName = 'Save name';
  static const nameMissing = 'Enter your name.';
  static const nameSaved = 'Name updated.';
  static const proof = 'Proof and location';
  static const askLocation = 'Offer to save the place';
  static const askLocationNote =
      'When you add an expense, read your location once. You can always '
      'skip it.';
  static const photoFact = 'A photo is always required';
  static const photoFactNote = 'Every expense needs proof of payment.';
  static const currency = 'Currency';
  static const rupees = 'Indian rupee (₹)';
  static const more = 'More';
  static const notifications = 'Notifications';
  static const queue = 'Offline queue';
  static const privacy = 'Account and privacy';
  static const privacyNote = 'Notifications, password and your data';
  static const licences = 'Open-source licences';
  static const signOut = 'Sign out';
  static const signOutTitle = 'Sign out and lose the queue?';
  static String signOutMessage(int count) =>
      '${count == 1 ? '1 item has' : '$count items have'} not been sent. '
      'Signing out removes ${count == 1 ? 'it' : 'them'} from this phone.';
  static const gallery = 'Open gallery';

  static const privacyTitle = 'Account and privacy';
  static const privacySubtitle = 'Notifications, password and your data';
  static const push = 'Push notifications';
  static const pushNote =
      'New expenses, confirmations, disputes and repayments.';
  static const security = 'Security';
  static const changePassword = 'Change password';
  static const data = 'What other people see';
  static const dataName = 'Your name';
  static const dataNameNote = 'Shown to everyone in your trips.';
  static const dataPlace = 'Places and photos you add';
  static const dataPlaceNote = 'Shown only to members of that trip.';
  static const dataContact = 'Your email and phone';
  static const dataContactNote = 'Not shown to other members.';

  static const detailed = 'Separate settings';
  static const disputes = 'Expense disputes';
  static const disputesNote = 'An alert when an expense is disputed';
  static const repayments = 'Repayments';
  static const repaymentsNote = 'When someone records a repayment';
  static const newProof = 'New expenses';
  static const newProofNote = 'A daily summary of new expenses';
  static const sharePins = 'Share GPS pins';
  static const sharePinsNote = 'Visible to members of the trip';
  static const maskEmail = 'Hide email on invites';
  static const maskEmailNote = 'Show only your name';
  static const deletion = 'Delete account';
  static const deletionNote =
      'Close your account and remove your personal details.';
  static const notConnected = 'This is not connected to a server yet.';

  static const passwordTitle = 'Change password';
  static const passwordNote = 'This signs you out on all your other devices.';
  static const currentPassword = 'Current password';
  static const newPassword = 'New password';
  static const repeatPassword = 'Repeat new password';
  static const savePassword = 'Save new password';
  static const passwordSaved = 'Password changed.';
}
