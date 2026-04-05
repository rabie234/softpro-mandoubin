import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softpro_mandoubin/routes/app_routes.dart';
import 'package:softpro_mandoubin/utils/theme.dart';
import 'package:softpro_mandoubin/controller/productController.dart';

class App extends StatelessWidget {
  App({Key? key, required}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    // Initialize ProductController at app level
    Get.put(ProductController(), permanent: true);

    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.initialRoute,
      getPages: AppRoutes.routes,
      theme: AppTheme.lightTheme,
    );
  }
}
