import 'package:logger/logger.dart';

import 'app_config.dart';

final logger = Logger(
  printer: PrettyPrinter(),
  level: AppConfig.isDev ? Level.debug : Level.warning,
);
