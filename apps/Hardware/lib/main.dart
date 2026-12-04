import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixora_cloud.dart';

const _ink = Color(0xFF173B32);
const _green = Color(0xFF14865B);
const _mint = Color(0xFFE7F6EF);
const _page = Color(0xFFF3F7F5);
const _muted = Color(0xFF71837B);
const _line = Color(0xFFE2EBE6);
const _amber = Color(0xFFB97409);
const _purple = Color(0xFF7654C7);
const _storeKey = 'fixora_hardware_shop_state_v1';
const _emptyShopProfile = ShopProfile(
  shopName: '',
  ownerName: '',
  phone: '',
  email: '',
  address: '',
  area: '',
  pincode: '',
  shopType: 'Electrical & hardware',
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await FixoraShopCloud.initialize();
  } catch (_) {
    // The local shop profile remains usable if the device is offline.
  }
  runApp(const FixoraShopApp());
}

class FixoraShopApp extends StatelessWidget {
  const FixoraShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: _green);
    return MaterialApp(
      title: 'Fixora Hardware Partner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: _page,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: _page,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      home: const ShopHomePage(),
    );
  }
}

enum ShopOrderStatus {
  newRequest,
  quoteSent,
  selected,
  preparing,
  ready,
  collected,
}

extension ShopOrderStatusView on ShopOrderStatus {
  String get label => switch (this) {
    ShopOrderStatus.newRequest => 'New request',
    ShopOrderStatus.quoteSent => 'Quote sent',
    ShopOrderStatus.selected => 'Selected by technician',
    ShopOrderStatus.preparing => 'Preparing',
    ShopOrderStatus.ready => 'Ready for pickup',
    ShopOrderStatus.collected => 'Handed over',
  };

  Color get accent => switch (this) {
    ShopOrderStatus.newRequest => _green,
    ShopOrderStatus.quoteSent => const Color(0xFF1769E0),
    ShopOrderStatus.selected => _purple,
    ShopOrderStatus.preparing => _amber,
    ShopOrderStatus.ready => _green,
    ShopOrderStatus.collected => _muted,
  };

  Color get tint => switch (this) {
    ShopOrderStatus.newRequest => _mint,
    ShopOrderStatus.quoteSent => const Color(0xFFEAF1FF),
    ShopOrderStatus.selected => const Color(0xFFF1EDFF),
    ShopOrderStatus.preparing => const Color(0xFFFFF3DA),
    ShopOrderStatus.ready => _mint,
    ShopOrderStatus.collected => const Color(0xFFF0F3F2),
  };
}

class ShopPartLine {
  const ShopPartLine({
    required this.name,
    required this.specification,
    required this.quantity,
    required this.unit,
    required this.quotePrice,
  });

  final String name;
  final String specification;
  final int quantity;
  final String unit;
  final int quotePrice;

  int get lineTotal => quantity * quotePrice;

  ShopPartLine copyWith({int? quotePrice}) => ShopPartLine(
    name: name,
    specification: specification,
    quantity: quantity,
    unit: unit,
    quotePrice: quotePrice ?? this.quotePrice,
  );

  Map<String, Object> toJson() => {
    'name': name,
    'specification': specification,
    'quantity': quantity,
    'unit': unit,
    'quotePrice': quotePrice,
  };

  factory ShopPartLine.fromJson(Map<String, dynamic> json) => ShopPartLine(
    name: json['name'] as String? ?? 'Electrical part',
    specification: json['specification'] as String? ?? '',
    quantity: json['quantity'] as int? ?? 1,
    unit: json['unit'] as String? ?? 'pc',
    quotePrice: json['quotePrice'] as int? ?? 0,
  );
}

class ShopProfile {
  const ShopProfile({
    required this.shopName,
    required this.ownerName,
    required this.phone,
    required this.email,
    required this.address,
    required this.area,
    required this.pincode,
    required this.shopType,
    this.gstNumber = '',
  });

  final String shopName;
  final String ownerName;
  final String phone;
  final String email;
  final String address;
  final String area;
  final String pincode;
  final String shopType;
  final String gstNumber;

  Map<String, Object> toJson() => {
    'shopName': shopName,
    'ownerName': ownerName,
    'phone': phone,
    'email': email,
    'address': address,
    'area': area,
    'pincode': pincode,
    'shopType': shopType,
    'gstNumber': gstNumber,
  };

  factory ShopProfile.fromJson(Map<String, dynamic> json) => ShopProfile(
    shopName: json['shopName'] as String? ?? '',
    ownerName: json['ownerName'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    email: json['email'] as String? ?? '',
    address: json['address'] as String? ?? '',
    area: json['area'] as String? ?? '',
    pincode: json['pincode'] as String? ?? '',
    shopType: json['shopType'] as String? ?? 'Electrical & hardware',
    gstNumber: json['gstNumber'] as String? ?? '',
  );
}

class ShopListing {
  const ShopListing({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.unit,
    required this.price,
    required this.stock,
    this.active = true,
  });

  final String id;
  final String name;
  final String brand;
  final String category;
  final String unit;
  final int price;
  final int stock;
  final bool active;

  ShopListing copyWith({
    String? id,
    String? name,
    String? brand,
    String? category,
    String? unit,
    int? price,
    int? stock,
    bool? active,
  }) => ShopListing(
    id: id ?? this.id,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    category: category ?? this.category,
    unit: unit ?? this.unit,
    price: price ?? this.price,
    stock: stock ?? this.stock,
    active: active ?? this.active,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'category': category,
    'unit': unit,
    'price': price,
    'stock': stock,
    'active': active,
  };

  factory ShopListing.fromJson(Map<String, dynamic> json) => ShopListing(
    id:
        json['id'] as String? ??
        DateTime.now().microsecondsSinceEpoch.toString(),
    name: json['name'] as String? ?? 'Product',
    brand: json['brand'] as String? ?? '',
    category: json['category'] as String? ?? 'Electrical',
    unit: json['unit'] as String? ?? 'pc',
    price: json['price'] as int? ?? 0,
    stock: json['stock'] as int? ?? 0,
    active: json['active'] as bool? ?? true,
  );
}

class ShopOrder {
  const ShopOrder({
    required this.id,
    required this.jobTitle,
    required this.technician,
    required this.area,
    required this.requestedAt,
    required this.status,
    required this.parts,
  });

  final String id;
  final String jobTitle;
  final String technician;
  final String area;
  final DateTime requestedAt;
  final ShopOrderStatus status;
  final List<ShopPartLine> parts;

