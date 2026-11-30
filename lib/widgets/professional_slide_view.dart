import 'package:flutter/material.dart';

/// A silent, professional, direction-aware slide transition view that preserves
/// the state of all children (analogous to [IndexedStack]), while providing an
/// executive, fluid sliding animation when navigating between pages.
class ProfessionalSlideView extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;
  final Curve curve;

  const ProfessionalSlideView({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 260),
    this.curve = Curves.easeOutCubic,
  });

  @override
  State<ProfessionalSlideView> createState() => _ProfessionalSlideViewState();
}

class _ProfessionalSlideViewState extends State<ProfessionalSlideView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _curvedAnim;
  late Animation<Offset> _inSlideAnim;
  late Animation<Offset> _outSlideAnim;
  late Animation<double> _fadeInAnim;
  late Animation<double> _fadeOutAnim;

  int _currentIndex = 0;
  int _previousIndex = 0;
  bool _isTransitioning = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.index;
    _previousIndex = widget.index;

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _curvedAnim = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );

    _initAnimations(forward: true);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) {
          setState(() {
            _isTransitioning = false;
            _previousIndex = _currentIndex;
          });
        }
      }
    });
  }

  void _initAnimations({required bool forward}) {
    _inSlideAnim = Tween<Offset>(
      begin: Offset(forward ? 1.0 : -1.0, 0.0),
      end: Offset.zero,
    ).animate(_curvedAnim);

    // Subtle parallax depth on outgoing screen
    _outSlideAnim = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(forward ? -0.22 : 0.22, 0.0),
    ).animate(_curvedAnim);

    _fadeInAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_curvedAnim);

    _fadeOutAnim = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(_curvedAnim);
  }

  @override
  void didUpdateWidget(ProfessionalSlideView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _currentIndex) {
      final forward = widget.index >= _currentIndex;
      _previousIndex = _currentIndex;
      _currentIndex = widget.index;
      _isTransitioning = true;

      _initAnimations(forward: forward);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: List.generate(widget.children.length, (i) {
          if (i == _currentIndex) {
            // Incoming / Active Screen
            if (!_isTransitioning) {
              return Offstage(
                offstage: false,
                child: widget.children[i],
              );
            }
            return Offstage(
              offstage: false,
              child: SlideTransition(
                position: _inSlideAnim,
                child: FadeTransition(
                  opacity: _fadeInAnim,
                  child: widget.children[i],
                ),
              ),
            );
          } else if (_isTransitioning && i == _previousIndex) {
            // Outgoing Screen
            return Offstage(
              offstage: false,
              child: SlideTransition(
                position: _outSlideAnim,
                child: FadeTransition(
                  opacity: _fadeOutAnim,
                  child: widget.children[i],
                ),
              ),
            );
          } else {
            // Inactive screens remain offstage in tree (state preserved)
            return Offstage(
              offstage: true,
              child: widget.children[i],
            );
          }
        }),
      ),
    );
  }
}

/// A silent, professional page transitions builder for route changes (e.g. [Navigator.push]).
/// Smoothly slides the incoming route in from the right with gentle parallax on the
/// outgoing route and subtle fade blending.
class SilentSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SilentSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final secondaryCurvedAnimation = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(curvedAnimation),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.25, 0.0),
        ).animate(secondaryCurvedAnimation),
        child: FadeTransition(
          opacity: curvedAnimation,
          child: child,
        ),
      ),
    );
  }
}
