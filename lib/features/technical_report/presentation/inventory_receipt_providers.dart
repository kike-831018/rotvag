import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rotvag/core/firebase/firebase_providers.dart';
import '../data/inventory_receipt_repository.dart';

final inventoryReceiptRepositoryProvider = Provider(
  (ref) => InventoryReceiptRepository(ref.watch(firestoreProvider)),
);
