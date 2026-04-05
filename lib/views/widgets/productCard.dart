import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softpro_mandoubin/controller/productController.dart';

class ProductCard extends StatelessWidget {
  final String name;
  final double price;
  final VoidCallback onAdd;
  final String id;
  final VoidCallback onRemove;

  ProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.onAdd,
    required this.onRemove,
    required this.id,
  });
  ProductController controller = Get.find<ProductController>();

  void _showQuantityDialog(BuildContext context) {
    final TextEditingController quantityController = TextEditingController();
    final currentQty = controller.getCartQuantity(id);
    quantityController.text = currentQty > 0 ? currentQty.toString() : '1';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Enter Quantity for $name'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: quantityController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      hintText: 'Enter quantity (e.g., 1.5)',
                      border: OutlineInputBorder(),
                    ),
                    autofocus: true,
                    onChanged: (value) {
                      quantityController.text = value;
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final newQty = double.tryParse(quantityController.text);
                    if (newQty != null && newQty > 0) {
                      // Check if item exists in cart
                      final cartIndex = controller.cartItems.indexWhere(
                        (item) => item['IdItem'] == id,
                      );

                      if (cartIndex >= 0) {
                        // Update existing item
                        controller.setQuantity(id, newQty);
                      } else {
                        // Add new item with specified quantity
                        final product = controller.displayedProducts.firstWhere(
                          (product) => product['item_id'] == id,
                          orElse: () => {},
                        );

                        if (product.isNotEmpty) {
                          controller.cartItems.add({
                            "IdItem": product['item_id'],
                            "Description": product['item_name'],
                            "NbInUnit": 1,
                            "IdUnit": product['baseunit'],
                            "qty": newQty,
                            "Price": product['item_price'],
                            "discount": 0,
                            "Perc": 1,
                            "VATLine": 0,
                            "Nett":
                                double.parse(product['item_price']) * newQty,
                            "Cost": product['AvgCost'],
                            "Purchase": product['Cost'],
                            "LastCost": product['LastCost'],
                            "Notes": "",
                            "idWh": 18,
                          });
                          controller.cartItems.refresh();
                          controller.saveCartToPrefs();
                        }
                      }
                      Navigator.of(context).pop();
                    } else {
                      // Show error for invalid input
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please enter a valid quantity greater than 0',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Product info
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '\$${price.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),

          // Quantity controls
          Row(
            children: [
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Obx(
                () => Text(
                  controller.allowDecimalQuantities.value
                      ? '${controller.getCartQuantity(id).toStringAsFixed(1)}'
                      : '${controller.getCartQuantity(id).toInt()}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              IconButton(
                onPressed: () {
                  if (controller.allowDecimalQuantities.value) {
                    // Show popup for decimal quantities
                    _showQuantityDialog(context);
                  } else {
                    // Use normal increment for integer quantities
                    onAdd();
                  }
                },
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
