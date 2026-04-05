import 'package:get/get.dart';
import 'package:softpro_mandoubin/views/screens/cart.dart';
import 'package:softpro_mandoubin/views/screens/checkoutPage.dart';
import 'package:softpro_mandoubin/views/screens/config.dart';
import 'package:softpro_mandoubin/views/screens/home.dart';
import 'package:softpro_mandoubin/views/screens/login.dart';
import 'package:softpro_mandoubin/views/screens/orders.dart';
import 'package:softpro_mandoubin/views/screens/settings.dart';

class AppRoutes {
  static const initialRoute = '/login';

  static final routes = [
    GetPage(name: '/code', page: () => ConfigPage()),
    GetPage(name: '/login', page: () => Login()),
    GetPage(name: '/home', page: () => HomePage()),
    GetPage(name: '/cart', page: () => CartScreen()),
    GetPage(name: '/checkout', page: () => CheckoutPage()),
    GetPage(name: '/orders', page: () => OrderListPage()),
    GetPage(name: '/settings', page: () => SettingsPage()),
  ];
}
