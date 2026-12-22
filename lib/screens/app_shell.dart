import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../state/address_state.dart';
import '../state/customer_session_state.dart';

import 'home_screen.dart';
import 'shop_screen.dart';
import 'cart_screen.dart';
import 'prescription_screen.dart';
import 'account_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;

  final cart = CartState();
  final app = AppState();
  final addresses = AddressState();
  final session = CustomerSessionState();

  @override
  void initState() {
    super.initState();
    session.addListener(_onSessionChange);
    session.restore().then((_) {
      if (session.isAuthenticated) {
        addresses.loadRemote();
      }
    });
  }

  void _onSessionChange() {
    if (session.isAuthenticated) {
      addresses.loadRemote();
    }
  }

  @override
  void dispose() {
    session.removeListener(_onSessionChange);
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
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: screens,
        ),
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: cart,
        builder: (context, _) => NavigationBar(
          selectedIndex: index,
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
          ],
        ),
      ),
    );
  }
}
