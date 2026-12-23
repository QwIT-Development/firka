/// The WIT types share names with firka_api and Flutter, so they live in
/// `package:firka_plugin_core/wit.dart`, meant to be imported `as wit`.
library;

export 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show ExternalLibrary;
export 'src/calls.dart';
export 'src/plugins.dart';
export 'src/rust/api/plugins.dart'
    show
        BackendInfo,
        EnumOptionInfo,
        PluginCallError,
        PluginErrorKind,
        PlatformInfo,
        PluginInfo,
        RuntimeOptions,
        ScreenInfo,
        SettingInfo,
        SubPlatformInfo;
