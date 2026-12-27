import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Keeps a page's main button at the bottom of the screen, always in view,
/// while the page scrolls above it.
///
/// Put it anywhere inside the children of an `AppScreen`. Messages about the
/// action, such as errors, belong in it too, so they are seen beside the button.
class PinnedFooter extends StatefulWidget {
  const PinnedFooter({required this.children, super.key});

  final List<Widget> children;

  @override
  State<PinnedFooter> createState() => _PinnedFooterState();
}

class _PinnedFooterState extends State<PinnedFooter> {
  FooterSlot? _slot;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _slot = context.dependOnInheritedWidgetOfExactType<_SlotScope>()?.slot;
    _slot?._show(this, widget.children);
  }

  @override
  void didUpdateWidget(PinnedFooter old) {
    super.didUpdateWidget(old);
    _slot?._show(this, widget.children);
  }

  @override
  void dispose() {
    _slot?._remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Carries the footer from inside a page to the bottom of its screen.
class FooterSlot extends ValueNotifier<List<Widget>?> {
  FooterSlot() : super(null);

  Object? _owner;
  bool _disposed = false;

  void _show(Object owner, List<Widget> children) {
    _owner = owner;
    _later(() {
      if (_owner == owner) value = children;
    });
  }

  void _remove(Object owner) => _later(() {
    if (_owner != owner) return;
    _owner = null;
    value = null;
  });

  /// The page is still being built, so the footer changes just after it.
  void _later(VoidCallback change) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) change();
      });

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _SlotScope extends InheritedWidget {
  const _SlotScope({required this.slot, required super.child});

  final FooterSlot slot;

  @override
  bool updateShouldNotify(_SlotScope old) => slot != old.slot;
}

/// A screen with room for a [PinnedFooter] at the bottom.
class FooterScaffold extends StatefulWidget {
  const FooterScaffold({required this.body, super.key});

  final Widget body;

  @override
  State<FooterScaffold> createState() => _FooterScaffoldState();
}

class _FooterScaffoldState extends State<FooterScaffold> {
  final _slot = FooterSlot();

  @override
  void dispose() {
    _slot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SlotScope(
    slot: _slot,
    child: ValueListenableBuilder(
      valueListenable: _slot,
      // The body is passed as it is, so it keeps its scroll position.
      child: widget.body,
      builder: (context, footer, body) => Scaffold(
        body: body,
        // In this slot, brief messages appear above the footer, not over it.
        bottomNavigationBar: footer == null ? null : _Bar(footer),
      ),
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.children);

  final List<Widget> children;

  /// With large text and long messages the footer scrolls instead of covering
  /// the page.
  static const _maxShare = 0.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final room = MediaQuery.sizeOf(context).height - keyboard;
    return Padding(
      // This slot does not move up with the keyboard by itself.
      padding: EdgeInsets.only(bottom: keyboard),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.card,
          border: Border(
            top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.7)),
          ),
        ),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppSize.maxContent,
              maxHeight: room * _maxShare,
            ),
            child: SingleChildScrollView(
              // Starts at the end, so the button shows before a long message.
              reverse: true,
              padding: EdgeInsets.fromLTRB(
                AppSpace.page,
                AppSpace.md,
                AppSpace.page,
                AppSpace.md + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.sm,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