  int get quoteTotal => parts.fold(0, (sum, part) => sum + part.lineTotal);

  ShopOrder copyWith({ShopOrderStatus? status, List<ShopPartLine>? parts}) =>
      ShopOrder(
        id: id,
        jobTitle: jobTitle,
        technician: technician,
        area: area,
        requestedAt: requestedAt,
        status: status ?? this.status,
        parts: parts ?? this.parts,
      );

  Map<String, Object> toJson() => {
    'id': id,
    'jobTitle': jobTitle,
    'technician': technician,
    'area': area,
    'requestedAt': requestedAt.toIso8601String(),
    'status': status.name,
    'parts': parts.map((part) => part.toJson()).toList(),
  };

  factory ShopOrder.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'newRequest';
    return ShopOrder(
      id: json['id'] as String? ?? 'FX-0000',
      jobTitle: json['jobTitle'] as String? ?? 'Electrical repair',
      technician: json['technician'] as String? ?? 'Fixora technician',
      area: json['area'] as String? ?? 'Indiranagar',
      requestedAt:
          DateTime.tryParse(json['requestedAt'] as String? ?? '') ??
          DateTime.now(),
      status: ShopOrderStatus.values.firstWhere(
        (status) => status.name == statusName,
        orElse: () => ShopOrderStatus.newRequest,
      ),
      parts: (json['parts'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ShopPartLine.fromJson)
          .toList(),
    );
  }
}

class ShopHomePage extends StatefulWidget {
  const ShopHomePage({super.key});

  @override
  State<ShopHomePage> createState() => _ShopHomePageState();
}

class _ShopHomePageState extends State<ShopHomePage> {
  int _tab = 0;
  bool _isOpen = false;
  bool _setupComplete = false;
  ShopProfile _profile = _emptyShopProfile;
  List<ShopListing> _listings = [];
  bool _isLoading = true;
  String _orderFilter = 'All';
  String _search = '';
  List<ShopOrder> _orders = [];
  String _cloudStatus = 'Connecting to Fixora network…';
  Future<void> _cloudWriteTail = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storeKey);
      if (raw != null) {
        final saved = jsonDecode(raw) as Map<String, dynamic>;
        _isOpen = saved['isOpen'] as bool? ?? false;
        _setupComplete = saved['setupComplete'] as bool? ?? false;
        final profileData = saved['profile'];
        if (profileData is Map<String, dynamic>) {
          _profile = ShopProfile.fromJson(profileData);
        }
        final listingData = saved['listings'];
        if (listingData is List<dynamic>) {
          _listings = listingData
              .whereType<Map<String, dynamic>>()
              .map(ShopListing.fromJson)
              .toList();
        }
        _orders = (saved['orders'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ShopOrder.fromJson)
            .toList();
        // Older builds wrote fictional demo content into local storage.
        // Clear those seeded records once, but preserve any shop details the
        // owner has actually entered.
        final isOldSampleProfile =
            _profile.shopName == 'Gupta Electricals & Hardware';
        if (isOldSampleProfile) {
          _profile = _emptyShopProfile;
          _setupComplete = false;
        }
        if (_profile.shopName.trim().isEmpty) _setupComplete = false;
        _listings = _listings
            .where((item) => !RegExp(r'^SKU-10[1-7]$').hasMatch(item.id))
            .toList();
        _orders = _orders
            .where(
              (order) => !{'FX-1052', 'FX-1049', 'FX-1045'}.contains(order.id),
            )
            .toList();
      }
    } catch (_) {
      // Keep the registration flow usable if saved local data is unreadable.
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
    _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storeKey,
        jsonEncode({
          'isOpen': _isOpen,
          'setupComplete': _setupComplete,
          'profile': _profile.toJson(),
          'listings': _listings.map((item) => item.toJson()).toList(),
          'orders': _orders.map((order) => order.toJson()).toList(),
        }),
      );
    } catch (_) {
      // Keep the shop flow usable if the device is temporarily offline.
    }

    if (!_setupComplete) return;
    final profile = _profile.toJson();
    final listings = _listings.map((item) => item.toJson()).toList();
    final isOpen = _isOpen;
    if (mounted) setState(() => _cloudStatus = 'Syncing shop and listings…');
    final write = _cloudWriteTail.then(
      (_) => FixoraShopCloud.publishShop(
        profile: profile,
        listings: listings,
        isOpen: isOpen,
      ),
    );
    _cloudWriteTail = write.catchError((_) {});
    try {
      await write;
      if (mounted) {
        setState(() => _cloudStatus = 'Connected · listings are shared');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _cloudStatus = 'Saved on this device · waiting to sync');
      }
    }
  }

  void _updateOrder(ShopOrder updated) {
    setState(() {
      _orders = _orders
          .map((order) => order.id == updated.id ? updated : order)
          .toList();
    });
    _save();
  }

  void _completeSetup(ShopProfile profile, List<ShopListing> listings) {
    setState(() {
      _profile = profile;
      _listings = listings;
      _setupComplete = true;
    });
    _save();
  }

  void _updateProfile(ShopProfile profile, List<ShopListing> listings) {
    setState(() {
      _profile = profile;
      _listings = listings;
    });
    _save();
  }

  void _replaceListings(List<ShopListing> listings) {
    setState(() => _listings = listings);
    _save();
  }

  void _openShopSetup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShopSetupFlow(
          initialProfile: _profile,
          initialListings: _listings,
          onComplete: _updateProfile,
        ),
      ),
    );
  }

  void _toggleOpen(bool value) {
    setState(() => _isOpen = value);
    _save();
  }

  List<ShopOrder> get _visibleOrders {
    final query = _search.trim().toLowerCase();
    return _orders.where((order) {
      final matchesFilter = switch (_orderFilter) {
        'New' => order.status == ShopOrderStatus.newRequest,
        'Quoted' => order.status == ShopOrderStatus.quoteSent,
        'Preparing' =>
          order.status == ShopOrderStatus.preparing ||
              order.status == ShopOrderStatus.selected,
        'Ready' => order.status == ShopOrderStatus.ready,
        'Completed' => order.status == ShopOrderStatus.collected,
        _ => true,
      };
      final matchesQuery =
          query.isEmpty ||
          '${order.id} ${order.jobTitle} ${order.technician} ${order.area}'
              .toLowerCase()
              .contains(query);
      return matchesFilter && matchesQuery;
    }).toList()..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
  }

  void _openOrder(ShopOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ShopOrderDetailPage(order: order, onUpdate: _updateOrder),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _page,
        body: Center(child: CircularProgressIndicator(color: _green)),
      );
    }

    if (!_setupComplete) {
      return ShopSetupFlow(
        initialProfile: _profile,
        initialListings: _listings,
        onComplete: _completeSetup,
        firstSetup: true,
      );
    }

    final tabs = [
      ShopOverviewView(
        orders: _orders,
        ownerName: _profile.ownerName,
        isOpen: _isOpen,
        onToggleOpen: _toggleOpen,
        onOpenOrders: () => setState(() => _tab = 1),
        onOpenOrder: _openOrder,
      ),
      ShopOrdersView(
        orders: _visibleOrders,
        filter: _orderFilter,
        search: _search,
        onFilter: (filter) => setState(() => _orderFilter = filter),
        onSearch: (search) => setState(() => _search = search),
        onOpenOrder: _openOrder,
      ),
      ShopInventoryView(listings: _listings, onChanged: _replaceListings),
      ShopProfileView(
        profile: _profile,
        listingCount: _listings.length,
        isOpen: _isOpen,
        onToggleOpen: _toggleOpen,
        onEdit: _openShopSetup,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.storefront_rounded, color: Colors.white),
            ),
            const SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fixora Hardware Partner',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _cloudStatus,
                  style: TextStyle(
                    color: _cloudStatus.startsWith('Connected')
                        ? _green
                        : _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Store profile',
            onPressed: () => setState(() => _tab = 3),
            icon: const Icon(Icons.account_circle_outlined),
            color: _ink,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(index: _tab, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        height: 72,
        backgroundColor: Colors.white,
        indicatorColor: _mint,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Stock',
          ),
          NavigationDestination(
            icon: Icon(Icons.store_outlined),
            selectedIcon: Icon(Icons.store_rounded),
            label: 'Store',
          ),
        ],
      ),
    );
  }
}

