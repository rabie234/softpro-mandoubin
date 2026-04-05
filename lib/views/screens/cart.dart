import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softpro_mandoubin/controller/productController.dart';
import 'package:softpro_mandoubin/utils/globalColors.dart';

class CartScreen extends StatelessWidget {
  CartScreen({super.key});
  // product controller

  final controller = Get.find<ProductController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Cart'),
        backgroundColor: AppColors.primary,
      ),
      body: Obx(
        () =>
            controller.cartItems.isEmpty
                ? const Center(child: Text('Cart is empty'))
                : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.cartItems.length,
                  itemBuilder: (context, index) {
                    final item = controller.cartItems[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Product info + Remove
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['Description'],
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '\$${(double.tryParse(item['Price'].toString()) ?? 0.0).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),

                          // Quantity controls
                          Row(
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    onPressed:
                                        () => controller.decreaseCartQuantity(
                                          item['IdItem'],
                                        ),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                  Obx(
                                    () => Text(
                                      controller.allowDecimalQuantities.value
                                          ? '${(double.tryParse(item['qty'].toString()) ?? 0.0).toStringAsFixed(1)}'
                                          : '${item['qty']}',
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed:
                                        () => controller.increaseQuantity(
                                          item['IdItem'],
                                        ),
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                ],
                              ),
                              SizedBox(width: 10),
                              InkWell(
                                onTap:
                                    () => controller.cartItems.removeAt(index),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
      ),
      bottomNavigationBar: Obx(
        () =>
            controller.cartItems.isEmpty
                ? const SizedBox.shrink()
                : Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total: \$${controller.cartTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          // Navigate to checkout page
                          Get.toNamed('/checkout', arguments: {});
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                        ),
                        child: const Text('Checkout'),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }
}
