import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve_info/data.dart';

typedef Reservation = ({int? id, String title, int subType, int startTime});

abstract final class Publishing {
  static int publisher() => activeAccounts.main.mid;

  static Future<LoadingState<VoteInfo>> loadVote(int id) =>
      DynamicsHttp.voteInfo(id);

  static Future<LoadingState<ReserveInfoData>> loadReservation(int id) =>
      DynamicsHttp.reserveInfo(sid: id);

  static Future<LoadingState<int?>> saveVote(VoteInfo vote) =>
      vote.voteId == null
      ? DynamicsHttp.createVote(vote)
      : DynamicsHttp.updateVote(vote);

  static Future<LoadingState<int?>> saveReservation(Reservation draft) =>
      draft.id == null
      ? DynamicsHttp.createReserve(
          title: draft.title,
          subType: draft.subType,
          livePlanStartTime: draft.startTime,
        )
      : DynamicsHttp.updateReserve(
          sid: draft.id!,
          title: draft.title,
          subType: draft.subType,
          livePlanStartTime: draft.startTime,
        );

  static Future<LoadingState<String>> upload(
    String path,
    CancelToken token,
  ) async {
    final result = await MsgHttp.uploadBfs(
      path: path,
      category: 'daily',
      biz: 'vote',
      cancelToken: token,
    );
    return switch (result) {
      Success(response: final image) when image.imageUrl?.isNotEmpty == true =>
        Success(image.imageUrl!),
      Failure error => error,
      _ => malformedResponse(),
    };
  }
}
