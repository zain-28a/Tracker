import 'package:sembast_web/sembast_web.dart';

/// Opens the IndexedDB database [name] of this origin.
Future<Database> openAppDatabase(String name) => databaseFactoryWeb.openDatabase(name);
