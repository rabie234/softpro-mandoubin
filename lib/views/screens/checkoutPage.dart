import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softpro_mandoubin/controller/productController.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:softpro_mandoubin/utils/globalColors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class CheckoutPage extends StatefulWidget {
  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final ProductController controller = Get.find<ProductController>();

  Map<String, dynamic>? settingsWarehouse;
  bool showAllCustomers = false;
  String? userId;

  List<Map<String, dynamic>> filteredCustomers = [];

  @override
  void initState() {
    super.initState();
    resetForm(); // Reset all fields when the page opens
    loadSettingsWarehouse();
    loadCustomerPrefs();
  }

  final FocusNode searchFocusNode = FocusNode();

  void resetForm() {
    controller.customerName.clear();
    controller.addressController.clear();
    controller.discountController.clear();
    controller.cashAmmountController.clear();
    controller.discountText.value = '';
    controller.selectedCustomerMap.value = {};
    controller.selectedWarehouse.value = {};
  }

  Future<void> loadSettingsWarehouse() async {
    final prefs = await SharedPreferences.getInstance();
    final warehouseStr = prefs.getString('selected_warehouse');
    if (warehouseStr != null) {
      setState(() {
        settingsWarehouse = jsonDecode(warehouseStr);
        controller.selectedWarehouse.value = settingsWarehouse!;
      });
    }
  }

  Future<void> loadCustomerPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    showAllCustomers = prefs.getBool('show_all_customers') ?? false;
    userId = prefs.getString('userId');
    setState(() {
      if (showAllCustomers) {
        filteredCustomers = controller.allCustomers;
      } else {
        filteredCustomers =
            controller.allCustomers
                .where(
                  (customer) => customer['idSalesman'].toString() == userId,
                )
                .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Obx(() {
        if (controller.cartItems.isEmpty) {
          return const Center(child: Text('Your cart is empty'));
        }

        return Column(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Customer Dropdown
                  const Text(
                    'Select Customer:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  Obx(() {
                    Map<String, dynamic>? selectedCustomer;
                    if (controller.selectedCustomerMap.value.isNotEmpty) {
                      // Find the matching customer in the filtered list by id
                      final match = filteredCustomers.firstWhere(
                        (c) =>
                            c['id'].toString() ==
                            controller.selectedCustomerMap.value['id']
                                .toString(),
                        orElse: () => {},
                      );
                      selectedCustomer = match.isNotEmpty ? match : null;
                    } else {
                      selectedCustomer = null;
                    }

                    return Material(
                      child: DropdownSearch<Map<String, dynamic>>(
                        items: filteredCustomers,
                        selectedItem: selectedCustomer,
                        itemAsString: (item) => item?['description'] ?? '',
                        onChanged: (value) {
                          if (value != null) {
                            controller.selectedCustomerMap.value = value;
                          }
                        },
                        popupProps: PopupProps.menu(
                          showSearchBox: true,
                          searchFieldProps: TextFieldProps(
                            focusNode: searchFocusNode,
                            decoration: InputDecoration(
                              hintText: "Search customer",
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        dropdownDecoratorProps: DropDownDecoratorProps(
                          dropdownSearchDecoration: InputDecoration(
                            labelText: "Choose customer",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),

                  /// Warehouse Dropdown
                  const Text(
                    'Select Warehouse:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  Obx(() {
                    // Only show the warehouse from settings if available
                    final bool isDisabled = settingsWarehouse != null;
                    final List<Map<String, dynamic>> warehouseList =
                        settingsWarehouse != null
                            ? [settingsWarehouse!]
                            : controller.allWarehouse;
                    return DropdownButton<Map<String, dynamic>>(
                      isExpanded: true,
                      value:
                          controller.selectedWarehouse.value.isEmpty
                              ? null
                              : controller.selectedWarehouse.value,
                      hint: const Text(
                        'Choose warehouse',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 14,
                        ),
                      ),
                      items:
                          warehouseList.map((warehouse) {
                            return DropdownMenuItem<Map<String, dynamic>>(
                              value: warehouse,
                              child: Text(
                                warehouse['description'],
                                style: const TextStyle(
                                  color: AppColors.textDark,
                                  fontSize: 14,
                                ),
                              ),
                            );
                          }).toList(),
                      onChanged:
                          isDisabled
                              ? null
                              : (value) {
                                if (value != null) {
                                  controller.selectedWarehouse.value = value;
                                }
                              },
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 14,
                      ),
                      focusColor: AppColors.primary,
                      disabledHint:
                          settingsWarehouse != null &&
                                  settingsWarehouse!['description'] != null
                              ? Text(
                                settingsWarehouse!['description'],
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),
                              )
                              : null,
                    );
                  }),

                  const SizedBox(height: 16),

                  /// Discount and Cash Inputs
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Enter Discount:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: controller.discountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                hintText: 'Enter discount',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              onChanged:
                                  (value) =>
                                      controller.discountText.value = value,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Enter Cash Amount:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: controller.cashAmmountController,

                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                hintText: 'Enter cash',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Obx(
                    () => Row(
                      children: [
                        Checkbox(
                          value: controller.isDiscountPercentage.value,
                          onChanged: (val) {
                            if (val != null) {
                              controller.isDiscountPercentage.value = val;
                            }
                          },
                        ),
                        Text(
                          controller.isDiscountPercentage.value
                              ? "Percentage (%)"
                              : "Fixed (\$)",
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // const SizedBox(height: 24),

                  /// Cart Items Title
                  const Text(
                    'Cart Items:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            ),

            /// Cart List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.cartItems.length,
                itemBuilder: (context, index) {
                  final item = controller.cartItems[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(item['Description']),
                      subtitle: Text(
                        'Price: \$${double.parse(item['Price']).toStringAsFixed(2)} x ${item['qty']}',
                      ),
                      trailing: Text(
                        '\$${(double.parse(item['Price'].toString()) * double.parse(item['qty'].toStringAsFixed(2))).toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              spreadRadius: 1,
              blurRadius: 5,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Total Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Obx(
                  () => Text(
                    '\$${controller.finalTotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Discount Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Discount:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Obx(
                  () => Text(
                    controller.discountText.value.isNotEmpty
                        ? controller.isDiscountPercentage.value
                            ? '${controller.discountText.value}%'
                            : '\$${controller.discountText.value}'
                        : '\$0.00',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Checkout button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  controller.saveOrder();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Place Order',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
