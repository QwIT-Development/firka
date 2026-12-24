import "package:firka/ui/shared/firka_icon.dart";

import "setting.dart";

/// UI-only description of a settings screen: icons, titles, grouping, navigation,
/// visibility. Holds no values itself, only references to typed [Setting]s whose
/// values live in SettingsRepository. Separate from the data schema on purpose:
/// see AGENTS.md and the settings redesign plan for why.
sealed class SettingsUiNode {
  final bool Function() visible;

  /// Hidden while no account is logged in, e.g. from the login screen
  final bool needsUser;

  const SettingsUiNode(this.visible, {this.needsUser = true});
}

class SettingsUiGroup extends SettingsUiNode {
  final List<SettingsUiNode> children;

  const SettingsUiGroup(
    this.children,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiPadding extends SettingsUiNode {
  final double padding;

  const SettingsUiPadding(
    this.padding,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiBackHeader extends SettingsUiNode {
  final String title;

  const SettingsUiBackHeader(
    this.title,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiHeader extends SettingsUiNode {
  final String title;

  const SettingsUiHeader(this.title, bool Function() visible, {super.needsUser})
    : super(visible);
}

class SettingsUiMediumHeader extends SettingsUiNode {
  final String title;

  const SettingsUiMediumHeader(
    this.title,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiHeaderSmall extends SettingsUiNode {
  final String title;

  const SettingsUiHeaderSmall(
    this.title,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

/// A line of body text under a page's header
class SettingsUiSubtitle extends SettingsUiNode {
  final String title;

  const SettingsUiSubtitle(
    this.title,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

/// A line of small text that opens [children] on a page of their own, for
/// settings most people should never need
class SettingsUiLink extends SettingsUiNode {
  final String title;
  final List<SettingsUiNode> children;

  const SettingsUiLink(
    this.title,
    this.children,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiSubGroup extends SettingsUiNode {
  final FirkaIconType? iconType;
  final Object? iconData;
  final String title;
  final List<SettingsUiNode> children;
  final String? redirectTo;
  final String? subtitle;

  const SettingsUiSubGroup(
    this.iconType,
    this.iconData,
    this.title,
    this.children,
    bool Function() visible, {
    this.redirectTo,
    this.subtitle,
    super.needsUser,
  }) : super(visible);
}

class SettingsUiBoolean extends SettingsUiNode {
  final FirkaIconType? iconType;
  final Object? iconData;
  final String title;
  final BoolSetting setting;

  const SettingsUiBoolean(
    this.iconType,
    this.iconData,
    this.title,
    this.setting,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiDouble extends SettingsUiNode {
  final FirkaIconType? iconType;
  final Object? iconData;
  final String title;
  final DoubleSetting setting;

  const SettingsUiDouble(
    this.iconType,
    this.iconData,
    this.title,
    this.setting,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiEnum extends SettingsUiNode {
  final EnumSetting setting;
  final List<String> optionLabels;

  const SettingsUiEnum(
    this.setting,
    this.optionLabels,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiButton extends SettingsUiNode {
  final FirkaIconType? iconType;
  final Object? iconData;
  final String title;
  final Future<void> Function() onTap;

  const SettingsUiButton(
    this.iconType,
    this.iconData,
    this.title,
    bool Function() visible,
    this.onTap, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiAppIconPreview extends SettingsUiNode {
  const SettingsUiAppIconPreview(super.visible, {super.needsUser});
}

class SettingsUiPersonalization extends SettingsUiNode {
  final List<SettingsUiNode> appIconPickerChildren;

  const SettingsUiPersonalization(
    this.appIconPickerChildren,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiAppIconPicker extends SettingsUiNode {
  final Map<String, List<String>> iconGroups;
  final SettingsUiBoolean childProtection;

  const SettingsUiAppIconPicker(
    this.iconGroups,
    this.childProtection,
    bool Function() visible, {
    super.needsUser,
  }) : super(visible);
}

class SettingsUiKretaAccountPicker extends SettingsUiNode {
  const SettingsUiKretaAccountPicker(super.visible, {super.needsUser});
}

class SettingsUiLogs extends SettingsUiNode {
  const SettingsUiLogs(super.visible, {super.needsUser});
}

class SettingsUiFcmStatus extends SettingsUiNode {
  const SettingsUiFcmStatus(super.visible, {super.needsUser});
}

class SettingsUiLicensePage extends SettingsUiNode {
  const SettingsUiLicensePage(super.visible, {super.needsUser});
}

class SettingsUiSubjectNotifications extends SettingsUiNode {
  const SettingsUiSubjectNotifications(super.visible, {super.needsUser});
}

/// The list of installed plugins; the renderer opens [PluginsPage]
class SettingsUiPlugins extends SettingsUiNode {
  const SettingsUiPlugins(super.visible, {super.needsUser});
}
