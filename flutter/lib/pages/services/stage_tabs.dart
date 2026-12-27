import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/tokens.dart';
import '../../showcase/studio_phone.dart';
import '../../widgets/pressable.dart';

/// Which service is picked. It starts with the one in the address (`/services/#payments`), or with
/// the first.
class StageModel extends ValueNotifier<int> {
  StageModel({String? id}) : super(indexOf(id) ?? 0);

  /// Where each name stands, so the new colour can grow out of it.
  final List<GlobalKey> rows = <GlobalKey>[
    for (final service in services) GlobalKey(debugLabel: service.id),
  ];

  /// The place of the service with that id, or null when there is none.
  static int? indexOf(String? id) {
    final index = services.indexWhere((service) => service.id == id);
    return index < 0 ? null : index;
  }

  /// Whether the stage goes to the next service by itself (stage_tour.dart).
  final ValueNotifier<bool> touring = ValueNotifier<bool>(false);
  bool _touched = false;

  void startTour() {
    if (!_touched) {
      touring.value = true;
    }
  }

  /// The visitor has taken over. From now on only the button starts the tour again.
  void touch() {
    _touched = true;
    touring.value = false;
  }

  void toggleTour() {
    _touched = true;
    touring.value = !touring.value;
  }

  /// One service on, or one back. After the last comes the first again.
  void step(int by) => value = (value + by) % services.length;

  /// What the phone runs for the picked one.
  DemoScene get scene => DemoScene.values[value];

  @override
  void dispose() {
    touring.dispose();
    super.dispose();
  }
}

/// The short name of a service, the same as on Home.
String stageName(Service service) => HomeCopy.services[service.id]!.title;

/// The colour of words that stand back behind the picked one: as quiet as it can be with a contrast
/// of 4.5 to 1 on the ground, and never quieter than three quarters.
Color quietOn(SiteColors c) {
  for (var share = 0.74; share < 1; share += 0.02) {
    final colour = Color.alphaBlend(c.text.withValues(alpha: share), c.bg);
    if (contrastOf(colour, c.bg) >= 4.6) {
      return colour;
    }
  }
  return c.text;
}

typedef StageTabBuilder = Widget Function(
  BuildContext context,
  Service service,
  bool picked,
  PressStates states,
);

/// The six services as tabs, for the list and for the row of pills.
///
/// The Tab key stops once, on the picked one. The arrow keys, Home and End go to the others and pick
/// them right away. A screen reader hears a list of tabs.
class StageTabs extends StatefulWidget {
  const StageTabs({
    required this.model,
    required this.tab,
    required this.layout,
    this.focusRadius = 14,
    this.alignment = Alignment.centerLeft,
    super.key,
  });

  final StageModel model;

  /// Draws one tab.
  final StageTabBuilder tab;

  /// Puts the six tabs in their places.
  final Widget Function(List<Widget> tabs) layout;
  final double focusRadius;
  final Alignment alignment;

  @override
  State<StageTabs> createState() => _StageTabsState();
}

class _StageTabsState extends State<StageTabs> {
  final List<FocusNode> _nodes = <FocusNode>[
    for (final service in services)
      FocusNode(
        debugLabel: service.id,
        canRequestFocus: false,
        skipTraversal: true,
      ),
  ];

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final model = widget.model;
    final last = services.length - 1;
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown ||
      LogicalKeyboardKey.arrowRight => (model.value + 1) % services.length,
      LogicalKeyboardKey.arrowUp ||
      LogicalKeyboardKey.arrowLeft => (model.value - 1) % services.length,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => last,
      _ => null,
    };
    if (to == null) {
      return KeyEventResult.ignored;
    }
    model.value = to;
    // The new tab can take the focus once it is the picked one, which is after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _nodes[to].traversalDescendants.firstOrNull?.requestFocus();
      }
    });
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: _onKey,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        role: SemanticsRole.tabBar,
        label: ServicesCopy.title,
        child: widget.layout(<Widget>[
          for (final (i, service) in services.indexed)
            Focus(
              focusNode: _nodes[i],
              // A tab has to be a direct child of the list for a screen reader.
              includeSemantics: false,
              child: ValueListenableBuilder<int>(
                valueListenable: widget.model,
                builder: (context, value, _) => ExcludeFocus(
                  excluding: i != value,
                  child: Semantics(
                    container: true,
                    role: SemanticsRole.tab,
                    selected: i == value,
                    label: stageName(service),
                    child: Pressable(
                      key: widget.model.rows[i],
                      onPressed: () => widget.model.value = i,
                      focusRadius: widget.focusRadius,
                      alignment: widget.alignment,
                      builder: (context, states) => ExcludeSemantics(
                        child: widget.tab(context, service, i == value, states),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
