import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

class FixoraPartnerShop {
  const FixoraPartnerShop({
    required this.id,
    required this.name,
    required this.address,
    required this.area,
    required this.pincode,
    required this.isOpen,
    required this.listings,
  });

  final String id;
  final String name;
  final String address;
  final String area;
  final String pincode;
  final bool isOpen;
  final List<Map<String, dynamic>> listings;

  String get locationLabel =>
      [area, pincode].where((part) => part.isNotEmpty).join(' · ');
}

class FixoraTechnicianCloud {
  static Future<void> initialize() async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  }

  static Future<User> _signedInUser() async {
    final auth = FirebaseAuth.instance;
    return auth.currentUser ?? (await auth.signInAnonymously()).user!;
  }

  static Future<List<FixoraPartnerShop>> loadRegisteredShops() async {
    await _signedInUser();
    final snapshot = await FirebaseFirestore.instance
        .collection('shops')
        .where('setupComplete', isEqualTo: true)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final rawListings = data['listings'] as List<dynamic>? ?? const [];
      return FixoraPartnerShop(
        id: doc.id,
        name: data['shopName'] as String? ?? 'Hardware shop',
        address: data['address'] as String? ?? '',
        area: data['area'] as String? ?? '',
        pincode: data['pincode'] as String? ?? '',
        isOpen: data['isOpen'] as bool? ?? false,
        listings: rawListings.whereType<Map<String, dynamic>>().toList(),
      );
    }).toList();
  }
}
