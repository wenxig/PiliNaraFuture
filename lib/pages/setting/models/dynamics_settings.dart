import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart'
    show DynamicsDataModel, ItemModulesModel;
import 'package:pilinarafuture/pages/main/controller.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/user_whitelist.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide RefreshIndicator;

List<SettingsModel> get dynamicsSettings => [
  SplitModel(
    normalModel: NormalModel.split(
      title: tr('pages.setting.models.dynamics_settings.title_2195ba42'),
      subtitle: tr('pages.setting.models.dynamics_settings.subtitle_caae6c35'),
      leading: Icon(Icons.notifications_none),
    ),
    switchModel: SwitchModel.split(
      defaultVal: true,
      setKey: SettingBoxKey.checkDynamic,
      onChanged: (value) => Get.find<MainController>().checkDynamic = value,
      onTap: _showDynDialog,
    ),
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_7d4026a6'),
    subtitle: tr('pages.setting.models.dynamics_settings.subtitle_9497133a'),
    leading: Icon(CustomIcons.shield_published),
    setKey: SettingBoxKey.enableCreateDynAntifraud,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_a725f669'),
    leading: const Icon(Icons.warning_amber_rounded),
    setKey: SettingBoxKey.showDynDispute,
    defaultVal: true,
    onChanged: (val) => ItemModulesModel.showDynDispute = val,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_8e09adb1'),
    leading: Icon(Icons.more_horiz),
    setKey: SettingBoxKey.showDynActionBar,
    defaultVal: true,
  ),
  PopupModel(
    title: tr('pages.setting.models.dynamics_settings.title_6f3a9794'),
    leading: const Icon(Icons.dynamic_feed_rounded),
    value: () => Pref.defaultDynamicType,
    items: DynamicsTabType.values.take(4),
    onSelected: (value, setState) => GStorage.setting
        .put(SettingBoxKey.defaultDynamicType, value.index)
        .whenComplete(setState),
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_c90f1e8a'),
    subtitle: tr('pages.setting.models.dynamics_settings.subtitle_ef9fd101'),
    leading: const Icon(Icons.quickreply_outlined),
    setKey: SettingBoxKey.showDynInteraction,
    defaultVal: true,
    onChanged: (val) => ItemModulesModel.showDynInteraction = val,
  ),
  getListBanWordModel(
    title: tr('pages.setting.models.dynamics_settings.title_98e60075'),
    key: SettingBoxKey.banWordForDyn,
    onChanged: (value) {
      DynamicsDataModel.banWordForDyn = value;
      DynamicsDataModel.enableFilter = value.isNotEmpty;
    },
  ),
  getListUidModel(
    title: tr('pages.setting.models.dynamics_settings.title_853e5726'),
    getUids: () => Pref.dynamicsBlockedMids,
    setUids: (uids) {
      Pref.dynamicsBlockedMids = uids;
      GlobalData().dynamicsBlockedMids = uids;
      DynamicsDataModel.dynamicsBlockedMids = uids;
    },
    onUpdate: () {
      // Changes are immediately reflected
    },
  ),
  getListUidWithNameModel(
    title: tr('pages.setting.models.dynamics_settings.title_bffc4718'),
    leading: const Icon(Icons.person_add_alt_1_outlined),
    emptySubtitle: tr(
      'pages.setting.models.dynamics_settings.emptysubtitle_10f0109c',
    ),
    countSubtitleBuilder: (count) => tr(
      'pages.setting.models.dynamics_settings.countsubtitlebuilder_e7ff21a0',
      [count],
    ),
    getUidsMap: () => Pref.whitelistMids,
    setUidsMap: UserWhitelist.save,
    onUpdate: () {
      // Changes are immediately reflected
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_32d4c1b9'),
    subtitle: tr('pages.setting.models.dynamics_settings.subtitle_57f7ae98'),
    leading: const Icon(Icons.shopping_bag_outlined),
    setKey: SettingBoxKey.antiGoodsDyn,
    defaultVal: false,
    onChanged: (value) {
      DynamicsDataModel.antiGoodsDyn = value;
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_92744f35'),
    subtitle: tr('pages.setting.models.dynamics_settings.subtitle_3d585b5a'),
    leading: const Icon(Icons.visibility_off_outlined),
    setKey: SettingBoxKey.removeBlockedDyn,
    defaultVal: false,
    onChanged: (value) {
      DynamicsDataModel.removeBlockedDyn = value;
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_5d9b0c3d'),
    subtitle: tr('pages.setting.models.dynamics_settings.subtitle_5ca7776e'),
    leading: const Icon(Icons.video_library_outlined),
    setKey: SettingBoxKey.removeOnlyFansVideoDyn,
    defaultVal: false,
    onChanged: (value) {
      DynamicsDataModel.removeOnlyFansVideoDyn = value;
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.dynamics_settings.title_cf42cd68'),
    subtitle: tr('pages.setting.models.dynamics_settings.subtitle_e1c901f5'),
    leading: const Icon(Icons.smart_display_outlined),
    setKey: SettingBoxKey.removeDynVideoDyn,
    defaultVal: false,
    onChanged: (value) {
      DynamicsDataModel.removeDynVideoDyn = value;
    },
  ),
];

void _showDynDialog(BuildContext context) {
  String dynamicPeriod = Pref.dynamicPeriod.toString();
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.dynamics_settings.text_6e7065be')),
      content: TextFormField(
        autofocus: true,
        initialValue: dynamicPeriod,
        keyboardType: TextInputType.number,
        onChanged: (value) => dynamicPeriod = value,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          suffixText: tr(
            'pages.setting.models.dynamics_settings.suffixtext_1f6fa6f6',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: Get.back,
          child: Text(
            tr('pages.setting.models.dynamics_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () {
            try {
              final val = int.parse(dynamicPeriod);
              Get.back();
              GStorage.setting.put(SettingBoxKey.dynamicPeriod, val);
              Get.find<MainController>().dynamicPeriod = val * 60 * 1000;
            } catch (e) {
              SmartDialog.showToast(e.toString());
            }
          },
          child: Text(
            tr('pages.setting.models.dynamics_settings.text_fac2a67a'),
          ),
        ),
      ],
    ),
  );
}
