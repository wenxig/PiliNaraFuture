class FavNoteItemModel {
  FavNoteItemModel({
    this.webUrl,
    this.title,
    this.summary,
    this.message,
    this.pic,
    this.cvid,
    this.noteId,
  });

  String? webUrl;
  String? title;
  String? summary;
  String? message;
  String? pic;
  dynamic cvid;
  dynamic noteId;

  FavNoteItemModel.fromJson(Map<String, dynamic> json) {
    webUrl = json['web_url'] as String?;
    title = json['title'] as String?;
    summary = json['summary'] as String?;
    message = json['message'] as String?;
    pic = json['arc']?['pic'] as String?;
    cvid = json['cvid'];
    noteId = json['note_id'];
  }
}
