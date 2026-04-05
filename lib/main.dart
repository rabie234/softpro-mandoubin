import 'package:flutter/material.dart';
import 'package:softpro_mandoubin/app.dart';
import 'package:permission_handler/permission_handler.dart';

/// Global SharedPreferences Instance

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // default to English

  runApp(App());
}

Future<void> requestBluetoothPermissions() async {
  await [
    Permission.bluetooth,
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.location,
  ].request();
}
