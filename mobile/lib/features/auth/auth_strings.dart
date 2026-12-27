abstract final class AuthStrings {
  static const tagline =
      'Shared trip expenses with proof. Every bill has a photo and a clear '
      'split.';
  static const signIn = 'Sign in';
  static const createAccount = 'Create account';
  static const signInButton = 'Sign in to TripLedger';
  static const createButton = 'Create TripLedger account';
  static const fullName = 'Full name';
  static const fullNameHint = 'Kshitiz';
  static const identifier = 'Email or phone';
  static const identifierHint = 'name@example.com';
  static const password = 'Password';
  static const passwordHint = 'At least 8 characters';
  static const forgotPassword = 'Forgot password?';
  static const useCode = 'Email me a code instead';
  static const usePassword = 'Use my password instead';
  static const codeMessage =
      'We will email a 6-digit code to the address on your account.';
  static const sendCode = 'Email me a code';
  static String codeSentMessage(String identifier) => identifier.contains('@')
      ? 'If $identifier has an account, a 6-digit code is on its way. It '
            'works for 10 minutes.'
      : 'If $identifier has an account with an email address, a 6-digit code '
            'is on its way there. It works for 10 minutes.';
  static const signInCode = '6-digit code';
  static const codeInvalid = 'Enter all 6 digits.';
  static const codeRefused =
      'That code is wrong or has expired. Check your latest email, or ask for '
      'a new code.';
  static const sendNewCode = 'Send a new code';
  static String sendNewCodeIn(int seconds) => 'Send a new code in $seconds s';
  static const changeAccount = 'Change email or phone';

  static const orContinueWith = 'or continue with';
  static const apple = 'Apple';
  static const google = 'Google';
  static const notConnected = 'This is not connected to a server yet.';
  static const permissionsNote =
      'Camera and location are asked for only when you add an expense.';

  static const nameMissing = 'Enter your name.';
  static const identifierMissing = 'Enter your email or phone.';
  static const identifierInvalid =
      'Enter a valid email, or a phone number such as 98765 43210.';
  static const passwordMissing = 'Enter your password.';
  static const passwordShort = 'Use at least 8 characters.';
  static const passwordsDiffer = 'The two passwords do not match.';

  static const resetTitle = 'Reset your password';
  static const resetMessage =
      'Enter the email or phone linked to your account and we will send a '
      'reset link.';
  static const sendLink = 'Send reset link';
  static const linkSentTitle = 'Check your messages';
  static String linkSentMessage(String identifier) =>
      'If an account uses $identifier, a reset link is on its way.';
  static const returnToSignIn = 'Return to sign in';

  static const newPasswordTitle = 'Set a new password';
  static const newPasswordMessage =
      'Choose a password you do not use anywhere else.';
  static const newPassword = 'New password';
  static const repeatPassword = 'Repeat new password';
  static const savePassword = 'Save new password';
  static const passwordSavedTitle = 'Password changed';
  static const passwordSavedMessage =
      'You can now sign in with your new password.';
  static const requestNewLink = 'Request a new link';

  static const verifyTitle = 'Verify your email';
  static String verifyMessage(String email) =>
      'We sent a 6-digit code to $email.';
  static const verifyButton = 'Verify email';
  static const noCode = "Didn't get a code?";
  static const resend = 'Resend';
  static const verifiedTitle = 'Email verified';
  static const verifiedMessage =
      'Your account is ready. You can now create trips and add expenses.';
  static const continueToApp = 'Continue to TripLedger';
}
