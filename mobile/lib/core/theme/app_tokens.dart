import 'package:flutter/widgets.dart';

/// Spacing on the 4 / 8 px scale.
abstract final class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double section = 32;
  static const double page = 16;
}

abstract final class AppRadius {
  static const sm = BorderRadius.all(Radius.circular(6));
  static const thumbnail = BorderRadius.all(Radius.circular(8));
  static const control = BorderRadius.all(Radius.circular(12));
  static const card = BorderRadius.all(Radius.circular(16));
  static const sheet = BorderRadius.vertical(top: Radius.circular(16));
  static const full = BorderRadius.all(Radius.circular(9999));
}

abstract final class AppSize {
  /// Smallest allowed touch area.
  static const double touch = 48;
  static const double amountField = 52;
  static const double thumbnail = 44;
  static const double avatarSm = 28;
  static const double avatarMd = 36;
  static const double logo = 44;
  static const double statePanelIcon = 56;
  static const double iconSm = 14;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;

  /// Content stops growing at this width on tablets.
  static const double maxContent = 600;
}

abstract final class AppMotion {
  static const stateChange = Duration(milliseconds: 120);
  static const surfaceEnter = Duration(milliseconds: 240);
  static const surfaceExit = Duration(milliseconds: 160);
  static const enterCurve = Cubic(0.2, 0, 0, 1);
  static const exitCurve = Cubic(0.3, 0, 1, 1);
}

extension LargeText on BuildContext {
  /// Above this text size, side-by-side content is stacked instead.
  bool get isLargeText => MediaQuery.textScalerOf(this).scale(1) > 1.4;
}
