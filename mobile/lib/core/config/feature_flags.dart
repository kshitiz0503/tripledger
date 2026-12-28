import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the app offers.
///
/// The first group has no place in the API yet and is off in the app. The
/// second group is in API.md but not built in the backend, so it works with
/// sample data and is hidden with the real API.
class FeatureFlags {
  const FeatureFlags({
    this.emailVerification = false,
    this.socialSignIn = false,
    this.settlementConfirmation = false,
    this.reminders = false,
    this.detailedPrivacySwitches = false,
    this.declineInvite = false,
    this.deleteAccount = false,
    this.push = false,
    this.passwordReset = true,
    this.history = true,
    this.notifications = true,
    this.reportExport = true,
  });

  /// The backend as of 28 Dec 2026. Remove a line when its endpoint is built.
  const FeatureFlags.currentApi()
    : this(
        passwordReset: false, // 5, 6
        reportExport: false, // 46
      );

  const FeatureFlags.all()
    : this(
        emailVerification: true,
        socialSignIn: true,
        settlementConfirmation: true,
        reminders: true,
        detailedPrivacySwitches: true,
        declineInvite: true,
        deleteAccount: true,
        push: true,
      );

  final bool emailVerification;
  final bool socialSignIn;

  /// Confirming or disputing a repayment, and attaching its receipt.
  final bool settlementConfirmation;
  final bool reminders;
  final bool detailedPrivacySwitches;
  final bool declineInvite;
  final bool deleteAccount;

  /// Messages while the app is closed. Needs Firebase and endpoints 51 and 52.
  final bool push;

  final bool passwordReset;

  /// Change history and comments.
  final bool history;

  /// The list inside the app, its count, and muting a trip.
  final bool notifications;
  final bool reportExport;
}

final featureFlagsProvider = Provider<FeatureFlags>(
  (ref) => const FeatureFlags(),
);
