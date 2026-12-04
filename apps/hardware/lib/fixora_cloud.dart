import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

class FixoraShopCloud {
  static Future<void> initialize() async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  }

  static Future<User> _signedInUser() async {
    final auth = FirebaseAuth.instance;
    return auth.currentUser ?? (await auth.signInAnonymously()).user!;
  }

  static Future<void> publishShop({
    required Map<String, Object> profile,
    required List<Map<String, Object>> listings,
    required bool isOpen,
  }) async {
    final user = await _signedInUser();
    await FirebaseFirestore.instance.collection('shops').doc(user.uid).set({
      'ownerUid': user.uid,
      'setupComplete': true,
      'isOpen': isOpen,
      'shopName': profile['shopName'] ?? '',
      'address': profile['address'] ?? '',
      'area': profile['area'] ?? '',
      'pincode': profile['pincode'] ?? '',
      'shopType': profile['shopType'] ?? '',
      'listings': listings,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
