import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softpro_mandoubin/controller/productController.dart';

class OrderListPage extends StatelessWidget {
  final ProductController controller = Get.find<ProductController>();

  OrderListPage({super.key});

  @override
  Widget build(BuildContext context) {
    controller.loadSavedOrders(); // Load on page open

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            tooltip: 'Clear History',
            onPressed: () {
              Get.defaultDialog(
                title: 'Confirm',
                middleText: 'Are you sure you want to clear all order history?',
                textConfirm: 'Yes',
                textCancel: 'Cancel',
                confirmTextColor: Colors.white,
                onConfirm: () {
                  controller.clearOrders();
                  Get.back(); // Close dialog
                },
              );
            },
          ),
        ],
      ),
      body: Obx(() {
        if (controller.savedOrders.isEmpty) {
          return const Center(child: Text('No orders found.'));
        }

        return ListView.builder(
          itemCount: controller.savedOrders.length,
          itemBuilder: (context, index) {
            final order = controller.savedOrders[index];
            final customer = order['customer'];
            final finalTotal =
                double.tryParse(order['TotAmnt'].toString()) ?? 0.0;
            final total = double.tryParse(order['NetAmnt'].toString()) ?? 0.0;

            final timestamp = order['DocDate'];
            final warehouse = order['warehouse'] ?? 'المخزن الرئيسي';
            final userName = order['user_name'] ?? 'غير معروف';
            final discount = order['Discount']?.toString() ?? '0';
            final cash =
                order['cash']?.toString() ?? finalTotal.toStringAsFixed(2);

            String formattedTime = '';
            try {
              final dt = DateTime.parse(timestamp);
              formattedTime = DateFormat('yyyy-MM-dd – hh:mm a').format(dt);
            } catch (_) {
              formattedTime = timestamp;
            }

            return Card(
              color: order['sync'] == true ? Colors.green[50] : Colors.red[50],
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Customer: $customer',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                order['sync'] == true
                                    ? Colors.green
                                    : Colors.red,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            order['sync'] == true ? 'Synced' : 'not synced',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text('Total: \$${total.toStringAsFixed(2)}'),
                    Text('Date: $formattedTime'),
                    const SizedBox(height: 8),
                    const Text(
                      'Items:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...List.generate(order['items'].length, (i) {
                      final item = order['items'][i];
                      return Text('- ${item['Description']} x${item['qty']}');
                    }),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.print),
                        label: const Text('Print'),
                        onPressed: () async {
                          await controller.scanAndPrint(
                            isDiscountPer: order['Perc'] == 1 ? true : false,
                            cartItems: List<Map<String, dynamic>>.from(
                              order['items'],
                            ),
                            order: {
                              'customer': customer,
                              'user_name': userName,
                            },
                            finalTotal: finalTotal,
                            warehouse: warehouse,
                            total: total,
                            cash: cash,
                            discount: discount,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