class ShopOverviewView extends StatelessWidget {
  const ShopOverviewView({
    super.key,
    required this.orders,
    required this.ownerName,
    required this.isOpen,
    required this.onToggleOpen,
    required this.onOpenOrders,
    required this.onOpenOrder,
  });

  final List<ShopOrder> orders;
  final String ownerName;
  final bool isOpen;
  final ValueChanged<bool> onToggleOpen;
  final VoidCallback onOpenOrders;
  final ValueChanged<ShopOrder> onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final firstName = ownerName.trim().split(RegExp(r'\s+')).first;
    final greeting = firstName.isEmpty
        ? 'Good morning'
        : 'Good morning, $firstName';
    final newCount = orders
        .where((o) => o.status == ShopOrderStatus.newRequest)
        .length;
    final activeCount = orders
        .where(
          (o) =>
              o.status == ShopOrderStatus.preparing ||
              o.status == ShopOrderStatus.selected ||
              o.status == ShopOrderStatus.quoteSent,
        )
        .length;
    final readyCount = orders
        .where((o) => o.status == ShopOrderStatus.ready)
        .length;
    final latest = [...orders]
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 26),
          sliver: SliverList.list(
            children: [
              Text(
                greeting,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Your Fixora parts desk at a glance.',
                style: TextStyle(color: _muted, fontSize: 14),
              ),
              const SizedBox(height: 18),
              _StoreAvailabilityCard(isOpen: isOpen, onChanged: onToggleOpen),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      label: 'New requests',
                      value: '$newCount',
                      icon: Icons.mark_email_unread_outlined,
                      accent: _green,
                      tint: _mint,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricCard(
                      label: 'In progress',
                      value: '$activeCount',
                      icon: Icons.pending_actions_rounded,
                      accent: _purple,
                      tint: const Color(0xFFF1EDFF),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricCard(
                      label: 'Ready',
                      value: '$readyCount',
                      icon: Icons.inventory_2_outlined,
                      accent: _amber,
                      tint: const Color(0xFFFFF3DA),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              _SectionHeading(
                title: 'Parts requests',
                action: 'See all',
                onTap: onOpenOrders,
              ),
              const SizedBox(height: 11),
              if (latest.isEmpty)
                const _EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No requests yet',
                  message: 'New approved estimates will appear here when Fixora is connected.',
                )
              else
                for (final order in latest.take(3)) ...[
                  _RequestCard(order: order, onTap: () => onOpenOrder(order)),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 12),
              _QuickInfoCard(
                icon: Icons.link_rounded,
                title: 'Ready for app connection',
                message: 'Requests are saved on this device for now. Shared live orders will be connected through Fixora’s backend later.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StoreAvailabilityCard extends StatelessWidget {
  const _StoreAvailabilityCard({required this.isOpen, required this.onChanged});

  final bool isOpen;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF0B6747), Color(0xFF1B9A68)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: _green.withValues(alpha: 0.16),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            isOpen ? Icons.storefront_rounded : Icons.store_outlined,
            color: Colors.white,
            size: 25,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isOpen ? 'You’re open for requests' : 'Shop is paused',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isOpen
                    ? 'Technicians can send parts requests'
                    : 'New requests are temporarily paused',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: isOpen,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: const Color(0xFF8ADBB1),
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: Colors.black26,
        ),
      ],
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.tint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(11, 13, 10, 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: accent, size: 18),
        ),
        const SizedBox(height: 11),
        Text(
          value,
          style: const TextStyle(
            color: _ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class ShopOrdersView extends StatelessWidget {
  const ShopOrdersView({
    super.key,
    required this.orders,
    required this.filter,
    required this.search,
    required this.onFilter,
    required this.onSearch,
    required this.onOpenOrder,
  });

  final List<ShopOrder> orders;
  final String filter;
  final String search;
  final ValueChanged<String> onFilter;
  final ValueChanged<String> onSearch;
  final ValueChanged<ShopOrder> onOpenOrder;

  @override
  Widget build(BuildContext context) {
    const filters = ['All', 'New', 'Quoted', 'Preparing', 'Ready', 'Completed'];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Technician parts requests',
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Review requested parts, send a quote, and track pickup.',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE8F7EF), Color(0xFFF7FBF8)],
                  ),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFCBEBD8)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFFD6F2E1),
                      child: Icon(
                        Icons.handyman_rounded,
                        color: _green,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'From Fixora Technician Partner',
                            style: TextStyle(
                              color: _ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Approved parts lists will arrive here after app connection is enabled.',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 10,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Icon(Icons.sync_rounded, color: _green, size: 19),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('request-search'),
                onChanged: onSearch,
                decoration: InputDecoration(
                  hintText: 'Search job, part, or technician',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _line),
                  ),
                ),
                initialValue: search,
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final item in filters)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(item),
                          selected: filter == item,
                          onSelected: (_) => onFilter(item),
                          selectedColor: _green,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: filter == item ? _green : _line,
                          ),
                          labelStyle: TextStyle(
                            color: filter == item ? Colors.white : _muted,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: orders.isEmpty
              ? const _EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matching requests',
                  message: 'Try another filter or search term.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 3, 18, 24),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _RequestCard(
                    order: orders[index],
                    onTap: () => onOpenOrder(orders[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.order, required this.onTap});

  final ShopOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final when = order.requestedAt;
    final dateLabel =
        '${when.day.toString().padLeft(2, '0')}/${when.month.toString().padLeft(2, '0')}/${when.year} · '
        '${TimeOfDay.fromDateTime(when).format(context)}';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _StatusPill(status: order.status),
                  const Spacer(),
                  Text(
                    '#${order.id}',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: _mint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.electrical_services_rounded,
                      color: _green,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.jobTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${order.technician}  ·  ${order.area}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Requested $dateLabel',
                          style: const TextStyle(color: _muted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _muted),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: _line),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.inventory_2_outlined, size: 15, color: _muted),
                  const SizedBox(width: 6),
                  Text(
                    '${order.parts.length} part lines',
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  const Spacer(),
                  const Text(
                    'Quote total',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '₹${order.quoteTotal}',
                    style: const TextStyle(
                      color: _green,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final ShopOrderStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: status.tint,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      status.label.toUpperCase(),
      style: TextStyle(
        color: status.accent,
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.35,
      ),
    ),
  );
}

