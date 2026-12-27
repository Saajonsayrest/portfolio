import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// What a piece outside the phone can do in the scene it belongs to.
enum StudioAct { build, play, weak, pay, release, brand }

/// The line between the scene in the phone and its pieces outside of it (studio_pieces.dart). The
/// scene tells how it stands, so a switch outside shows the same as the switch on the screen. A
/// piece that is tapped does what the control on the screen does.
class StudioRemote extends ChangeNotifier {
  final Map<StudioAct, int> _states = <StudioAct, int>{};
  Object? _scene;
  void Function(StudioAct act, int value)? _onPress;
  bool _telling = false;
  bool _gone = false;

  /// How [act] stands: 0 or 1 for a switch, how many parts are built, the picked brand, or the share
  /// of users in per cent.
  int operator [](StudioAct act) => _states[act] ?? 0;

  /// The open scene takes the line.
  void attach(Object scene, void Function(StudioAct act, int value) onPress) {
    _scene = scene;
    _onPress = onPress;
  }

  /// A scene that leaves lets go of it, unless the next one already has it.
  void detach(Object scene) {
    if (_scene == scene) {
      _scene = null;
      _onPress = null;
    }
  }

  void press(StudioAct act, [int value = 0]) => _onPress?.call(act, value);

  void tell(StudioAct act, int state) {
    if (_states[act] == state) {
      return;
    }
    _states[act] = state;
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      notifyListeners();
    } else if (!_telling) {
      // A scene that opens tells it while the frame is being built, so the pieces hear of it after.
      _telling = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _telling = false;
        if (!_gone) {
          notifyListeners();
        }
      });
    }
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}

/// Hands the [StudioRemote] to the scenes. A phone without one works the same, without pieces.
class StudioRemoteScope extends InheritedWidget {
  const StudioRemoteScope({
    required this.remote,
    required super.child,
    super.key,
  });

  final StudioRemote? remote;

  static StudioRemote? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StudioRemoteScope>()?.remote;

  @override
  bool updateShouldNotify(StudioRemoteScope oldWidget) =>
      oldWidget.remote != remote;
}
