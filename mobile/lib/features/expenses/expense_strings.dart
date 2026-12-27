abstract final class ExpenseStrings {
  // ---- form
  static const addTitle = 'Add expense';
  static const draft = 'Draft';
  static const amount = 'Amount (₹)';
  static const description = 'Description';
  static const descriptionHint = 'Dinner at Old Manali';
  static const category = 'Category';
  static const paymentMethod = 'Paid with';
  static const evidence = 'Payment proof';
  static const required = 'Required';
  static const addPhoto = 'Take or choose a photo';
  static const addPhotoNote =
      'You cannot save without a photo of the bill or payment.';
  static const addAnother = 'Add another photo';
  static const removePhoto = 'Remove photo';
  static String photoNumber(int number) => 'Photo $number';
  static const camera = 'Camera';
  static const gallery = 'Gallery';
  static const attribution = 'Who paid';
  static const change = 'Change';
  static const paidBy = 'Paid by';
  static const addedBy = 'Added by';
  static const time = 'Time';
  static const save = 'Save expense';
  static const saveForConfirmation = 'Save and ask for confirmation';
  static const saved = 'Expense saved.';
  static const amountMissing = 'Enter an amount above ₹0.';
  static const amountTooLarge = 'This amount is too large.';
  static const descriptionMissing = 'Enter a description.';
  static const descriptionLong = 'Use 200 characters or fewer.';
  static const categoryMissing = 'Choose a category.';
  static const paymentMissing = 'Choose how it was paid.';
  static const photoMissing = 'Add at least one photo as proof.';
  static const checkForm = 'Some details are missing. Check the fields above.';
  static const offlineTitle = 'You are offline';
  static const offlineMessage =
      'Keep this in the offline queue and send it when you are connected.';
  static const saveToQueue = 'Save to offline queue';
  static const queued = 'Saved to the offline queue.';
  static const readOnly = 'You cannot add expenses to this trip.';
  static const readOnlyMessage = 'It is archived, so it can only be read.';

  // ---- photo
  static const photoTitle = 'Add a photo';
  static const photoSubtitle = 'Proof is needed for every expense';
  static const photoPrompt =
      'Photograph the bill, or choose a payment screenshot.';
  static const photoSource = 'Photo source';
  static const usePhoto = 'Use this photo';
  static const photoDetails = 'Photo details';
  static const size = 'Size';
  static const taken = 'Taken';
  static const unknownTime = 'Not known';
  static const photoContext =
      'Photo, place and time support the record. They are not a guarantee.';
  static const refusedTitle = 'No access to the camera or photos';
  static const refusedMessage =
      'Allow access in Settings, or use the other source below.';
  static const openSettings = 'Open Settings';
  static const photoFailed = 'This photo could not be opened. Try another one.';
  static const proofPhoto = 'Proof photo';

  // ---- payer
  static const payerTitle = 'Who paid?';
  static const payerSubtitle = 'The payer and the recorder can differ';
  static const payerNote =
      'If someone else paid and you are adding it for them, choose them under '
      '"Paid by". They may be asked to confirm.';
  static const paidByLong = 'Paid by';
  static const addedByLong = 'Added by';
  static const addedByNote = 'Set automatically. It can never be changed.';
  static const you = 'You';
  static const tripMember = 'Trip member';
  static const useThis = 'Use this payer';

  // ---- split
  static const splitTitle = 'Split and people';
  static String total(String amount) => 'Total: $amount';
  static const equal = 'Equal';
  static const amounts = 'Amounts';
  static const percent = 'Percent';
  static const splitEqually = 'Split equally';
  static const splitByAmount = 'Split by amount';
  static const splitByPercent = 'Split by percent';
  static String people(int count) => count == 1 ? '1 person' : '$count people';
  static String each(String amount) => '$amount each';
  static String eachBetween(String low, String high) => '$low to $high each';
  static const enterAmountFirst = 'Enter an amount to see the shares';
  static const splitNeedsWork = 'The shares do not add up yet';
  static const notIncluded = 'Not included';
  static const allocated = 'Allocated';
  static String left(String amount) => '$amount left to give out';
  static String over(String amount) => '$amount too much';
  static const applySplit = 'Use this split';
  static String shareOf(String name) => 'Share of $name';
  static String percentOf(String name) => 'Percent for $name';
  static const chooseSomeone = 'Choose at least one person.';

  // ---- location
  static const location = 'Place';
  static const locationChecking = 'Checking location';
  static const locationWhy = 'Save where this was spent?';
  static const locationWhyMessage =
      'TripLedger reads your location once, for this expense only. People in '
      'this trip can see it. It never tracks you.';
  static const useLocation = 'Use my location';
  static const typePlace = 'Type a place';
  static const skipLocation = 'Skip';
  static const finding = 'Finding your location';
  static const placeName = 'Place name';
  static const placeHint = 'Old Manali';
  static const usePlace = 'Use this place';
  static const refused = 'Location was not allowed. You can still save.';
  static const blocked =
      'Location is blocked for TripLedger. You can allow it in Settings, type '
      'a place, or save without one.';
  static const off =
      'Location is switched off on this phone. Type a place, or save without '
      'one.';
  static const failed =
      'Your location could not be found. Try again, type a place, or save '
      'without one.';
  static const noLocation = 'No place will be saved.';
  static const tryAgain = 'Try again';
  static const changePlace = 'Change';
  static String accuracy(int metres) => 'within $metres m';
  static const lowAccuracy = 'Low accuracy. Try again near a window.';
  static const unnamedPlace = 'GPS position';

  // ---- duplicate
  static const duplicateTitle = 'Is this a duplicate?';
  static const duplicateMessage =
      'An expense with the same amount and category was added within a day.';
  static const saveAnyway = 'Save anyway';
  static const goBack = 'Go back and check';
}
