import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Member, ReplyInfo;

enum ReasonType { deleted, blocked }

final class ReplyTreeNode {
  ReplyTreeNode._(this.reply, [this.reason]);

  final ReplyInfo reply;
  int _depth = -1;
  int get depth => _depth;
  ReplyTreeNode? _parent;
  ReplyTreeNode? get parent => _parent;

  void _adopt(ReplyTreeNode child) {
    child._parent = this;
    (_children ??= []).add(child);
  }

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
  final _nodes = HashMap<Int64, ReplyTreeNode>();
  Map<ReplyInfo, ReplyTreeNode>? _locals;

  ReplyTreeNode? _find(ReplyInfo reply) {
    if (reply.id.isZero) return _locals?[reply];
    final node = _nodes[reply.id];
    return identical(node?.reply, reply) ? node : null;
  }

  ReplyTreeNode? _register(ReplyInfo reply) {
    final id = reply.id;
    if (id.isZero) {
      final local = _locals ??= HashMap.identity();
      if (local.containsKey(reply)) return null;
      return local[reply] = ReplyTreeNode._(reply);
    }
    if (_nodes.containsKey(id)) return null;
    return _nodes[id] = ReplyTreeNode._(reply);
  }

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
  }) => _TreeBuilder(rootId).build(data, removed, foldDepth);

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
    final owner = parent == null ? null : _find(parent);
    if (parent != null && owner == null) return false;
    final node = _register(reply);
    if (node == null) return false;
    node
      .._parent = owner
      .._depth = (owner?.depth ?? -1) + 1;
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
    final node = _find(reply);
    if (node == null) return false;
    if (reply.id.isZero) {
      _locals!.remove(reply);
    } else {
      _nodes.remove(reply.id);
    }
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

int _order(ReplyTreeNode a, ReplyTreeNode b) => _compare(a.reply, b.reply);

/// The index and child lists used to assemble a thread ARE the final tree.
/// Only unresolved edges require a temporary lookup. Never edit the original
/// messages, as the same rows also back the flat list.
final class _TreeBuilder {
  _TreeBuilder(this.root);

  final Int64 root;
  final tree = ReplyTree._();
  final rows = <ReplyTreeNode>[];
  final roots = <ReplyTreeNode>[];

  ReplyTree build(
    List<ReplyInfo> input,
    Map<Int64, ReplyInfo> removed,
    int foldDepth,
  ) {
    for (final item in input) {
      if (item.id == root && !root.isZero) continue;
      if (tree._register(item) case final node?) rows.add(node);
    }

    final gaps = <Int64, List<ReplyTreeNode>>{};
    // Append blocked parents to the same work list so a long chain of
    // blocked ancestors cannot overflow the stack.
    for (var i = 0; i < rows.length; i++) {
      final node = rows[i];
      final parent = node.reply.parent;
      if (parent == root || parent.isZero || parent == node.reply.id) {
        roots.add(node);
        continue;
      }
      var owner = tree._nodes[parent];
      if (owner == null) {
        final blocked = removed[parent];
        if (blocked == null || blocked.id != parent) {
          (gaps[parent] ??= []).add(node);
          continue;
        }
        owner = _ancestor(blocked, ReasonType.blocked);
      }
      owner._adopt(node);
    }
    if (gaps.isNotEmpty) _repair(gaps, removed);
    _project(foldDepth);
    return tree;
  }

  ReplyTreeNode _ancestor(ReplyInfo row, ReasonType reason) {
    final node = ReplyTreeNode._(row, reason);
    rows.add(node);
    tree._nodes[row.id] = node;
    return node;
  }

  void _repair(
    Map<Int64, List<ReplyTreeNode>> gaps,
    Map<Int64, ReplyInfo> removed,
  ) {
    final dialogs = HashSet<Int64>.of(rows.map((node) => node.reply.dialog));
    final anchors = <Int64, List<ReplyTreeNode>>{};
    for (final entry in gaps.entries) {
      final id = entry.key;
      final kids = entry.value;
      var parent = root;
      if (!dialogs.contains(id)) {
        for (final kid in kids) {
          final dialog = kid.reply.dialog;
          if (!dialog.isZero && dialog != root && dialog != kid.reply.id) {
            parent = dialog;
            break;
          }
        }
      }
      final node = _placeholder(id, parent, kids);
      for (final kid in kids) {
        node._adopt(kid);
      }
      if (parent == root) {
        roots.add(node);
      } else {
        (anchors[parent] ??= []).add(node);
      }
    }

    // A dialog anchor may itself be one of the missing direct parents.
    for (final entry in anchors.entries) {
      final id = entry.key;
      var owner = tree._nodes[id];
      if (owner == null) {
        final hidden = removed[id];
        owner = hidden != null && hidden.id == id
            ? _ancestor(hidden, ReasonType.blocked)
            : _placeholder(id, root, entry.value);
        roots.add(owner);
      }
      for (final node in entry.value) {
        owner._adopt(node);
      }
    }
  }

  void _project(int foldDepth) {
    final pending = <ReplyTreeNode>[];
    void enqueue(List<ReplyTreeNode> children) {
      for (var i = 1; i < children.length; i++) {
        if (_order(children[i - 1], children[i]) > 0) {
          children.sort(_order);
          break;
        }
      }
      for (var i = children.length - 1; i >= 0; i--) {
        pending.add(children[i]);
      }
    }

    var visited = 0;
    void walk() {
      ReplyTreeNode? folded;
      while (pending.isNotEmpty) {
        final node = pending.removeLast();
        final depth = node._depth = (node._parent?._depth ?? -1) + 1;
        if (foldDepth > 0 && depth > foldDepth) {
          folded!.collapsed++;
        } else {
          tree._vis.add(node);
          if (depth == foldDepth) folded = node;
        }
        if (node._children case final children?) enqueue(children);
        visited++;
      }
    }

    enqueue(roots);
    walk();
    if (visited == rows.length) return;
    // Each node owns one parent edge at most. Only cycles can be disconnected.
    // Cut one edge in the cycle itself, leaving all downstream replies intact.
    for (final node in rows) {
      if (node._depth >= 0) continue;
      var anchor = node;
      while (anchor._depth == -1) {
        anchor._depth = -2;
        anchor = anchor._parent!;
      }
      anchor._parent!._children!.remove(anchor);
      anchor._parent = null;
      pending.add(anchor);
      walk();
    }
  }

  ReplyTreeNode _placeholder(Int64 id, Int64 parent, List<ReplyTreeNode> kids) {
    var first = Int64.MAX_VALUE;
    Member? mention;
    var priority = 1 << 30;
    var latest = Int64.MIN_VALUE;
    for (final kid in kids) {
      final child = kid.reply;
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
    return _ancestor(stub, ReasonType.deleted);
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
