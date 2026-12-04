import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

Page<T> accessiblePlatformPage<T>({
  required Widget child,
  String? name,
  Object? arguments,
  String? restorationId,
  LocalKey? key,
  bool allowSnapshotting = true,
  bool fullscreenDialog = false,
  bool maintainState = true,
  String? title,
}) {
  if (Platform.isIOS) {
    return CupertinoPage(
      child: child,
      allowSnapshotting: allowSnapshotting,
      arguments: arguments,
      fullscreenDialog: fullscreenDialog,
      key: key,
      maintainState: maintainState,
      name: name,
      restorationId: restorationId,
      title: title,
    );
  }
  // Android, and desktop builds used during development.
  return MaterialPage(
    child: child,
    name: name,
    restorationId: restorationId,
    arguments: arguments,
    allowSnapshotting: allowSnapshotting,
    fullscreenDialog: fullscreenDialog,
    key: key,
    maintainState: maintainState,
  );
}
