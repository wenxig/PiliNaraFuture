class DynReserveData {
  int? finalBtnStatus;
  int? reserveUpdate;
  String? descUpdate;

  DynReserveData.fromJson(Map<String, dynamic> json)
    : finalBtnStatus = json['final_btn_status'] as int?,
      reserveUpdate = json['reserve_update'] as int?,
      descUpdate = json['desc_update'] as String?;
}
