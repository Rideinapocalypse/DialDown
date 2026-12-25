part of '../main.dart';

Duration _duration(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

Future<void> _popup(Widget child, {bool dismissible = true}) {
  final context = navigator.currentState!.overlay!.context;
  return showGeneralDialog<void>(
    context: context,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierDismissible: dismissible,
    barrierColor: const Color(0xb006080e),
    transitionDuration: _duration(context, 220),
    pageBuilder: (_, a, b) => child,
    transitionBuilder: (_, animation, secondary, child) {
      final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: eased,
        child: ScaleTransition(
          scale: Tween(begin: .96, end: 1.0).animate(eased),
          child: child,
        ),
      );
    },
  );
}

Widget _formDialog(
  BuildContext context,
  String title,
  IconData icon,
  List<Widget> children, {
  required bool busy,
  double width = 460,
  String? message,
}) {
  final compact = MediaQuery.sizeOf(context).width < 520;
  final inset = compact ? 14.0 : 24.0;
  return PopScope(
    canPop: !busy,
    child: Dialog(
      backgroundColor: const Color(0xff151821),
      insetPadding: EdgeInsets.all(compact ? 10 : 30),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xff343948)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: AnimatedSize(
          duration: _duration(context, 190),
          curve: Curves.easeOutCubic,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(inset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: const Color(0xff42291f),
                      child: Icon(icon, color: accent, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: _duration(context, 150),
                        child: Align(
                          key: ValueKey(title),
                          alignment: Alignment.centerLeft,
                          child: heading(title),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: busy
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ...children,
                if (message != null) ...[
                  gap,
                  Semantics(
                    liveRegion: true,
                    child: Text(message, style: const TextStyle(color: accent)),
                  ),
                ],
                if (busy) ...[gap, const LinearProgressIndicator(minHeight: 2)],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// Animate the existing subtree so form state, list offsets and focus survive.
class _PanelMotion extends StatefulWidget {
  final Object selection;
  final Widget child;
  const _PanelMotion(this.selection, {required this.child});
  @override
  State<_PanelMotion> createState() => _PanelMotionState();
}

class _PanelMotionState extends State<_PanelMotion>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 210),
    value: 1,
  );
  late final eased = controller.drive(CurveTween(curve: Curves.easeOutCubic));
  @override
  void didUpdateWidget(_PanelMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selection != widget.selection) controller.forward(from: 0);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: Tween(begin: .4, end: 1.0).animate(eased),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .012),
          end: Offset.zero,
        ).animate(eased),
        child: widget.child,
      ),
    );
  }
}
