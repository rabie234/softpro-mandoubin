import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softpro_mandoubin/controller/productController.dart';
import 'package:softpro_mandoubin/utils/globalColors.dart';
import 'package:softpro_mandoubin/views/screens/productDetails.dart';
import 'package:softpro_mandoubin/views/widgets/productCard.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final controller = Get.find<ProductController>();
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    // Initialize data when the home page first mounts
    if (!_isInitialized) {
      _isInitialized = true;
      controller.initializeData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Obx(
          () =>
              controller.isSearching.value
                  ? TextField(
                    style: const TextStyle(color: AppColors.textLight),
                    autofocus: true,
                    cursorColor: AppColors.textLight,
                    onChanged: controller.filterProducts,
                    decoration: const InputDecoration(
                      hintText: 'Search products...',
                      hintStyle: TextStyle(color: AppColors.textLight),
                      border: InputBorder.none,
                    ),
                  )
                  : Text(
                    'Products',
                    style: Theme.of(
                      context,
                    ).textTheme.headlineMedium?.copyWith(color: Colors.white),
                  ),
        ),
        actions: [
          Obx(
            () => IconButton(
              icon: Icon(
                controller.isSearching.value ? Icons.close : Icons.search,
                color: AppColors.background,
              ),
              onPressed: () {
                controller.isSearching.value
                    ? controller.cancelSearch()
                    : controller.startSearch();
              },
            ),
          ),
          IconButton(
            onPressed: () {
              controller.syncData();
            },
            icon: Icon(Icons.sync),
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.shopping_cart,
                  color: AppColors.textLight,
                ),
                onPressed: () {
                  Get.toNamed('/cart');
                },
              ),
              // Badge
              Obx(() {
                final count = controller.totalCartItemCount;
                return count > 0
                    ? Positioned(
                      right: 4,
                      top: 4,
                      child: IgnorePointer(
                        // ✅ Prevents intercepting taps
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            controller.allowDecimalQuantities.value &&
                                    count % 1 != 0
                                ? '${count.toStringAsFixed(2)}'
                                : '${count.ceil()}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    )
                    : const SizedBox();
              }),
            ],
          ),
          // Dropdown menu for Orders and Settings
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textLight),
            onSelected: (value) {
              if (value == 'orders') {
                Get.toNamed('/orders');
              } else if (value == 'settings') {
                Get.toNamed('/settings');
              } else if (value == 'logout') {
                controller.logout(context);
              }
            },
            itemBuilder:
                (context) => [
                  PopupMenuItem<String>(
                    value: 'orders',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.list_alt_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        const Text('Orders'),
                        // Only the badge is reactive
                        Obx(() {
                          final orderCount = controller.totalOrderItemCount;
                          return orderCount > 0
                              ? Row(
                                children: [
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$orderCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                              : const SizedBox();
                        }),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'settings',
                    child: Row(
                      children: [
                        Icon(Icons.settings, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text('Settings'),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout_outlined, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text('Logout'),
                      ],
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: Obx(
        () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: controller.displayedProducts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final product = controller.displayedProducts[index];
            return GestureDetector(
              // onTap: () => Get.to(() => ProductDetailsScreen(product: product)),
              child: ProductCard(
                id: product['item_id'],
                name: product['item_name'],
                price: double.parse(product['item_price'] ?? "0").toDouble(),
                onAdd: () => controller.increaseQuantity(product['item_id']),
                onRemove:
                    () => controller.decreaseCartQuantity(product['item_id']),
              ),
            );
          },
        ),
      ),
    );
  }
}
