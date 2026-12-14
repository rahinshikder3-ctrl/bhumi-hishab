import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_config_model.dart';

class ConfigService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Real-time stream of Admin Panel global settings
  Stream<AppConfigModel> watchGlobalConfig() {
    return _db.collection('app_config').doc('global').snapshots().map((doc) {
      if (!doc.exists) return const AppConfigModel();
      return AppConfigModel.fromFirestore(doc);
    });
  }
}
