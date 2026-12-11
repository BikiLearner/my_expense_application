import 'package:flutter/material.dart';

class LinkedFlipCard extends StatefulWidget {
  final bool showBack;
  final Widget front;
  final Widget back;
  final Duration duration;

  /// How far (in logical pixels) the faces drift while switching.
  /// Set to 0 for a pure fade-through.
  final double slideOffset;

  const LinkedFlipCard({
    super.key,
    required this.showBack,
    required this.front,
    required this.back,
    this.duration = const Duration(milliseconds: 380),
    this.slideOffset = 32,
  });

  @override
  State<LinkedFlipCard> createState() => _LinkedFlipCardState();
}

class _LinkedFlipCardState extends State<LinkedFlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  // Each side is only built once it has been shown, so the hidden one
  // doesn't cost anything until it's needed.
  late bool _frontBuilt;
  late bool _backBuilt;

  @override
  void initState() {
    super.initState();
    _frontBuilt = !widget.showBack;
    _backBuilt = widget.showBack;

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.showBack ? 1.0 : 0.0,
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant LinkedFlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }

    if (widget.showBack != oldWidget.showBack) {
      if (widget.showBack) {
        _backBuilt = true;
        _controller.forward();
      } else {
        _frontBuilt = true;
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_frontBuilt)
          _Face(
            progress: _progress,
            isBack: false,
            slideOffset: widget.slideOffset,
            child: widget.front,
          ),
        if (_backBuilt)
          _Face(
            progress: _progress,
            isBack: true,
            slideOffset: widget.slideOffset,
            child: widget.back,
          ),
      ],
    );
  }
}

class _Face extends StatelessWidget {
  final Animation<double> progress;
  final bool isBack;
  final double slideOffset;
  final Widget child;

  const _Face({
    required this.progress,
    required this.isBack,
    required this.slideOffset,
    required this.child,
  });

  static const _fadeOut = Interval(0.0, 0.45, curve: Curves.easeIn);
  static const _fadeIn = Interval(0.35, 1.0, curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      // The face itself is passed in as `child`, so it is not rebuilt
      // on every animation frame, only wrapped in new transforms.
      child: RepaintBoundary(child: child),
      builder: (context, child) {
        final p = progress.value; // 0 = front, 1 = back

        final double opacity;
        final double dx;
        final double scale;

        if (isBack) {
          opacity = _fadeIn.transform(p);
          dx = (1 - p) * slideOffset; // arrives from the right
          scale = 0.96 + 0.04 * p;
        } else {
          opacity = 1 - _fadeOut.transform(p);
          dx = -p * slideOffset; // leaves to the left
          scale = 1 - 0.04 * p;
        }

        final hidden = opacity <= 0.0;
        final interactive = isBack ? p >= 0.5 : p < 0.5;

        return Offstage(
          offstage: hidden, // keeps state (scroll position) alive
          child: TickerMode(
            enabled: !hidden, // pauses animations inside the hidden side
            child: IgnorePointer(
              ignoring: !interactive,
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(dx, 0),
                  child: Transform.scale(scale: scale, child: child),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}