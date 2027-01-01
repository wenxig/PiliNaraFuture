import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Member, ReplyInfo;

enum ReasonType { deleted, blocked }

final class ReplyTreeNode {
  ReplyTreeNode._(this.reply, this.parent, this.reason)
    : depth = parent == null ? 0 : parent.depth + 1;

  final ReplyInfo reply;
  final int depth;
  final ReplyTreeNode? parent;
  ReasonType? reason;
  int collapsed = 0;
  List<ReplyTreeNode>? _children;

  bool get isLeaf => _children?.isEmpty ?? true;

  ReplyTreeNode? get _folded {
    for (ReplyTreeNode? n = this; n != null; n = n.parent) {
      if (n.collapsed > 0) return n;
    }
    return null;
  }
}

int _compare(ReplyInfo a, ReplyInfo b) {
  final time = a.ctime.compareTo(b.ctime);
  return time != 0 ? time : a.id.compareTo(b.id);
}

/// A chronological depth-first projection. All nodes, including collapsed
/// children, remain addressable by identity without protobuf deep equality.
final class ReplyTree extends Iterable<ReplyTreeNode> {
  ReplyTree._();

  final _vis = <ReplyTreeNode>[];
  final _nodes = HashMap<ReplyInfo, ReplyTreeNode>.identity();

  @override
  Iterator<ReplyTreeNode> get iterator => _vis.iterator;
  @override
  int get length => _vis.length;
  @override
  ReplyTreeNode elementAt(int index) => _vis[index];
  ReplyTreeNode operator [](int index) => _vis[index];

  factory ReplyTree.build({
    required List<ReplyInfo> data,
    required Int64 rootId,
    required Map<Int64, ReplyInfo> removed,
    int foldDepth = 0,
  }) {
    final tree = ReplyTree._();
    final source = _ThreadSource(rootId)..collect(data, removed);
    final pending = <(ReplyInfo, ReplyTreeNode?, ReplyTreeNode?)>[];
    final reason = source.reason.isEmpty ? null : source.reason;

    void enqueue(Int64 id, ReplyTreeNode? parent, ReplyTreeNode? folded) {
      final children = source.children[id];
      if (children == null) return;
      for (var i = 1; i < children.length; i++) {
        if (_compare(children[i - 1], children[i]) > 0) {
          children.sort(_compare);
          break;
        }
      }
      for (var i = children.length - 1; i >= 0; i--) {
        pending.add((children[i], parent, folded));
      }
    }

    void walk() {
      while (pending.isNotEmpty) {
        final (reply, parent, folded) = pending.removeLast();
        if (tree._nodes.containsKey(reply)) continue;
        final node = ReplyTreeNode._(reply, parent, reason?[reply.id]);
        tree._nodes[reply] = node;
        if (parent != null) {
          (parent._children ??= []).add(node);
        }
        if (folded == null) {
          tree._vis.add(node);
        } else {
          folded.collapsed++;
        }
        if (!reply.id.isZero) {
          final foldHere = foldDepth > 0 && node.depth == foldDepth;
          enqueue(reply.id, node, foldHere ? node : folded);
        }
      }
    }

    enqueue(rootId, null, null);
    walk();
    // A malformed cycle may have no path to the root. Preserve every real
    // comment once, breaking only the unreachable edge for presentation.
    if (tree._nodes.length < source.rows.length) {
      for (final row in source.rows) {
        if (tree._nodes.containsKey(row)) continue;
        pending.add((row, null, null));
        walk();
      }
    }
    return tree;
  }

  int _end(int index) {
    final depth = _vis[index].depth;
    var end = index + 1;
    while (end < _vis.length && _vis[end].depth > depth) {
      end++;
    }
    return end;
  }

  List<ReplyTreeNode> visibleDescendants(int index) =>
      _vis.sublist(index + 1, _end(index));

  int toggleCollapse(int index) {
    final node = _vis[index];
    if (node.isLeaf) return 0;
    final start = index + 1;
    if (node.collapsed == 0) {
      final end = _end(index);
      _vis.removeRange(start, end);
      return node.collapsed = end - start;
    }
    final adding = <ReplyTreeNode>[];
    final pending = node._children!.reversed.toList();
    while (pending.isNotEmpty) {
      final child = pending.removeLast();
      adding.add(child);
      if (child.collapsed == 0 && !child.isLeaf) {
        pending.addAll(child._children!.reversed);
      }
    }
    _vis.insertAll(start, adding);
    node.collapsed = 0;
    return adding.length;
  }

  /// A composer may finish after a branch was folded or the view switched
  /// back to the flat list. Only the nearest collapsed count changes.
  bool insert(ReplyInfo reply, {ReplyInfo? parent}) {
    if (_nodes.containsKey(reply)) return false;
    final owner = parent == null ? null : _nodes[parent];
    if (parent != null && owner == null) return false;
    final node = ReplyTreeNode._(reply, owner, null);
    _nodes[reply] = node;
    if (owner == null) {
      final next = _vis.indexWhere(
        (item) => item.parent == null && _compare(reply, item.reply) < 0,
      );
      _vis.insert(next < 0 ? _vis.length : next, node);
      return true;
    }
    final siblings = owner._children ??= [];
    var position = siblings.length;
    while (position > 0 && _compare(reply, siblings[position - 1].reply) < 0) {
      position--;
    }
    if (owner._folded case final folded?) {
      folded.collapsed++;
    } else {
      final target = position == siblings.length
          ? _end(_vis.indexOf(owner))
          : _vis.indexOf(siblings[position]);
      _vis.insert(target, node);
    }
    siblings.insert(position, node);
    return true;
  }

