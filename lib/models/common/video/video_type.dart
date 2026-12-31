enum VideoType {
  ugc(
    type: 3,
  ),
  pgc(
    type: 4,
    bizType: 'ogv',
  ),
  pugv(
    type: 10,
    replyType: 33,
    bizType: 'pugv',
  ),
  ;

  final int type;
  final int replyType;
  final String? bizType;

  const VideoType({
    required this.type,
    this.replyType = 1,
    this.bizType,
  });
}
