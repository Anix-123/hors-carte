import 'package:flutter/widgets.dart';

import 'app.dart';
import 'services/offline_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await const OfflineService().configure();
  runApp(const HorsCarteApp());
}
