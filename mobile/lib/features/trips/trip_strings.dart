abstract final class TripStrings {
  static String welcome(String name) => 'Welcome back, $name';
  static const yourTrips = 'Your trips';
  static String yourTripsCount(int count) => 'Your trips ($count)';
  static const newTrip = 'New trip';
  static const archivedTrips = 'Archived trips';
  static const netAcrossTrips = 'Your net position across trips';
  static const settleUp = 'Settle up';
  static const confirmed = 'Confirmed';
  static const pending = 'Pending';
  static const disputed = 'Disputed';
  static const allConfirmed = 'All confirmed';
  static const noExpenses = 'No expenses yet';
  static const past = 'Past';
  static const archived = 'Archived';
  static const toConfirm = 'Waiting for you to confirm';
  static const loadingTrips = 'Loading your trips';
  static const tripsError = 'Could not load your trips';
  static const noTripsTitle = 'No trips yet';
  static const noTripsMessage =
      'Create a trip to start sharing expenses, or join one with an invite.';
  static const createTrip = 'Create trip';
  static const joinWithInvite = 'Join with an invite';
  static const muteTitle = 'Mute this trip';
  static const muteMessage =
      'Only for you. You are still told about disputes on your expenses, and '
      'when you need to confirm one.';
  static const inviteLinkOrCode = 'Invite link or code';
  static const inviteCodeInvalid = 'Paste the whole link, or type the code.';
  static const openInvite = 'Open invite';
  static String friends(int count) =>
      count == 1 ? '1 member' : '$count members';

  static const chooseTripTitle = 'Choose a trip';
  static const chooseTripMessage = 'This page shows one trip at a time.';

  static const createSubtitle = 'Add the details, then invite your group';
  static const tripName = 'Trip name';
  static const tripNameHint = 'Manali Trip 2026';
  static const destination = 'Destination';
  static const destinationHint = 'Manali, Himachal Pradesh';
  static const startDate = 'Start date';
  static const endDate = 'End date';
  static const currency = 'Currency';
  static const rupees = 'Indian rupee (₹)';
  static const coverTitle = 'Trip photo';
  static const coverNote =
      'Everyone in the trip sees it, and so does anyone with an invite link.';
  static const coverChoose = 'Choose a photo';
  static const coverChange = 'Change photo';
  static const coverRemove = 'Remove photo';
  static const coverGallery = 'Choose from gallery';
  static const coverCamera = 'Take a photo';
  static const coverRefused = 'Allow access to photos in Settings first.';
  static const coverFailed = 'This photo could not be opened. Try another one.';
  static String createdWithProblem(String problem) =>
      'The trip was created, but something was not added. $problem';
  static const proofTitle = 'A photo is always required';
  static const proofMessage =
      'Nobody can save an expense without a photo of the bill or payment.';
  static const confirmRule = 'Ask payers to confirm';
  static const confirmRuleMessage =
      'When someone records an expense for another person, that person '
      'confirms they paid.';
  static const addPeople = 'Add people from earlier trips';
  static const addPeopleLater =
      'You can invite anyone else with a link after the trip is created.';
  static const createAndInvite = 'Create trip and invite';
  static const nameMissing = 'Enter a trip name.';
  static const destinationMissing = 'Enter a destination.';
  static const startMissing = 'Choose a start date.';
  static const endMissing = 'Choose an end date.';
  static const endBeforeStart = 'Must be on or after the start date.';

  static const loadingTrip = 'Loading the trip';
  static const tripError = 'Could not load this trip';
  static const trip = 'Trip';
  static const totalExpenses = 'Total trip expenses';
  static const yourShare = 'Your share';
  static const youAreOwed = 'You are owed';
  static const youOwe = 'You owe';
  static const settled = 'You are settled';
  static const reports = 'Trip reports';
  static const reportsHint = 'PDF and Excel';
  static const reportsHintNoExport = 'Totals and shares';
  static const queue = 'Offline queue';
  static String queueHint(int count) =>
      count == 0 ? 'Nothing waiting' : '$count waiting';
  static String members(int count) => 'Members ($count)';
  static const manageMembers = 'Manage members';
  static const viewMembers = 'View members';
  static const recentExpenses = 'Recent expenses';
  static const fullTimeline = 'Full timeline';
  static const noExpensesMessage =
      'Add the first bill with a photo to start the shared record.';
  static const addFirst = 'Add first expense';
  static const map = 'Open expense map';
  static const notifications = 'Notifications';
  static const settings = 'Trip settings';
  static const archivedNote =
      'This trip is archived. You can read everything, but not change it.';

  static const generalDetails = 'General details';
  static const saveChanges = 'Save trip changes';
  static const saved = 'Trip details updated.';
  static const membersAndRules = 'Members and rules';
  static const manageRoles = 'Manage members and roles';
  static const tripActions = 'Trip actions';
  static const leaveTrip = 'Leave trip';
  static const archiveTrip = 'Archive trip';
  static String archiveTitle(String name) => 'Archive $name?';
  static const archiveMessage =
      'It moves to your archive and becomes read only for everyone. No '
      'expense, photo or repayment is erased.';
  static const adminOnlyNote = 'Only an admin can change these details.';
}