class ShopOrderDetailPage extends StatefulWidget {
  const ShopOrderDetailPage({
    required this.order,
    required this.onUpdate,
    super.key,
  });

  final ShopOrder order;
  final ValueChanged<ShopOrder> onUpdate;

  @override
  State<ShopOrderDetailPage> createState() => _ShopOrderDetailPageState();
}

class _ShopOrderDetailPageState extends State<ShopOrderDetailPage> {
  late ShopOrder _order = widget.order;

  String get _nextAction => switch (_order.status) {
    ShopOrderStatus.newRequest => 'Send parts quote',
    ShopOrderStatus.quoteSent => 'Simulate shop selection',
    ShopOrderStatus.selected => 'Start preparing parts',
    ShopOrderStatus.preparing => 'Mark ready for pickup',
    ShopOrderStatus.ready => 'Confirm parts handover',
    ShopOrderStatus.collected => 'Parts handed over',
  };

  ShopOrderStatus? get _nextStatus => switch (_order.status) {
    ShopOrderStatus.newRequest => ShopOrderStatus.quoteSent,
    ShopOrderStatus.quoteSent => ShopOrderStatus.selected,
    ShopOrderStatus.selected => ShopOrderStatus.preparing,
    ShopOrderStatus.preparing => ShopOrderStatus.ready,
    ShopOrderStatus.ready => ShopOrderStatus.collected,
    ShopOrderStatus.collected => null,
  };

  Future<void> _editPartPrice(int index) async {
    final part = _order.parts[index];
    final controller = TextEditingController(text: '${part.quotePrice}');
    final updatedPrice = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Quote ${part.name}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Price per ${part.unit}',
            prefixText: '₹ ',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value > 0) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: const Text('Save price'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updatedPrice == null || !mounted) return;
    final parts = [..._order.parts];
    parts[index] = part.copyWith(quotePrice: updatedPrice);
    final updated = _order.copyWith(parts: parts);
    setState(() => _order = updated);
    widget.onUpdate(updated);
  }

  Future<void> _advance() async {
    final next = _nextStatus;
    if (next == null) return;
    if (_order.status == ShopOrderStatus.quoteSent) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Demo selection'),
          content: const Text(
            'Simulate the technician choosing your shop so you can preview the preparation and pickup steps?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue demo'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }
    final updated = _order.copyWith(status: next);
    setState(() => _order = updated);
    widget.onUpdate(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (next) {
          ShopOrderStatus.quoteSent => 'Parts quote saved on this device.',
          ShopOrderStatus.selected => 'Demo: this shop was selected.',
          ShopOrderStatus.preparing => 'Parts preparation started.',
          ShopOrderStatus.ready => 'Request marked ready for pickup.',
          ShopOrderStatus.collected => 'Parts handover recorded.',
          _ => 'Request updated.',
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _order.status;
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        title: const Text(
          'Parts request',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          _StepProgress(status: status),
          const SizedBox(height: 15),
          _CardSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _StatusPill(status: status),
                    const Spacer(),
                    Text(
                      '#${_order.id}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  _order.jobTitle,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                _InfoRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Technician',
                  value: _order.technician,
                ),
                const SizedBox(height: 9),
                _InfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Pickup area',
                  value: _order.area,
                ),
                const SizedBox(height: 9),
                _InfoRow(
                  icon: Icons.verified_user_outlined,
                  label: 'Request source',
                  value: 'Estimate approved in Fixora',
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          _CardSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionHeading(title: 'Parts requested'),
                const SizedBox(height: 4),
                const Text(
                  'Check availability and confirm your quote.',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 13),
                for (var i = 0; i < _order.parts.length; i++) ...[
                  _PartQuoteRow(
                    part: _order.parts[i],
                    index: i + 1,
                    editable: status == ShopOrderStatus.newRequest,
                    onEdit: () => _editPartPrice(i),
                  ),
                  if (i != _order.parts.length - 1)
                    const Divider(height: 24, color: _line),
                ],
                const Divider(height: 26, color: _line),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Parts quote total',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '₹${_order.quoteTotal}',
                      style: const TextStyle(
                        color: _green,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Demo quote for parts only. The technician compares shop quotes before choosing.',
                  style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          _WorkflowInfo(status: status),
          const SizedBox(height: 14),
          const _QuickInfoCard(
            icon: Icons.lock_outline_rounded,
            title: 'Customer details stay private',
            message: 'This shop request contains the job and parts details needed to prepare the order. Customer contact details are not shown here.',
          ),
        ],
      ),
      bottomNavigationBar: status == ShopOrderStatus.collected
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text('Parts handed over'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            )
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: _line)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (status == ShopOrderStatus.quoteSent)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 7),
                        child: Text(
                          'Waiting for the technician to compare quotes',
                          style: TextStyle(color: _muted, fontSize: 11),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _advance,
                        icon: Icon(switch (status) {
                          ShopOrderStatus.newRequest => Icons.send_rounded,
                          ShopOrderStatus.quoteSent =>
                            Icons.check_circle_outline_rounded,
                          ShopOrderStatus.selected => Icons.play_arrow_rounded,
                          ShopOrderStatus.preparing =>
                            Icons.inventory_2_rounded,
                          ShopOrderStatus.ready => Icons.shopping_bag_rounded,
                          ShopOrderStatus.collected => Icons.check_rounded,
                        }),
                        label: Text(_nextAction),
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.status});
  final ShopOrderStatus status;

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('Quote', Icons.request_quote_outlined),
      ('Selected', Icons.check_circle_outline_rounded),
      ('Prepare', Icons.build_outlined),
      ('Ready', Icons.inventory_2_outlined),
      ('Handover', Icons.shopping_bag_outlined),
    ];
    final active = switch (status) {
      ShopOrderStatus.newRequest => 0,
      ShopOrderStatus.quoteSent => 1,
      ShopOrderStatus.selected => 2,
      ShopOrderStatus.preparing => 2,
      ShopOrderStatus.ready => 4,
      ShopOrderStatus.collected => 5,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: i < active
                          ? _green
                          : i == active
                          ? const Color(0xFFE9F5EF)
                          : const Color(0xFFF0F3F2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      i < active ? Icons.check_rounded : steps[i].$2,
                      color: i < active
                          ? Colors.white
                          : i == active
                          ? _green
                          : const Color(0xFF9AA9A2),
                      size: 17,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    steps[i].$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: i == active ? _ink : _muted,
                      fontSize: 9,
                      fontWeight: i == active
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (i < steps.length - 1)
              Container(
                width: 9,
                height: 2,
                color: i < active ? _green : _line,
                margin: const EdgeInsets.only(bottom: 18),
              ),
          ],
        ],
      ),
    );
  }
}

