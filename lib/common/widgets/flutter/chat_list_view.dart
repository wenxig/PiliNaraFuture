// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:pilinarafuture/common/widgets/sliver/sliver_constrained_cross_axis.dart';
import 'package:flutter/rendering.dart' show RenderSliverList, SliverGeometry;
import 'package:flutter/widgets.dart';

class ChatListView extends ListView {
  ChatListView.separated({
    super.key,
    required this.maxExtent,
    super.scrollDirection,
    super.controller,
    super.primary,
    super.physics,
    super.padding,
    required super.itemBuilder,
    // ignore: deprecated_member_use
    super.findChildIndexCallback,
    super.findItemIndexCallback,
    required super.separatorBuilder,
    required super.itemCount,
    super.addAutomaticKeepAlives,
    super.addRepaintBoundaries,
    super.addSemanticIndexes,
    // ignore: deprecated_member_use
    super.cacheExtent,
    super.scrollCacheExtent,
    super.dragStartBehavior,
    super.keyboardDismissBehavior,
    super.restorationId,
    super.clipBehavior,
    super.hitTestBehavior,
  }) : super.separated(reverse: true);

  final double maxExtent;

  @override
  Widget buildChildLayout(BuildContext context) {
    return CenteredSliverConstrainedCrossAxis(
      maxExtent: maxExtent,
      sliver: ChatSliverList(delegate: childrenDelegate),
    );
  }
}

class ChatSliverList extends SliverList {
  const ChatSliverList({super.key, required super.delegate});

  @override
  RenderChatSliverList createRenderObject(BuildContext context) {
    final element = context as SliverMultiBoxAdaptorElement;
    return RenderChatSliverList(childManager: element);
  }
}

const double kChatListPadding = 14.0;

class RenderChatSliverList extends RenderSliverList {
  RenderChatSliverList({required super.childManager});

  double _leadingSpace = 0;

  @override
  void performLayout() {
    _leadingSpace = 0;
    super.performLayout();
    final list = geometry!;
    final extent = constraints.remainingPaintExtent - kChatListPadding;
    if (firstChild == null ||
        list.scrollOffsetCorrection != null ||
        list.scrollExtent >= extent) {
      return;
    }

    // A reversed viewport normally puts a short conversation at the bottom.
    // Shift its children together so the first message sits at the top.
    _leadingSpace = extent - list.scrollExtent;
    final from = childScrollOffset(firstChild!)!;
    geometry = SliverGeometry(
      scrollExtent: extent,
      maxPaintExtent: extent,
      paintExtent:
          calculatePaintOffset(constraints, from: from, to: extent) +
          _leadingSpace,
      cacheExtent: calculateCacheOffset(constraints, from: from, to: extent),
      hasVisualOverflow: list.hasVisualOverflow,
    );
  }

  @override
  double? childScrollOffset(RenderObject child) {
    final offset = super.childScrollOffset(child);
    return offset == null ? null : offset + _leadingSpace;
  }
}
