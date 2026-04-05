import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softpro_mandoubin/controller/productController.dart'; // Update this path based on your structure

class ProductDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> product;

  ProductDetailsScreen({required this.product});

  final ProductController controller = Get.find<ProductController>();

  @override
  Widget build(BuildContext context) {
    var qty = product['quantity'];

    return Scaffold(
      appBar: AppBar(title: Text(product['item_name'])),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product name
            Text(
              product['item_name'],
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Product price
            Text(
              '\$${double.parse(product['item_price'].toString()).toStringAsFixed(2)}',

              style: const TextStyle(fontSize: 20, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // Dummy description
            const Text(
              'This is a great product made with love. It is fresh and handpicked to ensure quality.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),

            // Quantity controls
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (qty > 1) {
                      product['quantity']--;
                      controller.displayedProducts.refresh();
                    }
                  },
                ),
                Text('$qty', style: const TextStyle(fontSize: 18)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    product['quantity']++;
                    controller.displayedProducts.refresh();
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Add to cart button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  // controller.add(product);
                  Get.snackbar(
                    'Added to Cart',
                    '${product['name']} added to your cart.',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                },
                icon: const Icon(Icons.shopping_cart),
                label: const Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