class _PartQuoteRow extends StatelessWidget {
  const _PartQuoteRow({
    required this.part,
    required this.index,
    required this.editable,
    required this.onEdit,
  });
  final ShopPartLine part;
  final int index;
  final bool editable;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 31,
        height: 31,
        decoration: BoxDecoration(
          color: _mint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            '$index',
            style: const TextStyle(
              color: _green,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              part.name,
              style: const TextStyle(
                color: _ink,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              part.specification,
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
            const SizedBox(height: 5),
            Text(
              '${part.quantity} ${part.unit}  ·  ₹${part.quotePrice} / ${part.unit}',
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Text(
        '₹${part.lineTotal}',
        style: const TextStyle(
          color: _ink,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _WorkflowInfo extends StatelessWidget {
  const _WorkflowInfo({required this.status});
  final ShopOrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, heading, copy) = switch (status) {
      ShopOrderStatus.newRequest => (
        Icons.rate_review_outlined,
        'Review this request',
        'Confirm that every listed item is available, then send your parts quote to the technician.',
      ),
      ShopOrderStatus.quoteSent => (
        Icons.compare_arrows_rounded,
        'Quote sent for comparison',
        'The technician can compare your quote with nearby partner shops before selecting one.',
      ),
      ShopOrderStatus.selected => (
        Icons.task_alt_rounded,
        'Your shop was selected',
        'The demo selection is confirmed. Start preparing the requested parts.',
      ),
      ShopOrderStatus.preparing => (
        Icons.inventory_2_outlined,
        'Prepare the order',
        'Keep the requested quantities together and mark the order ready when it can be collected.',
      ),
      ShopOrderStatus.ready => (
        Icons.storefront_outlined,
        'Ready for pickup',
        'Keep the parts aside for the Fixora technician and record the handover when collected.',
      ),
      ShopOrderStatus.collected => (
        Icons.check_circle_outline_rounded,
        'Handover complete',
        'The parts handover is saved in this shop demo’s request history.',
      ),
    };
    return _QuickInfoCard(icon: icon, title: heading, message: copy);
  }
}

class ShopSetupFlow extends StatefulWidget {
  const ShopSetupFlow({
    required this.initialProfile,
    required this.initialListings,
    required this.onComplete,
    this.firstSetup = false,
    super.key,
  });

  final ShopProfile initialProfile;
  final List<ShopListing> initialListings;
  final void Function(ShopProfile, List<ShopListing>) onComplete;
  final bool firstSetup;

  @override
  State<ShopSetupFlow> createState() => _ShopSetupFlowState();
}

class _ShopSetupFlowState extends State<ShopSetupFlow> {
  final _formKey = GlobalKey<FormState>();
  late final _shopName = TextEditingController(
    text: widget.initialProfile.shopName,
  );
  late final _ownerName = TextEditingController(
    text: widget.initialProfile.ownerName,
  );
  late final _phone = TextEditingController(text: widget.initialProfile.phone);
  late final _email = TextEditingController(text: widget.initialProfile.email);
  late final _address = TextEditingController(
    text: widget.initialProfile.address,
  );
  late final _area = TextEditingController(text: widget.initialProfile.area);
  late final _pincode = TextEditingController(
    text: widget.initialProfile.pincode,
  );
  late final _gstNumber = TextEditingController(
    text: widget.initialProfile.gstNumber,
  );
  late String _shopType = widget.initialProfile.shopType;
  late List<ShopListing> _listings = [...widget.initialListings];
  int _step = 0;

  @override
  void dispose() {
    _shopName.dispose();
    _ownerName.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _area.dispose();
    _pincode.dispose();
    _gstNumber.dispose();
    super.dispose();
  }

  ShopProfile get _profile => ShopProfile(
    shopName: _shopName.text.trim(),
    ownerName: _ownerName.text.trim(),
    phone: _phone.text.trim(),
    email: _email.text.trim(),
    address: _address.text.trim(),
    area: _area.text.trim(),
    pincode: _pincode.text.trim(),
    shopType: _shopType,
    gstNumber: _gstNumber.text.trim(),
  );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return 'Enter a valid phone number';
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (!value.contains('@') || !value.contains('.')) {
      return 'Enter a valid email';
    }
    return null;
  }

  Future<void> _editListing({ShopListing? listing}) async {
    final result = await showDialog<ShopListing>(
      context: context,
      builder: (_) => _ListingEditorDialog(listing: listing),
    );
    if (result == null || !mounted) return;
    setState(() {
      final index = _listings.indexWhere((item) => item.id == result.id);
      if (index < 0) {
        _listings = [..._listings, result];
      } else {
        _listings = [
          for (final item in _listings)
            if (item.id == result.id) result else item,
        ];
      }
    });
  }

  void _next() {
    if (_step == 0 && !(_formKey.currentState?.validate() ?? false)) return;
    if (_step == 1 && _listings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one product listing to continue.'),
        ),
      );
      return;
    }
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    widget.onComplete(_profile, List.unmodifiable(_listings));
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.firstSetup ? 'Set up your shop' : 'Edit shop profile';
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        leading: IconButton(
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      _SetupStepDot(
                        number: i + 1,
                        label: ['Shop details', 'Listings', 'Review'][i],
                        active: i == _step,
                        complete: i < _step,
                      ),
                      if (i < 2)
                        Expanded(
                          child: Container(
                            height: 2,
                            margin: const EdgeInsets.only(bottom: 18),
                            color: i < _step ? _green : _line,
                          ),
                        ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 3,
                    minHeight: 5,
                    color: _green,
                    backgroundColor: _mint,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              key: ValueKey(_step),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                if (_step == 0) _detailsStep(),
                if (_step == 1) _listingsStep(),
                if (_step == 2) _reviewStep(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 11, 18, 13),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _line)),
          ),
          child: Row(
            children: [
              if (_step > 0)
                OutlinedButton.icon(
                  onPressed: _back,
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: const Text('Back'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    side: const BorderSide(color: _line),
                    minimumSize: const Size(105, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                )
              else if (!widget.firstSetup)
                OutlinedButton(
                  onPressed: _back,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    side: const BorderSide(color: _line),
                    minimumSize: const Size(105, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _next,
                  icon: Icon(
                    _step == 2
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _step == 2
                        ? (widget.firstSetup ? 'Finish setup' : 'Save changes')
                        : 'Continue',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailsStep() => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SetupHeading(
          eyebrow: 'STEP 1 OF 3',
          title: 'Tell us about your shop',
          subtitle:
              'These details help technicians identify and contact your store.',
          icon: Icons.storefront_rounded,
        ),
        const SizedBox(height: 16),
        _SetupField(
          controller: _shopName,
          label: 'Shop / business name',
          icon: Icons.store_outlined,
          validator: _required,
        ),
        const SizedBox(height: 12),
        _SetupField(
          controller: _ownerName,
          label: 'Owner or manager name',
          icon: Icons.person_outline_rounded,
          validator: _required,
        ),
        const SizedBox(height: 12),
        _SetupField(
          controller: _phone,
          label: 'Shop contact number',
          icon: Icons.call_outlined,
          keyboardType: TextInputType.phone,
          validator: _validatePhone,
        ),
        const SizedBox(height: 12),
        _SetupField(
          controller: _email,
          label: 'Business email',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          validator: _validateEmail,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _shopType,
          decoration: _setupDecoration(
            'Shop category',
            Icons.category_outlined,
          ),
          items:
              const [
                    'Electrical & hardware',
                    'Electrical supplies',
                    'Plumbing & sanitary',
                    'General hardware',
                    'Other',
                  ]
                  .map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  )
                  .toList(),
          onChanged: (value) => setState(() => _shopType = value ?? _shopType),
        ),
        const SizedBox(height: 12),
        _SetupField(
          controller: _address,
          label: 'Street address',
          icon: Icons.location_on_outlined,
          validator: _required,
          maxLines: 2,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SetupField(
                controller: _area,
                label: 'Area / city',
                icon: Icons.map_outlined,
                validator: _required,
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 116,
              child: _SetupField(
                controller: _pincode,
                label: 'PIN code',
                icon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                validator: _required,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SetupField(
          controller: _gstNumber,
          label: 'GST number (optional)',
          icon: Icons.receipt_long_outlined,
        ),
        const SizedBox(height: 12),
        const _QuickInfoCard(
          icon: Icons.privacy_tip_outlined,
          title: 'Your shop profile',
          message: 'Your registered shop and listings sync to the Technician app through Fixora’s shared services.',
        ),
      ],
    ),
  );

  Widget _listingsStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _SetupHeading(
        eyebrow: 'STEP 2 OF 3',
        title: 'Build your product list',
        subtitle: 'Technicians will compare your listed parts, price, and available stock.',
        icon: Icons.inventory_2_rounded,
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: Text(
              '${_listings.length} product${_listings.length == 1 ? '' : 's'} listed',
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => _editListing(),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add product'),
            style: FilledButton.styleFrom(
              backgroundColor: _mint,
              foregroundColor: _greenDarkColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 11),
      for (final listing in _listings) ...[
        _SetupListingCard(
          listing: listing,
          onEdit: () => _editListing(listing: listing),
          onRemove: () => setState(
            () => _listings.removeWhere((item) => item.id == listing.id),
          ),
        ),
        const SizedBox(height: 9),
      ],
      if (_listings.isEmpty)
        const _EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'No products listed yet',
          message: 'Add products with a name, unit price, and current stock to continue.',
        ),
      const SizedBox(height: 5),
      const _QuickInfoCard(
        icon: Icons.tips_and_updates_outlined,
        title: 'Keep quotes current',
        message: 'Listing prices help technicians compare partner shops. You can still adjust an order-specific quote before sending it.',
      ),
    ],
  );

  Widget _reviewStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _SetupHeading(
        eyebrow: 'STEP 3 OF 3',
        title: 'Review your shop profile',
        subtitle: 'This is the information technicians will use to compare your shop.',
        icon: Icons.fact_check_outlined,
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0B6747), Color(0xFF1B9A68)],
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _shopName.text.trim().isEmpty
                            ? 'Your shop name'
                            : _shopName.text.trim(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _shopType,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            _ReviewLine(
              icon: Icons.person_outline_rounded,
              text: _ownerName.text.trim(),
            ),
            const SizedBox(height: 8),
            _ReviewLine(icon: Icons.call_outlined, text: _phone.text.trim()),
            const SizedBox(height: 8),
            _ReviewLine(icon: Icons.email_outlined, text: _email.text.trim()),
            const SizedBox(height: 8),
            _ReviewLine(
              icon: Icons.location_on_outlined,
              text:
                  '${_address.text.trim()}, ${_area.text.trim()} ${_pincode.text.trim()}',
            ),
            if (_gstNumber.text.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              _ReviewLine(
                icon: Icons.receipt_long_outlined,
                text: 'GST ${_gstNumber.text.trim()}',
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      _CardSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Technician-facing listings',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${_listings.length} items',
                  style: const TextStyle(
                    color: _green,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            for (final item in _listings.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: _green,
                      size: 17,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${item.brand} · ${item.stock} ${item.unit} in stock',
                            style: const TextStyle(color: _muted, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${item.price}/${item.unit}',
                      style: const TextStyle(
                        color: _green,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            if (_listings.length > 5)
              Text(
                'and ${_listings.length - 5} more listings',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const _QuickInfoCard(
        icon: Icons.cloud_sync_outlined,
        title: 'Ready for the next step',
        message: 'Completing setup saves this profile on your device. Live requests from the technician app will be connected in the shared-backend phase.',
      ),
    ],
  );
}

const _greenDarkColor = Color(0xFF0B6747);

class _SetupStepDot extends StatelessWidget {
  const _SetupStepDot({
    required this.number,
    required this.label,
    required this.active,
    required this.complete,
  });
  final int number;
  final String label;
  final bool active;
  final bool complete;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 78,
    child: Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: complete
                ? _green
                : active
                ? _mint
                : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: complete || active ? _green : _line,
              width: active ? 2 : 1,
            ),
          ),
          child: Center(
            child: complete
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 17)
                : Text(
                    '$number',
                    style: TextStyle(
                      color: active ? _green : _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? _ink : _muted,
            fontSize: 9,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _SetupHeading extends StatelessWidget {
  const _SetupHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: _mint,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(icon, color: _green, size: 25),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: const TextStyle(
                color: _green,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: _muted, fontSize: 11, height: 1.4),
            ),
          ],
        ),
      ),
    ],
  );
}

class _SetupField extends StatelessWidget {
  const _SetupField({
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    maxLines: maxLines,
    style: const TextStyle(
      color: _ink,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    decoration: _setupDecoration(label, icon),
  );
}

InputDecoration _setupDecoration(String label, IconData icon) =>
    InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _green, size: 19),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _green, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE05B58)),
      ),
    );

class _SetupListingCard extends StatelessWidget {
  const _SetupListingCard({
    required this.listing,
    required this.onEdit,
    required this.onRemove,
  });
  final ShopListing listing;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => _CardSurface(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: _green,
            size: 21,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                listing.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${listing.brand} · ${listing.category}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
              const SizedBox(height: 4),
              Text(
                '${listing.stock} ${listing.unit} in stock',
                style: TextStyle(
                  color: listing.active ? _green : _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₹${listing.price}',
              style: const TextStyle(
                color: _ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  tooltip: 'Edit listing',
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 17,
                    color: _green,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  tooltip: 'Remove listing',
                  icon: const Icon(
                    Icons.remove_circle_outline_rounded,
                    size: 18,
                    color: Color(0xFFD25B55),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}

class _ReviewLine extends StatelessWidget {
  const _ReviewLine({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: Colors.white.withValues(alpha: 0.8), size: 16),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontSize: 11,
            height: 1.35,
          ),
        ),
      ),
    ],
  );
}

class _ListingEditorDialog extends StatefulWidget {
  const _ListingEditorDialog({this.listing});
  final ShopListing? listing;
  @override
  State<_ListingEditorDialog> createState() => _ListingEditorDialogState();
}

class _ListingEditorDialogState extends State<_ListingEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.listing?.name ?? '');
  late final _brand = TextEditingController(text: widget.listing?.brand ?? '');
  late final _price = TextEditingController(
    text: widget.listing == null ? '' : '${widget.listing!.price}',
  );
  late final _stock = TextEditingController(
    text: widget.listing == null ? '' : '${widget.listing!.stock}',
  );
  late final _unit = TextEditingController(text: widget.listing?.unit ?? 'pc');
  late String _category = widget.listing?.category ?? 'Switches';
  late bool _active = widget.listing?.active ?? true;

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _price.dispose();
    _stock.dispose();
    _unit.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final price = int.tryParse(_price.text.trim());
    final stock = int.tryParse(_stock.text.trim());
    if (price == null || price <= 0 || stock == null || stock < 0) return;
    Navigator.pop(
      context,
      ShopListing(
        id:
            widget.listing?.id ??
            'SKU-${DateTime.now().microsecondsSinceEpoch}',
        name: _name.text.trim(),
        brand: _brand.text.trim(),
        category: _category,
        unit: _unit.text.trim(),
        price: price,
        stock: stock,
        active: _active,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.listing == null ? 'Add product listing' : 'Edit product listing',
      style: const TextStyle(color: _ink, fontWeight: FontWeight.w800),
    ),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                validator: _required,
                decoration: _setupDecoration(
                  'Product name',
                  Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _brand,
                validator: _required,
                decoration: _setupDecoration(
                  'Brand / specification',
                  Icons.sell_outlined,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: _setupDecoration(
                  'Category',
                  Icons.category_outlined,
                ),
                items:
                    const [
                          'Switches',
                          'Wires',
                          'Fans',
                          'Lighting',
                          'Tools',
                          'Other',
                        ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => _category = value ?? _category),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      validator: _required,
                      keyboardType: TextInputType.number,
                      decoration: _setupDecoration(
                        'Price (₹)',
                        Icons.currency_rupee_rounded,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  SizedBox(
                    width: 100,
                    child: TextFormField(
                      controller: _unit,
                      validator: _required,
                      decoration: _setupDecoration(
                        'Unit',
                        Icons.straighten_rounded,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _stock,
                validator: _required,
                keyboardType: TextInputType.number,
                decoration: _setupDecoration(
                  'Available stock',
                  Icons.warehouse_outlined,
                ),
              ),
              const SizedBox(height: 5),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Show in technician listings',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Turn off to hide this product temporarily',
                  style: TextStyle(color: _muted, fontSize: 10),
                ),
                value: _active,
                activeTrackColor: _green,
                onChanged: (value) => setState(() => _active = value),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _save,
        style: FilledButton.styleFrom(backgroundColor: _green),
        child: const Text('Save listing'),
      ),
    ],
  );
}

class ShopInventoryView extends StatefulWidget {
  const ShopInventoryView({
    required this.listings,
    required this.onChanged,
    super.key,
  });

  final List<ShopListing> listings;
  final ValueChanged<List<ShopListing>> onChanged;

  @override
  State<ShopInventoryView> createState() => _ShopInventoryViewState();
}

class _ShopInventoryViewState extends State<ShopInventoryView> {
  final _searchController = TextEditingController();
  String _category = 'All';
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _editListing([ShopListing? listing]) async {
    final updated = await showDialog<ShopListing>(
      context: context,
      builder: (_) => _ListingEditorDialog(listing: listing),
    );
    if (updated == null) return;
    final next = [...widget.listings];
    final index = next.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      next.insert(0, updated);
    } else {
      next[index] = updated;
    }
    widget.onChanged(next);
  }

  Future<void> _removeListing(ShopListing listing) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove listing?'),
        content: Text('“${listing.name}” will be removed from your catalogue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep listing'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB54747),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove == true) {
      widget.onChanged(
        widget.listings.where((item) => item.id != listing.id).toList(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = [
      'All',
      ...widget.listings.map((item) => item.category).toSet(),
    ];
    final items = widget.listings.where((item) {
      final categoryMatches = _category == 'All' || item.category == _category;
      final queryMatches =
          _search.isEmpty ||
          '${item.name} ${item.brand} ${item.category}'.toLowerCase().contains(
            _search.toLowerCase(),
          );
      return categoryMatches && queryMatches;
    }).toList();
    final activeCount = widget.listings.where((item) => item.active).length;
    final lowStockCount = widget.listings
        .where((item) => item.stock < 10)
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Product listings',
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Manage the products and prices technicians can see.',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _InventoryMetric(
                      label: 'Products',
                      value: '${widget.listings.length}',
                      icon: Icons.inventory_2_outlined,
                      color: _green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InventoryMetric(
                      label: 'Visible',
                      value: '$activeCount',
                      icon: Icons.visibility_outlined,
                      color: const Color(0xFF1769E0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InventoryMetric(
                      label: 'Low stock',
                      value: '$lowStockCount',
                      icon: Icons.warning_amber_rounded,
                      color: _amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _editListing(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add product'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(height: 11),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _search = value),
                decoration: InputDecoration(
                  hintText: 'Search your listings',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _search = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _line),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: category == _category,
                          selectedColor: _green,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: category == _category ? _green : _line,
                          ),
                          labelStyle: TextStyle(
                            color: category == _category
                                ? Colors.white
                                : _muted,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                          onSelected: (_) =>
                              setState(() => _category = category),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: _QuickInfoCard(
                    icon: Icons.inventory_2_outlined,
                    title: 'No matching products',
                    message: 'Add a listing or change your search and category filter.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 3, 18, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final lowStock = item.stock < 10;
                    return _CardSurface(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: _mint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _listingIcon(item.category),
                              color: _green,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    color: _ink,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${item.brand} · ${item.category}',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 5,
                                  children: [
                                    _MiniStatusPill(
                                      text: item.active ? 'Visible' : 'Hidden',
                                      color: item.active ? _green : _muted,
                                    ),
                                    _MiniStatusPill(
                                      text: lowStock
                                          ? 'Low stock · ${item.stock} ${item.unit}'
                                          : '${item.stock} ${item.unit} in stock',
                                      color: lowStock ? _amber : _muted,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 5),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '₹${item.price}',
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'per ${item.unit}',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 9,
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Listing options',
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.more_horiz_rounded,
                                  color: _muted,
                                ),
                                onSelected: (value) {
                                  if (value == 'edit') _editListing(item);
                                  if (value == 'remove') _removeListing(item);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit listing'),
                                  ),
                                  PopupMenuItem(
                                    value: 'remove',
                                    child: Text('Remove listing'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _InventoryMetric extends StatelessWidget {
  const _InventoryMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        Icon(icon, color: color, size: 17),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 9),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MiniStatusPill extends StatelessWidget {
  const _MiniStatusPill({required this.text, required this.color});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700),
    ),
  );
}

IconData _listingIcon(String category) => switch (category) {
  'Wires' => Icons.cable_rounded,
  'Fans' => Icons.air_rounded,
  'Lighting' => Icons.lightbulb_outline_rounded,
  'Tools' => Icons.build_outlined,
  _ => Icons.electrical_services_rounded,
};

class ShopProfileView extends StatelessWidget {
  const ShopProfileView({
    required this.profile,
    required this.listingCount,
    required this.isOpen,
    required this.onToggleOpen,
    required this.onEdit,
    super.key,
  });

  final ShopProfile profile;
  final int listingCount;
  final bool isOpen;
  final ValueChanged<bool> onToggleOpen;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 15, 18, 28),
    children: [
      const Text(
        'Store profile',
        style: TextStyle(
          color: _ink,
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 5),
      const Text(
        'Your business details and how technicians find your shop.',
        style: TextStyle(color: _muted, fontSize: 13),
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0B6747), Color(0xFF1B9A68)],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: Colors.white,
                size: 29,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.shopName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${profile.shopType} · ${profile.area}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _CardSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Business details',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.person_outline_rounded,
              label: 'Owner',
              value: profile.ownerName,
            ),
            const SizedBox(height: 13),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: profile.phone,
            ),
            const SizedBox(height: 13),
            _InfoRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: profile.email,
            ),
            const SizedBox(height: 13),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: 'Address',
              value: '${profile.address}, ${profile.area}',
            ),
            const SizedBox(height: 13),
            _InfoRow(
              icon: Icons.local_post_office_outlined,
              label: 'PIN code',
              value: profile.pincode,
            ),
            if (profile.gstNumber.isNotEmpty) ...[
              const SizedBox(height: 13),
              _InfoRow(
                icon: Icons.receipt_long_outlined,
                label: 'GST number',
                value: profile.gstNumber,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      _CardSurface(
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Accepting requests',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Pause or reopen your parts desk',
                        style: TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: isOpen,
                  activeThumbColor: Colors.white,
                  activeTrackColor: _green,
                  onChanged: onToggleOpen,
                ),
              ],
            ),
            const Divider(height: 22, color: _line),
            _InfoRow(
              icon: Icons.inventory_2_outlined,
              label: 'Product listings',
              value: '$listingCount products',
            ),
            const SizedBox(height: 13),
            _InfoRow(
              icon: Icons.delivery_dining_outlined,
              label: 'Fulfilment',
              value: 'Technician pickup',
            ),
            const SizedBox(height: 13),
            _InfoRow(
              icon: Icons.schedule_rounded,
              label: 'Shop hours',
              value: 'Set during business setup',
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const _QuickInfoCard(
        icon: Icons.info_outline_rounded,
        title: 'Shop app preview',
        message: 'Profile and product changes sync to the Technician app. Requests and ordering will be connected in a later step.',
      ),
    ],
  );
}

class _CardSurface extends StatelessWidget {
  const _CardSurface({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _line),
    ),
    child: child,
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: _green, size: 18),
      const SizedBox(width: 9),
      Expanded(
        child: Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(
            color: _ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (action != null)
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: _green,
            padding: EdgeInsets.zero,
          ),
          child: Text(
            action!,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
    ],
  );
}

class _QuickInfoCard extends StatelessWidget {
  const _QuickInfoCard({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFFEDF5F1),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFD8EBE1)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _green, size: 20),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: _mint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _green, size: 28),
          ),
          const SizedBox(height: 13),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    ),
  );
}
