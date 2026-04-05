import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:softpro_mandoubin/controller/productController.dart';
import 'package:softpro_mandoubin/utils/globalColors.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({Key? key}) : super(key: key);

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ProductController controller = Get.find<ProductController>();
  final RxBool showAllCustomers = false.obs;
  final RxBool allowDecimalQuantities = false.obs;
  final TextEditingController refController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    // Show password dialog when the page is first loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showPasswordDialog();
    });
  }

  void _showPasswordDialog() {
    Get.dialog(
      AlertDialog(
        title: const Text('Enter Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please enter the password to access settings:'),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Password',
                hintText: 'Enter password',
              ),
              onSubmitted: (value) => _verifyPassword(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              Get.back(); // Go back to previous page
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _verifyPassword,
            child: const Text('Enter'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  void _verifyPassword() {
    if (passwordController.text == '123456') {
      setState(() {
        isAuthenticated = true;
      });
      Get.back(); // Close the password dialog
      // Load settings after successful authentication
      _loadSettingsFromController();
    } else {
      Get.snackbar(
        'Error',
        'Incorrect password',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      passwordController.clear();
    }
  }

  void _loadSettingsFromController() {
    // Load settings from ProductController
    allowDecimalQuantities.value = controller.allowDecimalQuantities.value;
    // You can add more settings loading here if needed
  }

  Future<void> loadShowAllCustomersPref() async {
    final prefs = await SharedPreferences.getInstance();
    showAllCustomers.value = prefs.getBool('show_all_customers') ?? false;
  }

  Future<void> loadAllowDecimalQuantitiesPref() async {
    final prefs = await SharedPreferences.getInstance();
    allowDecimalQuantities.value =
        prefs.getBool('allow_decimal_quantities') ?? false;
  }

  Future<void> loadRefPrefix() async {
    final prefs = await SharedPreferences.getInstance();
    refController.text = prefs.getString('invoice_ref_prefix') ?? '';
  }

  Future<void> saveSelectedWarehouse() async {
    final prefs = await SharedPreferences.getInstance();
    if (controller.selectedWarehouse.value.isNotEmpty) {
      await prefs.setString(
        'selected_warehouse',
        jsonEncode(controller.selectedWarehouse.value),
      );
      Get.snackbar(
        'Saved',
        'Warehouse selection saved!',
        snackPosition: SnackPosition.BOTTOM,
      );
    } else {
      Get.snackbar(
        'Error',
        'Please select a warehouse.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (controller.selectedWarehouse.value.isNotEmpty) {
      await prefs.setString(
        'selected_warehouse',
        jsonEncode(controller.selectedWarehouse.value),
      );
    }
    await prefs.setBool('show_all_customers', showAllCustomers.value);
    await prefs.setBool(
      'allow_decimal_quantities',
      allowDecimalQuantities.value,
    );
    await prefs.setString('invoice_ref_prefix', refController.text.trim());

    // Update the controller's allowDecimalQuantities value
    controller.allowDecimalQuantities.value = allowDecimalQuantities.value;

    Get.snackbar(
      'Saved',
      'Settings saved!',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Load switch state when the widget is first built
    loadShowAllCustomersPref();
    loadAllowDecimalQuantitiesPref();
    loadRefPrefix();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body:
          isAuthenticated
              ? Padding(
                padding: const EdgeInsets.all(16.0),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                        color: Colors.blue.shade50,
                        margin: const EdgeInsets.only(bottom: 16),
                        child: ListTile(
                          leading: const Icon(
                            Icons.info_outline,
                            color: Colors.blue,
                          ),
                          title: const Text(
                            'Settings Description',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            'Select your default warehouse for saving invoices. Use the switches to control various cart and customer display options.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                      const Text(
                        'Select Warehouse:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Choose the warehouse where your invoices will be saved by default.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Obx(
                        () => DropdownButton<Map<String, dynamic>>(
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
                              controller.allWarehouse.map((warehouse) {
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
                          onChanged: (value) {
                            if (value != null) {
                              controller.selectedWarehouse.value = value;
                            }
                          },
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 14,
                          ),
                          focusColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Show all customers',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Obx(
                            () => Switch(
                              value: showAllCustomers.value,
                              onChanged: (val) {
                                showAllCustomers.value = val;
                              },
                              inactiveTrackColor: AppColors.border,
                              inactiveThumbColor: AppColors.darkSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Enable to display all customers, or disable to show only customers linked to the selected warehouse.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Allow decimal quantities',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Obx(
                            () => Switch(
                              value: allowDecimalQuantities.value,
                              onChanged: (val) {
                                allowDecimalQuantities.value = val;
                              },
                              inactiveTrackColor: AppColors.border,
                              inactiveThumbColor: AppColors.darkSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Enable to allow decimal quantities (e.g., 1.5, 2.25) when adding items to cart. Disable to use only whole numbers.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Reference Prefix:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'This prefix will be used to generate the reference for each invoice that will be synced.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: refController,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Enter reference prefix (e.g. INV2024)',
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: ElevatedButton(
                          onPressed: saveSettings,
                          child: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              : const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'Please enter password to access settings',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  ],
                ),
              ),
    );
  }
}
