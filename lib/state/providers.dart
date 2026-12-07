import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clinic_store.dart';

final clinicStoreProvider = ChangeNotifierProvider<ClinicStore>((ref) {
  final store = ClinicStore();
  store.hydrate();
  return store;
});
