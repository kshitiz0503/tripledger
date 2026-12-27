abstract final class MemberStrings {
  static const title = 'Trip members';
  static String subtitle(String trip, int count) => '$trip · $count active';
  static const loading = 'Loading members';
  static const error = 'Could not load the members';
  static const membersAndRoles = 'Members and roles';
  static const invite = 'Invite';
  static const admin = 'Admin';
  static const member = 'Member';
  static const left = 'Left the trip';
  static String you(String name) => '$name (You)';
  static String owes(String amount) => 'Owes $amount';
  static String owed(String amount) => 'Gets back $amount';
  static const settled = 'Settled';
  static String manage(String name) => 'Manage $name';
  static const makeAdmin = 'Make admin';
  static const makeMember = 'Change to member';
  static const remove = 'Remove from trip';
  static String removeTitle(String name) => 'Remove $name?';
  static const removeMessage =
      'Their past expenses, shares and any unpaid balance stay in the trip. '
      'They can no longer open it or add expenses.';
  static const removeButton = 'Remove member';
  static String leaveTitle(String trip) => 'Leave $trip?';
  static const leaveSettled =
      'The expenses you added stay in the trip. You will not be able to open '
      'it unless you are invited again.';
  static String leaveUnsettled(String balance) =>
      'Your balance is $balance, and it stays in the trip after you leave. '
      'The expenses you added stay too.';
  static const leave = 'Leave trip';
  static String leaveNamed(String trip) => 'Leave $trip';

  static const activeInvites = 'Active invite links';
  static const noInvites = 'No active links. Create one to invite people.';
  static String expires(String date) => 'Expires $date';
  static const revoke = 'Revoke';
  static const revokeTitle = 'Revoke this invite link?';
  static const revokeMessage =
      'Nobody can join with it any more. People who already joined stay.';
  static const revokeButton = 'Revoke link';

  static const inviteTitle = 'Invite people';
  static const inviteLoading = 'Loading invites';
  static const inviteError = 'Could not load the invites';
  static const scan = 'Scan to join';
  static const qrLabel = 'QR code with the invite link';
  static const shareLink = 'Share invite link';
  static const copyLink = 'Copy link';
  static const copied = 'Link copied.';
  static const createLink = 'Create invite link';
  static const linkNote =
      'Anyone with this link can join the trip until it expires.';
  static String shareText(String trip, String url) =>
      'Join "$trip" on TripLedger: $url';
  static const earlierTrips = 'People from your earlier trips';
  static const noContacts = 'Everyone from your earlier trips is already here.';
  static const add = 'Add';
  static String added(String name) => '$name was added.';
  static const openTrip = 'Open trip';

  static const invitation = 'Trip invitation';
  static const invitationLoading = 'Loading the invitation';
  static const invitationError = 'Could not load the invitation';
  static String invitedBy(String name) => 'Invited by $name';
  static const proofRequired = 'A photo is required for every expense';
  static const accept = 'Accept and join trip';
  static const signInToJoin = 'Sign in to join';
  static const decline = 'Decline invitation';
  static const expiredTitle = 'This invite no longer works';
  static const expiredMessage =
      'It has expired or an admin cancelled it. Ask someone in the trip for a '
      'new link.';
  static const requestNew = 'Request new invite';
  static const invalidTitle = 'Invite not found';
  static const invalidMessage =
      'We could not match this code to a trip. Check that you copied the '
      'whole link.';
  static const joinedTitle = 'You are already in this trip';
  static const joinedMessage = 'Open it from your list of trips.';
  static const returnHome = 'Return to home';
}
