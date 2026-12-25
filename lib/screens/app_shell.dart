import 'package:flutter/material.dart';

import '../services/customer_identity_service.dart';
import '../services/owner_service.dart';
import '../services/push_service.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../state/address_state.dart';
import '../state/customer_session_state.dart';

import 'home_screen.dart';
import 'shop_screen.dart';
import 'cart_screen.dart';
import 'club_screen.dart';
import 'prescription_screen.dart';
import 'account_screen.dart';
import 'owner_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialLink});

  /// Set when the app was opened by the bmp://card link on the back of the
  /// membership card.
  final String? initialLink;

  static _AppShellState? _current;

  static void openCartTab() {
    _current?.showCartTab();
  }

  static void openOwnerTab() {
    _current?.showOwnerTab();
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;

  void showCartTab() {
    if (!mounted) return;
    setState(() {
      index = 2;
    });
  }

  void showOwnerTab() {
    if (!mounted || !isOwner) return;
    setState(() {
      index = 5;
    });
  }

  void openClub() {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ClubScreen(app: app)),
    );
  }

  final cart = CartState();
  final app = AppState();
  final addresses = AddressState();
  final session = CustomerSessionState();
  final ownerService = OwnerService();
  final push = PushService();

  bool isOwner = false;

  @override
  void initState() {
    super.initState();
    final previous = AppShell._current;
    AppShell._current = this;
    if (widget.initialLink != null && widget.initialLink!.contains('card')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (previous != null) {
          // The app was already open: close this second shell and let the
          // first one show the card.
          Navigator.of(context).maybePop();
          AppShell._current = previous;
          previous.openClub();
          return;
        }
        openClub();
      });
    }
    PushService.onOpenOwner = AppShell.openOwnerTab;
    session.addListener(_onSessionChange);
    push.start();
    session.restore().then((_) {
      if (session.isAuthenticated) {
        addresses.loadRemote();
        CustomerIdentityService().syncFromAuth();
        push.register();
      }
      _loadOwner();
    });
  }

  void _onSessionChange() {
    if (session.isAuthenticated) {
      addresses.loadRemote();
      CustomerIdentityService().syncFromAuth();
      push.register();
    }
    _loadOwner();
  }

  Future<void> _loadOwner() async {
    final owner = await ownerService.isOwner();
    if (!mounted) return;
    if (owner != isOwner) {
      setState(() => isOwner = owner);
    }
  }

  @override
  void dispose() {
    if (AppShell._current == this) {
      AppShell._current = null;
      PushService.onOpenOwner = null;
    }
    session.removeListener(_onSessionChange);
    push.dispose();
    session.dispose();
    addresses.dispose();
    cart.dispose();
    app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        cart: cart,
        app: app,
        onShop: () => setState(() => index = 1),
        onOpenPrescription: () => setState(() => index = 3),
      ),
      ShopScreen(
        cart: cart,
        app: app,
      ),
      CartScreen(
        cart: cart,
        app: app,
        addresses: addresses,
        session: session,
      ),
      PrescriptionScreen(
        app: app,
        session: session,
      ),
      AccountScreen(
        addresses: addresses,
        session: session,
        app: app,
        cart: cart,
      ),
      if (isOwner)
        OwnerScreen(
          app: app,
        ),
    ];

    final safeIndex = index < screens.length ? index : 0;

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: safeIndex,
          children: screens,
        ),
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: cart,
        builder: (context, _) => NavigationBar(
          selectedIndex: safeIndex,
          onDestinationSelected: (value) {
            setState(() => index = value);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'الرئيسية',
            ),
            const NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'المتجر',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: cart.count > 0,
                label: Text('${cart.count}'),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
              label: 'السلة',
            ),
            const NavigationDestination(
              icon: Icon(Icons.document_scanner_outlined),
              label: 'الروشتة',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'حسابي',
            ),
            if (isOwner)
              const NavigationDestination(
                icon: Icon(Icons.admin_panel_settings_outlined),
                selectedIcon: Icon(Icons.admin_panel_settings),
                label: 'الأونر',
              ),
          ],
        ),
      ),
    );
  }
}
