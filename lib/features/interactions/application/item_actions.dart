import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Bind only mounted projections of a row. A detail view can hold the same
/// mutable model as its list or a freshly decoded copy. One acknowledgment
/// updates each distinct model once and notifies every visible projection.
/// Releasing the last view removes the key, even when a write is in flight.
final class ItemActions<K extends Object, T extends Object> {
  ItemActions({AccountSelection? accounts})
    : _accounts = accounts ?? activeAccounts;
  final AccountSelection _accounts;
  final _pending = InFlight<(int, K), void>();
  final _views = <(int, K), Set<ItemAction<K, T>>>{};

  ItemAction<K, T> attach(K id, T model, void Function() redraw) {
    final key = (_accounts.mainRevision.value, id);
    final view = ItemAction<K, T>._(
      this,
      key,
      _accounts.captureMain(),
      model,
      redraw,
    );
    (_views[key] ??= {}).add(view);
    return view;
  }

  int get activeItems => _views.length;
}

final class ItemAction<K extends Object, T extends Object> {
  ItemAction._(this._actions, this._key, this._owner, this.model, this._redraw);
  final ItemActions<K, T> _actions;
  final (int, K) _key;
  final MainSession _owner;
  final T model;
  void Function()? _redraw;

  K get id => _key.$2;
  bool get current => _redraw != null && _owner.current;
  bool get loggedIn => current && _owner.account.isLogin;

  void detach() {
    _redraw = null;
    final views = _actions._views[_key];
    if (views == null) return;
    views.remove(this);
    if (views.isEmpty) _actions._views.remove(_key);
  }

  /// A confirmed change still belongs to the source row if it scrolled off
  /// screen. A different sign-in, even for the same UID, owns a new set.
  void confirm(void Function(T) apply) {
    if (!_owner.current) return;
    final views = _actions._views[_key];
    if (views == null || views.length == 1 && views.contains(this)) {
      apply(model);
      if (current) _redraw?.call();
      return;
    }
    final visible = views.toList(growable: false);
    final distinct = Set<T>.identity()..add(model);
    for (final view in visible) {
      distinct.add(view.model);
    }
    for (final item in distinct) {
      apply(item);
    }
    for (final view in visible) {
      if (view.current) view._redraw?.call();
    }
  }

  /// Repeated taps across the feed and detail views join the same request.
  /// Only the issuing view can show feedback, and only while still attached.
  Future<void> run<R>({
    required Future<LoadingState<R>> Function() send,
    required void Function(T, R) apply,
    void Function(LoadingState<R>)? feedback,
  }) {
    if (!current) return Future.value();
    return _actions._pending.run(_key, () async {
      final LoadingState<R> result;
      try {
        result = await send();
      } on Failure catch (error) {
        if (current) feedback?.call(error);
        return;
      } catch (_) {
        if (current) {
          feedback?.call(
            Failure(tr('http.response.invalid'), kind: FailureKind.malformed),
          );
        }
        return;
      }
      if (result case Success(:final response)) {
        confirm((item) => apply(item, response));
      }
      if (current) feedback?.call(result);
    });
  }
}
