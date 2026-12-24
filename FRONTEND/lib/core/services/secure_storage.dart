import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Keep a recovery copy during migration from the v9 Android storage format.
const appSecureStorage = FlutterSecureStorage(
  aOptions: AndroidOptions(migrateWithBackup: true),
);
