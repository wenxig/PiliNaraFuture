part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveMedalMixin on ViewModel, _LiveDataMixin {
  final _ownsMedal = signal(false);
  bool get hasMedal => _ownsMedal.value;
  final medal = Signal<UinfoMedal?>(null);
  MedalSession get _medals => activeMedals;
  int _readMedal = 0;

  void _resetMedal() {
    _readMedal++;
    _ownsMedal.value = false;
    medal.value = null;
  }

  Future<bool> getUserMedal() async {
    final anchor = ruid;
    if (disposed || anchor == null || !_medals.current) return false;
    final target = roomId;
    final read = ++_readMedal;
    final revision = _medals.revision;
    final res = await LiveHttp.userMedalInfo(uid: mid, upId: anchor);
    if (disposed ||
        !_medals.current ||
        revision != _medals.revision ||
        target != roomId ||
        anchor != ruid ||
        read != _readMedal) {
      return false;
    }
    if (res case Success(:final response)) {
      _applyMedal(response);
      return true;
    }
    return false;
  }

  void _applyMedal(Medal response) {
    _ownsMedal.value = response.hasMedal;
    medal.value = response.currShow;
  }

  Future<void> _roomMedal(Medal response, int expected) async {
    if (!_medals.current || _medals.revision != expected) return;
    _applyMedal(response);
    if (!prefs.read(K.autoWearMedal)) return;
    final owner = _mainRevision;
    var candidate = response.lookupV2;
    final anchor = ruid;
    if (candidate == null || candidate.ruid == response.currWearedV2?.ruid) {
      return;
    }
    final target = roomId;
    bool sameRoom() =>
        !disposed &&
        owner == _mainRevision &&
        roomId == target &&
        anchor == ruid;
    if ((candidate.id ?? 0) <= 0) {
      if (anchor == null) return;
      candidate = (await LiveHttp.userMedalInfo(
        uid: mid,
        upId: anchor,
      )).dataOrNull?.lookupV2;
    }
    final id = candidate?.id;
    if (id == null || id <= 0 || !sameRoom() || !prefs.read(K.autoWearMedal)) {
      return;
    }
    final result = await _medals.choose(
      id,
      automaticAt: expected,
      active: sameRoom,
    );
    if (result.isSuccess &&
        sameRoom() &&
        _medals.current &&
        _medals.revision == expected + 1) {
      _readMedal++;
      medal.value = candidate;
    }
  }
}
