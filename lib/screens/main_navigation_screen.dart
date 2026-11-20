
import "dart:async";

import "package:flutter/material.dart";

import "../services/payment_deep_link_service.dart";
import "../services/purchase_service.dart";

import "home_screen.dart";
import "search/search_screen.dart";
import "my_events_screen.dart";
import "tickets_screen.dart";
import "settings/settings_screen.dart";

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({
    super.key,
  });

  @override
  State<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState
    extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  final PurchaseService _purchaseService =
      PurchaseService();

  final Set<String> _handledPurchaseIds = {};

  bool _processingPaymentReturn = false;

  /*
  |--------------------------------------------------------------------------
  | Init
  |--------------------------------------------------------------------------
  */

  @override
  void initState() {
    super.initState();

    _pages = [
      const HomeScreen(),

      const SearchScreen(),

      MyEventsScreen(
        onDiscover: () {
          _selectTab(0);
        },
      ),

      const TicketsScreen(),

      const SettingsScreen(),
    ];

    _initializePaymentDeepLinks();
  }

  /*
  |--------------------------------------------------------------------------
  | Initialize Payment Deep Links
  |--------------------------------------------------------------------------
  |
  | Expected return URL:
  |
  | wowyou://payment-return?purchase=PURCHASE_ID
  |
  */

  Future<void> _initializePaymentDeepLinks() async {
    try {
      await PaymentDeepLinkService.instance.initialize(
        onPaymentReturn: (purchaseId) {
          _handlePaymentReturn(purchaseId);
        },
      );
    } catch (error) {
      debugPrint(
        "PAYMENT DEEP LINK INITIALIZATION ERROR: $error",
      );
    }
  }

  /*
  |--------------------------------------------------------------------------
  | Handle Payment Return
  |--------------------------------------------------------------------------
  */

  Future<void> _handlePaymentReturn(
    String purchaseId,
  ) async {
    final normalizedPurchaseId = purchaseId.trim();

    if (normalizedPurchaseId.isEmpty) {
      return;
    }

    if (_handledPurchaseIds.contains(
      normalizedPurchaseId,
    )) {
      return;
    }

    if (_processingPaymentReturn) {
      debugPrint(
        "PAYMENT RETURN ALREADY PROCESSING.",
      );
      return;
    }

    _handledPurchaseIds.add(
      normalizedPurchaseId,
    );

    _processingPaymentReturn = true;

    debugPrint(
      "PROCESSING PAYMENT RETURN: $normalizedPurchaseId",
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Verifying your payment...",
          ),
          duration: Duration(seconds: 3),
        ),
      );
    }

    try {
      final purchase =
          await _purchaseService.waitForPayment(
        purchaseId: normalizedPurchaseId,
      );

      if (!mounted) {
        return;
      }

      if (purchase == null) {
        _handledPurchaseIds.remove(
          normalizedPurchaseId,
        );

        _showPaymentMessage(
          "Payment is still being processed. "
          "Please check your tickets again shortly.",
        );

        return;
      }

      final status =
          purchase["status"]?.toString().toUpperCase();

      if (_purchaseService.isPaymentConfirmed(
        purchase,
      )) {
        _refreshTicketsTab(
          normalizedPurchaseId,
        );

        _showPaymentMessage(
          "Payment successful! Your ticket is ready.",
        );

        return;
      }

      if (status == "FAILED") {
        _showPaymentMessage(
          "Your payment was not successful. "
          "Please try again.",
        );
        return;
      }

      if (status == "CANCELLED") {
        _showPaymentMessage(
          "Payment was cancelled.",
        );
        return;
      }

      if (status == "EXPIRED") {
        _showPaymentMessage(
          "Your payment session has expired.",
        );
        return;
      }

      _handledPurchaseIds.remove(
        normalizedPurchaseId,
      );

      _showPaymentMessage(
        "Payment has not been confirmed yet. "
        "Please check your tickets shortly.",
      );
    } catch (error) {
      _handledPurchaseIds.remove(
        normalizedPurchaseId,
      );

      debugPrint(
        "PAYMENT RETURN VERIFICATION ERROR: $error",
      );

      if (mounted) {
        _showPaymentMessage(
          "We couldn't verify your payment right now. "
          "Please check your tickets again.",
        );
      }
    } finally {
      _processingPaymentReturn = false;
    }
  }

  /*
  |--------------------------------------------------------------------------
  | Refresh Tickets Tab
  |--------------------------------------------------------------------------
  */

  void _refreshTicketsTab(
    String purchaseId,
  ) {
    if (!mounted) {
      return;
    }

    setState(() {
      _pages[3] = TicketsScreen(
        key: ValueKey(
          "tickets-$purchaseId-"
          "${DateTime.now().microsecondsSinceEpoch}",
        ),
      );

      _currentIndex = 3;
    });
  }

  /*
  |--------------------------------------------------------------------------
  | Payment Message
  |--------------------------------------------------------------------------
  */

  void _showPaymentMessage(
    String message,
  ) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 5),
        ),
      );
  }

  /*
  |--------------------------------------------------------------------------
  | Select Tab
  |--------------------------------------------------------------------------
  */

  void _selectTab(
    int index,
  ) {
    if (_currentIndex == index) {
      return;
    }

    setState(() {
      _currentIndex = index;
    });
  }

  /*
  |--------------------------------------------------------------------------
  | Dispose
  |--------------------------------------------------------------------------
  */

  @override
  void dispose() {
    unawaited(
      PaymentDeepLinkService.instance.dispose(),
    );

    super.dispose();
  }

  /*
  |--------------------------------------------------------------------------
  | Build
  |--------------------------------------------------------------------------
  */

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,

        onDestinationSelected: _selectTab,

        destinations: const [
          NavigationDestination(
            icon: Icon(
              Icons.home_outlined,
            ),
            selectedIcon: Icon(
              Icons.home,
            ),
            label: "Home",
          ),

          NavigationDestination(
            icon: Icon(
              Icons.search_outlined,
            ),
            selectedIcon: Icon(
              Icons.search,
            ),
            label: "Search",
          ),

          NavigationDestination(
            icon: Icon(
              Icons.event_outlined,
            ),
            selectedIcon: Icon(
              Icons.event,
            ),
            label: "Events",
          ),

          NavigationDestination(
            icon: Icon(
              Icons.confirmation_number_outlined,
            ),
            selectedIcon: Icon(
              Icons.confirmation_number,
            ),
            label: "Tickets",
          ),

          NavigationDestination(
            icon: Icon(
              Icons.settings_outlined,
            ),
            selectedIcon: Icon(
              Icons.settings,
            ),
            label: "Settings",
          ),
        ],
      ),
    );
  }
}