  bool removeReply(ReplyInfo reply) {
    final node = _nodes.remove(reply);
    if (node == null) return false;
    if (!node.isLeaf) {
      node.reason = ReasonType.deleted;
    } else {
      node.parent?._children?.remove(node);
      if (node.parent?._folded case final folded?) {
        folded.collapsed--;
      } else {
        _vis.remove(node);
      }
    }
    return true;
  }
}

/// Resolve blocked ancestors first, then create placeholders for unavailable
/// parents and their dialog anchors. Never mutate the flat list or its messages.
final class _ThreadSource {
  _ThreadSource(this.root);
  final Int64 root;
  final rows = <ReplyInfo>[];
  final children = HashMap<Int64, List<ReplyInfo>>();
  final reason = HashMap<Int64, ReasonType>();
  final _known = HashSet<Int64>();

  void collect(List<ReplyInfo> input, Map<Int64, ReplyInfo> removed) {
    void attach(ReplyInfo item) {
      rows.add(item);
      final parent = item.parent.isZero || item.parent == item.id
          ? root
          : item.parent;
      (children[parent] ??= []).add(item);
    }

    for (final item in input) {
      if (item.id.isZero || item.id != root && _known.add(item.id)) {
        attach(item);
      }
    }

    // Most trees already have every parent. Delay dialog indexing and
    // placeholder allocation until an actual gap is encountered.
    final missing = <Int64>{};
    final absent = [
      for (final id in children.keys)
        if (id != root && !_known.contains(id)) id,
    ];
    if (absent.isEmpty) return;
    for (final id in absent) {
      var parent = id;
      while (!parent.isZero && parent != root && !_known.contains(parent)) {
        final hidden = removed[parent];
        if (hidden == null || hidden.id != parent) {
          missing.add(parent);
          break;
        }
        _known.add(parent);
        reason[parent] = ReasonType.blocked;
        attach(hidden);
        parent = hidden.parent;
      }
    }
    if (missing.isEmpty) return;
    final dialogs = HashSet<Int64>.of(rows.map((item) => item.dialog));
    final anchors = <Int64>{};
    for (final id in missing) {
      final kids = children[id]!;
      var parent = root;
      if (!dialogs.contains(id)) {
        for (final kid in kids) {
          final dialog = kid.dialog;
          if (!dialog.isZero &&
              dialog != root &&
              dialog != id &&
              dialog != kid.id) {
            parent = dialog;
            if (!_known.contains(parent)) {
              anchors.add(parent);
            }
            break;
          }
        }
      }
      _placeholder(id, parent, kids);
    }
    for (final id in anchors) {
      if (_known.contains(id)) continue;
      final hidden = removed[id];
      if (hidden != null && hidden.id == id) {
        reason[id] = ReasonType.blocked;
        rows.add(hidden);
        (children[root] ??= []).add(hidden);
      } else {
        _placeholder(id, root, children[id]!);
      }
    }
  }

  void _placeholder(Int64 id, Int64 parent, List<ReplyInfo> kids) {
    var first = Int64.MAX_VALUE;
    Member? mention;
    var priority = 1 << 30;
    var latest = Int64.MIN_VALUE;
    for (final child in kids) {
      if (child.ctime < first) first = child.ctime;
      final (order, member) = _extractMention(child);
      if (order < priority || order == priority && child.ctime > latest) {
        priority = order;
        mention = member;
        latest = child.ctime;
      }
    }
    final stub = ReplyInfo(
      id: id,
      root: root,
      parent: parent,
      dialog: parent == root ? id : parent,
      ctime: first,
      mid: mention?.mid,
      member: mention,
    );
    _known.add(id);
    rows.add(stub);
    (children[parent] ??= []).add(stub);
    reason[id] = ReasonType.deleted;
  }

  static (int, Member?) _extractMention(ReplyInfo reply) {
    // 合成节点无parentReplyMember
    if (!reply.hasParentReplyMember()) return const (1 << 30, null);
    final parent = reply.parentReplyMember;
    final members = reply.content.members;

    // 1) 名字命中成员表：直接用
    if (members[parent.name] case final m?) {
      return (1, m);
    }
    // 2) 改名：原名字不在成员表，但 mid 相同，认为是同一人
    if (parent.hasMid()) {
      final mid = parent.mid;
      if (members.values.firstWhereOrNull((i) => i.mid == mid) case final m?) {
        return (1, m);
      }
    }
    // 3) 自回复：无mid属性
    if (parent.name == reply.member.name) {
      return (2, reply.member);
    }
    // 4) 可能自回复但改名，也可能是古早回复无member信息
    return (3, Member(name: parent.name, mid: parent.mid));
  }
}
