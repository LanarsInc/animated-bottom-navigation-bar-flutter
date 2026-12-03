import 'package:flutter/widgets.dart';

class VisibleAnimator extends StatefulWidget {
  const VisibleAnimator({
    super.key,
    required this.child,
    required this.showController,
    required this.curve,
  });

  final Widget child;
  final Curve curve;

  final AnimationController showController;

  @override
  State<VisibleAnimator> createState() => _VisibleAnimatorState();
}

class _VisibleAnimatorState extends State<VisibleAnimator> {
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animation = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: widget.showController, curve: widget.curve),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => ClipRect(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          heightFactor: _animation.value.clamp(0.0, double.infinity),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
