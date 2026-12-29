import 'package:flutter/material.dart';
import 'package:kopa/component/home/home_event_card.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_details.dart';

/// The big card on Home, to swipe through the events to come. A card is as
/// high as what it says, which a [PageView] does not allow.
class HomeEventPager extends StatefulWidget {
  /// Events to come, earliest first.
  final List<MatchDetails> events;
  final MatchDetails selected;
  final TeamDetails? ownTeam;
  final ValueChanged<MatchDetails> onSelected;
  final ValueChanged<MatchDetails> onOpen;

  const HomeEventPager({
    super.key,
    required this.events,
    required this.selected,
    required this.ownTeam,
    required this.onSelected,
    required this.onOpen,
  });

  @override
  State<HomeEventPager> createState() => _HomeEventPagerState();
}

class _HomeEventPagerState extends State<HomeEventPager>
    with SingleTickerProviderStateMixin {
  static const _gap = 12.0;

  /// Slower than this, the card has to be dragged a third of the way.
  static const _flingSpeed = 300.0;

  /// How far the chosen card is from its place, in pixels.
  late final _offset = AnimationController.unbounded(vsync: this);

  /// From one card to the next.
  double _step = 1;

  /// Follows the cards as they are swiped, so a card keeps its state on the
  /// way in. A day tapped in the strip changes the card where it is.
  int _slot = 0;

  /// The event swiped to, and in which direction, until it is the chosen one.
  ({int id, int direction})? _swipedTo;

  MatchDetails? _neighbour(int direction) {
    final at = widget.events.indexWhere((e) => e.id == widget.selected.id);
    final index = at + direction;
    return at < 0 || index < 0 || index >= widget.events.length
        ? null
        : widget.events[index];
  }

  @override
  void didUpdateWidget(HomeEventPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    final swipedTo = _swipedTo;
    if (swipedTo == null) return;
    _swipedTo = null;
    if (swipedTo.id == widget.selected.id) {
      // The next card is now the chosen one, and still where it was let go.
      _slot += swipedTo.direction;
      _offset.value += swipedTo.direction * _step;
    }
    _settle();
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _settle() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _offset.value = 0;
    } else {
      _offset.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onDrag(DragUpdateDetails details) {
    final delta = details.primaryDelta ?? 0;
    final to = _offset.value + delta;
    // Past the first and the last event the card holds back.
    final atEnd = to != 0 && _neighbour(to < 0 ? 1 : -1) == null;
    _offset.value =
        (atEnd ? _offset.value + delta * .25 : to).clamp(-_step, _step);
  }

  void _onDragEnd(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final offset = _offset.value;
    final direction = offset < 0 ? 1 : -1;
    final next = offset == 0 ? null : _neighbour(direction);
    final goes = speed.abs() > _flingSpeed
        ? speed.sign == offset.sign
        : offset.abs() > _step / 3;
    if (next == null || !goes) return _settle();
    _swipedTo = (id: next.id, direction: direction);
    widget.onSelected(next);
  }

  Widget _card(MatchDetails event) => HomeEventCard(
        event: event,
        ownTeam: widget.ownTeam,
        onOpen: () => widget.onOpen(event),
      );

  /// The chosen card gives the height; the one beside it lies on top.
  Widget _place(int direction, double offset, Widget card) {
    final edge = direction == 0 ? null : 0.0;
    return Positioned(
      key: ValueKey(_slot + direction),
      left: edge,
      right: edge,
      top: edge,
      child: Transform.translate(
        offset: Offset(offset + direction * _step, 0),
        child: IgnorePointer(ignoring: direction != 0, child: card),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final before = _neighbour(-1);
    final after = _neighbour(1);
    final card = _card(widget.selected);
    final cardBefore = before == null ? null : _card(before);
    final cardAfter = after == null ? null : _card(after);

    return GestureDetector(
      key: const ValueKey('home-event-pager'),
      onHorizontalDragStart: (_) => _offset.stop(),
      onHorizontalDragUpdate: _onDrag,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _settle,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _step = constraints.maxWidth + _gap;
          return AnimatedBuilder(
            animation: _offset,
            builder: (context, _) {
              final offset = _offset.value;
              return Stack(
                fit: StackFit.passthrough,
                clipBehavior: Clip.none,
                children: [
                  _place(0, offset, card),
                  if (offset > 0 && cardBefore != null)
                    _place(-1, offset, cardBefore),
                  if (offset < 0 && cardAfter != null)
                    _place(1, offset, cardAfter),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
