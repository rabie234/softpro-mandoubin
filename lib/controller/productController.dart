import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:softpro_mandoubin/controller/configController.dart';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:bluetooth_print_plus/bluetooth_print_plus.dart';
import 'package:geolocator/geolocator.dart';

class ProductController extends GetxController {
  var cartItems = <Map<String, dynamic>>[].obs;
  TextEditingController addressController = TextEditingController();
  TextEditingController customerName = TextEditingController();
  var totalOrderItemCount = 0.obs;

  final allProducts = <Map<String, dynamic>>[];
  RxBool isDiscountPercentage = true.obs;
  RxBool allowDecimalQuantities = false.obs;
  final selectedCustomerMap = Rx<Map<String, dynamic>>({});
  final selectedWarehouse = Rx<Map<String, dynamic>>({});
  final allCustomers = <Map<String, dynamic>>[];
  final allWarehouse = <Map<String, dynamic>>[];
  var displayedProducts = <Map<String, dynamic>>[].obs;
  var isSearching = false.obs;
  ConfigController _configController = Get.put(ConfigController());
  final TextEditingController discountController = TextEditingController();
  final TextEditingController cashAmmountController = TextEditingController();
  final RxString discountText = ''.obs;
  @override
  void onInit() {
    super.onInit();
    loadTotalOrderItemCount();
    loadDecimalQuantitiesSetting();

    everAll([discountText, isDiscountPercentage, cartItems], (_) {
      updateCashAmount();
    });
  }

  Future<void> loadDecimalQuantitiesSetting() async {
    final prefs = await SharedPreferences.getInstance();
    allowDecimalQuantities.value =
        prefs.getBool('allow_decimal_quantities') ?? false;
  }

  void updateCashAmount() {
    cashAmmountController.text = finalTotal.toStringAsFixed(2);
  }

  void initializeData() async {
    await fetchSettingsFromAPI();
    if (allProducts.isEmpty) {
      await syncProducts();
    } else {
      loadProductsFromPrefs();
    }

    if (allCustomers.isEmpty) {
      await syncCustomers();
    } else {
      loadCustomerFromPref();
    }
    if (allWarehouse.isEmpty) {
      await syncWareHouse();
    } else {
      loadWarehouseFromPref();
    }

    // Load settings
    await loadSettingsFromPrefs();
  }

  void startSearch() {
    isSearching.value = true;
  }

  void cancelSearch() {
    isSearching.value = false;
    displayedProducts.assignAll(allProducts);
  }

  void filterProducts(String query) {
    displayedProducts.assignAll(
      allProducts.where(
        (product) =>
            product['item_name'].toLowerCase().contains(query.toLowerCase()),
      ),
    );
  }

  // logout function
  Future<void> logout(context) async {
    // initialize prefs
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userCode');

    // Replace this with your actual login screen route
    Navigator.pushReplacementNamed(context, '/code');
  }

  Future<void> loadTotalOrderItemCount() async {
    final prefs = await SharedPreferences.getInstance();
    final ordersJson = prefs.getString('orders');
    if (ordersJson == null) {
      totalOrderItemCount.value = 0;
      return;
    }

    final orders = jsonDecode(ordersJson);
    totalOrderItemCount.value = orders.length;
  }

  double getCartQuantity(String productId) {
    print(cartItems);
    final item = cartItems.firstWhere(
      (item) => item['IdItem'] == productId,
      orElse: () => {}, // Return an empty map if the product is not found
    );
    print(item);

    return item.isNotEmpty
        ? double.tryParse(item['qty'].toString()) ?? 0.0
        : 0.0; // Return the quantity or 0.0 if not found
  }

  RxList<Map<String, dynamic>> savedOrders = <Map<String, dynamic>>[].obs;

  Future<void> loadSavedOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final ordersJson = prefs.getString('orders');

    if (ordersJson == null) {
      savedOrders.value = [];
      return;
    }

    try {
      final List<dynamic> decoded = jsonDecode(ordersJson);

      // Decode each item if it's a string
      savedOrders.value =
          decoded.map((e) {
            if (e is String) {
              return jsonDecode(e) as Map<String, dynamic>;
            }
            return e as Map<String, dynamic>;
          }).toList();
    } catch (e) {
      print('Failed to decode orders: $e');
      savedOrders.value = [];
    }
  }

  Future<bool> connectToPrinter() async {
    try {
      bool isConnected = await BluetoothPrintPlus.isConnected;

      if (!isConnected) {
        print("No device connected. Scanning...");

        await BluetoothPrintPlus.startScan(timeout: Duration(seconds: 5));
        await Future.delayed(Duration(seconds: 6));

        List<BluetoothDevice> devices =
            await BluetoothPrintPlus.scanResults.first;

        if (devices.isEmpty) {
          print("No devices found");
          return false;
        }

        BluetoothDevice selectedDevice = devices.first;
        print(
          "Connecting to: ${selectedDevice.name} - ${selectedDevice.address}",
        );

        await BluetoothPrintPlus.connect(selectedDevice);
        await Future.delayed(Duration(seconds: 2)); // Give it time to connect
      } else {
        print("Already connected to a printer.");
      }

      return true;
    } catch (e) {
      print("Error during printer connection: $e");
      return false;
    }
  }

  Future<void> printText(String formText) async {
    try {
      bool isConnected = await BluetoothPrintPlus.isConnected;
      if (!isConnected) {
        print("Printer not connected. Cannot print.");
        return;
      }

      List<int> bytes = [];
      bytes += Uint8List.fromList([27, 64]); // Initialize printer
      bytes += Uint8List.fromList(utf8.encode(formText));
      bytes += Uint8List.fromList([10, 10, 10]); // Feed lines

      await BluetoothPrintPlus.write(Uint8List.fromList(bytes));
      print("Printed successfully!");
    } catch (e) {
      print("Error during printing: $e");
    }
  }

  Future<void> saveOrder() async {
    if (selectedCustomerMap.value.isEmpty) {
      Get.snackbar(
        'Missing Customer',
        'Please select a customer before placing the order.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (selectedWarehouse.value.isEmpty) {
      Get.snackbar(
        'Missing Warehouse',
        'Please select a warehouse before placing the order.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    // Get location
    double? latitude = 3;
    double? longitude = 3;
    // try {
    //   LocationPermission permission = await Geolocator.checkPermission();
    //   if (permission == LocationPermission.denied) {
    //     permission = await Geolocator.requestPermission();
    //   }
    //   if (permission == LocationPermission.whileInUse ||
    //       permission == LocationPermission.always) {
    //     final position = await Geolocator.getCurrentPosition(
    //       desiredAccuracy: LocationAccuracy.high,
    //     );
    //     latitude = position.latitude;
    //     longitude = position.longitude;
    //   }
    // } catch (e) {
    //   print('Could not get location: $e');
    // }

    final order = {
      'iddealer': selectedCustomerMap.value['id'],
      'items': cartItems,
      'customer': selectedCustomerMap.value['description'],
      'VATAmnt': 0,
      'NetAmnt': cartTotal,
      'TotAmnt': finalTotal,
      'CashAmount': cashAmmountController.text,
      'idwhouse': selectedWarehouse.value['id'],
      'UserID': prefs.get('userId'),
      'user_name': prefs.get('username'),
      'Perc': isDiscountPercentage.value == true ? 1 : 0,
      'SyncOffline': 0,
      'typedoc': 1,
      'Discount': discountText.value,
      'DocDate': DateTime.now().toIso8601String(),
      'sync': false,
      'latitude': latitude,
      'longitude': longitude,
    };

    final ordersJson = prefs.getString('orders');
    List<dynamic> orders = [];

    if (ordersJson != null) {
      try {
        orders = jsonDecode(ordersJson);
      } catch (_) {
        orders = [];
      }
    }

    orders.add(order);
    await prefs.setString('orders', jsonEncode(orders));

    Get.offAllNamed('/home');

    Get.snackbar(
      'Order Saved',
      'Order placed successfully.',
      snackPosition: SnackPosition.BOTTOM,
    );

    // Ask user if they want to print
    final shouldPrint = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Print Receipt'),
        content: const Text('Would you like to print the receipt?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (shouldPrint == true) {
      // ✅ Print receipt
      await scanAndPrint(
        cartItems: cartItems,
        order: order,
        warehouse: selectedWarehouse.value['description'],
        finalTotal: finalTotal,
        total: cartTotal,
        isDiscountPer: isDiscountPercentage.value,
        cash: cashAmmountController.text,
        discount: discountText.value,
      );
    }

    cartItems.clear();
    cartItems.refresh();
  }

  Future<void> scanAndPrint({
    required bool isDiscountPer,
    required List<Map<String, dynamic>> cartItems,
    required Map<String, dynamic> order,
    required String warehouse,
    required double total,
    required double finalTotal,
    required String cash,
    required String discount,
  }) async {
    try {
      // Get company data from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final companyName = prefs.getString('company_name') ?? 'SOFTPRO';
      final companyMobile = prefs.getString('company_mobile') ?? '81140844';
      final companyTel = prefs.getString('company_tel') ?? '71035923';
      final companyAddress = prefs.getString('company_address') ?? 'Deir-Ammar';
      final companyLogo = prefs.getString('company_logo') ?? '';

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async {
          final pdf = pw.Document();

          final fontData = await rootBundle.load(
            'assets/Amiri/Amiri-Regular.ttf',
          );
          final ttf = pw.Font.ttf(fontData);

          // Use company logo if available, otherwise don't show logo
          pw.MemoryImage? logoImage;
          if (companyLogo.isNotEmpty) {
            try {
              Uint8List? logoBytes;

              // Check if companyLogo is a URL
              if (companyLogo.startsWith('http://') ||
                  companyLogo.startsWith('https://')) {
                // Load logo from URL
                final response = await http.get(Uri.parse(companyLogo));
                if (response.statusCode == 200) {
                  logoBytes = response.bodyBytes;
                }
              } else if (companyLogo.isNotEmpty) {
                // Try to decode as base64
                try {
                  logoBytes = base64Decode(companyLogo);
                } catch (e) {
                  print(e);
                }
              }

              if (logoBytes != null) {
                logoImage = pw.MemoryImage(logoBytes);
              }
            } catch (e) {
              // If company logo fails to load, don't show any logo
              logoImage = null;
            }
          } else {
            // No company logo available, don't show any logo
            logoImage = null;
          }

          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat(
                80 * PdfPageFormat.mm,
                PdfPageFormat.a4.height,
              ),
              build: (context) {
                return pw.Directionality(
                  textDirection: pw.TextDirection.rtl,
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        // Logo and Company Info
                        pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            if (logoImage != null) ...[
                              pw.Image(logoImage!, width: 70, height: 70),
                              pw.SizedBox(width: 8),
                            ],
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                // Company Name
                                pw.Text(
                                  companyName,
                                  style: pw.TextStyle(
                                    font: ttf,
                                    fontSize: 14,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.SizedBox(height: 4),
                                // Address
                                pw.Text(
                                  'عنوان: $companyAddress',
                                  style: pw.TextStyle(font: ttf, fontSize: 12),
                                ),
                                pw.SizedBox(height: 2),
                                // Mobile
                                pw.Row(
                                  children: [
                                    pw.Text(
                                      'موبايل:',
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 10,
                                      ),
                                    ),
                                    pw.SizedBox(width: 4),
                                    pw.Text(
                                      companyMobile,
                                      textDirection: pw.TextDirection.ltr,
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                                pw.SizedBox(height: 2),
                                // Tel
                                pw.Row(
                                  children: [
                                    pw.Text(
                                      'هاتف:',
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 10,
                                      ),
                                    ),
                                    pw.SizedBox(width: 4),
                                    pw.Text(
                                      companyTel,
                                      textDirection: pw.TextDirection.ltr,
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),

                        pw.SizedBox(height: 10),

                        pw.Text(
                          'اسم العميل: ${order['customer']}',
                          style: pw.TextStyle(font: ttf, fontSize: 10),
                        ),
                        pw.Text(
                          'اسم المندوب: ${order['user_name']}',
                          style: pw.TextStyle(font: ttf, fontSize: 10),
                        ),
                        pw.Text(
                          'تاريخ الفاتورة: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                          style: pw.TextStyle(font: ttf, fontSize: 10),
                        ),

                        pw.SizedBox(height: 8),
                        pw.Divider(),

                        // Table
                        pw.Table(
                          border: pw.TableBorder.all(width: 0.5),
                          children: [
                            pw.TableRow(
                              decoration: const pw.BoxDecoration(
                                color: PdfColors.grey300,
                              ),
                              children: [
                                pw.Padding(
                                  padding: const pw.EdgeInsets.all(4),
                                  child: pw.Text(
                                    'السعر الإجمالي',
                                    style: pw.TextStyle(
                                      font: ttf,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                                pw.Padding(
                                  padding: const pw.EdgeInsets.all(4),
                                  child: pw.Text(
                                    'الكمية',
                                    style: pw.TextStyle(
                                      font: ttf,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                                pw.Padding(
                                  padding: const pw.EdgeInsets.all(4),
                                  child: pw.Text(
                                    'سعر الوحدة',
                                    style: pw.TextStyle(
                                      font: ttf,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                                pw.Padding(
                                  padding: const pw.EdgeInsets.all(4),
                                  child: pw.Text(
                                    'اسم المنتج',
                                    style: pw.TextStyle(
                                      font: ttf,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            ...cartItems.map((item) {
                              return pw.TableRow(
                                children: [
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.all(4),
                                    child: pw.Text(
                                      '${(double.parse(item['Price']) * item['qty']).toStringAsFixed(2)}',
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.all(4),
                                    child: pw.Text(
                                      '${item['qty']}',
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.all(4),
                                    child: pw.Text(
                                      '${double.parse(item['Price']).toStringAsFixed(1)}',
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.all(4),
                                    child: pw.Text(
                                      '${item['Description']}',
                                      style: pw.TextStyle(
                                        font: ttf,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ],
                        ),

                        pw.SizedBox(height: 12),

                        pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'الإجمالي الفرعي: ${total.toStringAsFixed(2)}',
                                style: pw.TextStyle(font: ttf),
                              ),
                              pw.Text(
                                'الخصم: $discount ${isDiscountPer ? "%" : "\$"}',
                                style: pw.TextStyle(font: ttf),
                              ),
                              pw.Text(
                                'الإجمالي النهائي: ${finalTotal.toStringAsFixed(2)}',
                                style: pw.TextStyle(
                                  font: ttf,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),

                        pw.SizedBox(height: 10),
                        pw.Center(
                          child: pw.Text(
                            'شكراً لكم!',
                            style: pw.TextStyle(font: ttf, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );

          return pdf.save();
        },
      );
    } catch (e, stack) {
      print('❌ Unable to print invoice: \$e');
      print(stack);
    }
  }

  // 🔄 Sync products from API
  Future<void> syncProducts() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.remove('cart_items');

    final response = await http.get(
      Uri.parse(
        'https://API.softpro.me/CustomersAPIs/${_configController.code}/get_products.php',
      ), // Replace with your endpoint
    );

    if (response.statusCode == 200) {
      final products = jsonDecode(response.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('all_products', jsonEncode(products['data']));

      allProducts.clear();
      allProducts.addAll(products['data'].cast<Map<String, dynamic>>());
      displayedProducts.assignAll(allProducts);
    } else {
      Get.snackbar('Error', 'Failed to fetch products from server');
    }
    Get.back();
  }

  Future<void> syncCustomers() async {
    final response = await http.get(
      Uri.parse(
        'https://API.softpro.me/CustomersAPIs/${_configController.code}/get_customers.php',
      ), // Replace with your endpoint
    );

    if (response.statusCode == 200) {
      final customers = jsonDecode(response.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('all_customers', jsonEncode(customers['data']));
      if (customers['data'] != null) {
        allCustomers.clear();
        allCustomers.addAll(customers['data'].cast<Map<String, dynamic>>());
      }
    } else {
      Get.snackbar('Error', 'Failed to fetch products from server');
    }
  }

  Future<void> syncWareHouse() async {
    final response = await http.get(
      Uri.parse(
        'https://API.softpro.me/CustomersAPIs/${_configController.code}/get_wareHouses.php',
      ), // Replace with your endpoint
    );

    if (response.statusCode == 200) {
      final wahreHouses = jsonDecode(response.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('all_wahreHouses', jsonEncode(wahreHouses['data']));
      if (wahreHouses['data'] != null) {
        allWarehouse.addAll(wahreHouses['data'].cast<Map<String, dynamic>>());
      }
    } else {
      Get.snackbar('Error', 'Failed to fetch products from server');
    }
  }

  // 📦 Load saved products from SharedPreferences
  Future<void> loadProductsFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('all_products');
    if (jsonStr != null) {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      allProducts.clear();
      allProducts.addAll(decoded.cast<Map<String, dynamic>>());
      displayedProducts.assignAll(allProducts);
    }
  }

  Future<void> loadCustomerFromPref() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('all_customers');
    if (jsonStr != null) {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      allCustomers.clear();
      allCustomers.addAll(decoded.cast<Map<String, dynamic>>());
    }
  }

  Future<void> loadWarehouseFromPref() async {
    final prefs = await SharedPreferences.getInstance();

    final jsonStr = prefs.getString('all_wahreHouses');
    if (jsonStr != null) {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      allWarehouse.clear();
      allWarehouse.addAll(decoded.cast<Map<String, dynamic>>());
    }
  }

  // ⚙️ Load settings from SharedPreferences
  Future<void> loadSettingsFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    // Load decimal quantities setting
    allowDecimalQuantities.value =
        prefs.getBool('allow_decimal_quantities') ?? false;

    // Load show all customers setting
    final showAllCustomers = prefs.getBool('show_all_customers') ?? false;
  }

  // 🌐 Fetch settings from API
  Future<void> fetchSettingsFromAPI() async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://API.softpro.me/CustomersAPIs/${_configController.code}/get_setting.php',
        ),
      );

      if (response.statusCode == 200) {
        final settings = jsonDecode(response.body);
        print('------------------');
        print(response.body);
        final prefs = await SharedPreferences.getInstance();

        if (settings['status'] == 'success' && settings['data'] != null) {
          final companyData = settings['data'][0]; // Get first company data

          // Save company data to SharedPreferences
          await prefs.setString(
            'company_name',
            companyData['CompanyName'] ?? '',
          );
          await prefs.setString('company_mobile', companyData['Mobile'] ?? '');
          await prefs.setString('company_tel', companyData['Tel'] ?? '');
          await prefs.setString(
            'company_address',
            companyData['Address'] ?? '',
          );
          await prefs.setString('company_logo', companyData['logo'] ?? '');
        }

        print('Settings fetched and updated from API');
      } else {
        print('Failed to fetch settings: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching settings from API: $e');
    }
  }

  // 📦 Cart storage
  Future<void> loadCartFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final cartJson = prefs.getString('cart_items');
    if (cartJson != null) {
      final List<dynamic> decoded = jsonDecode(cartJson);
      cartItems.assignAll(decoded.cast<Map<String, dynamic>>());
    }
  }

  Future<void> saveCartToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final cartJson = jsonEncode(cartItems);
    await prefs.setString('cart_items', cartJson);
  }

  void increaseQuantity(String id) {
    final product = displayedProducts.firstWhere(
      (product) => product['item_id'] == id,
      orElse: () => {},
    );

    if (product.isEmpty) return;

    final cartIndex = cartItems.indexWhere((item) => item['IdItem'] == id);

    if (cartIndex >= 0) {
      if (allowDecimalQuantities.value) {
        // For decimal quantities, increase by 0.5
        double currentQty =
            double.tryParse(cartItems[cartIndex]['qty'].toString()) ?? 1.0;
        cartItems[cartIndex]['qty'] = currentQty + 0.5;
      } else {
        // For integer quantities, increase by 1
        cartItems[cartIndex]['qty']++;
      }
      cartItems[cartIndex]['Nett'] =
          double.parse(cartItems[cartIndex]['Price']) *
          cartItems[cartIndex]['qty'];
      print(cartItems[cartIndex]['Nett']);
    } else {
      cartItems.add({
        "IdItem": product['item_id'],
        "Description": product['item_name'],
        "NbInUnit": 1,
        "IdUnit": product['baseunit'],
        "qty": 1,
        "Price": product['item_price'],
        "discount": 0,
        "Perc": 1,
        "VATLine": 0,
        "Nett": product['item_price'],
        "Cost": product['AvgCost'],
        "Purchase": product['Cost'],
        "LastCost": product['LastCost'],
        "Notes": "",
        "idWh": 18,
      });
    }

    cartItems.refresh();
    saveCartToPrefs();
  }

  void removeFromCart(String name) {
    cartItems.removeWhere((item) => item['name'] == name);
    saveCartToPrefs();
  }

  void decreaseCartQuantity(String id) {
    final cartIndex = cartItems.indexWhere((item) => item['IdItem'] == id);

    if (cartIndex == -1) return;

    double currentQty =
        double.tryParse(cartItems[cartIndex]['qty'].toString()) ?? 1.0;

    if (allowDecimalQuantities.value) {
      // For decimal quantities, decrease by 0.5
      if (currentQty > 0.5) {
        cartItems[cartIndex]['qty'] = currentQty - 0.5;
        cartItems[cartIndex]['Nett'] =
            double.parse(cartItems[cartIndex]['Price']) *
            cartItems[cartIndex]['qty'];
        print(cartItems[cartIndex]['Nett']);
      } else {
        cartItems.removeAt(cartIndex);
      }
    } else {
      // For integer quantities, decrease by 1
      if (currentQty > 1) {
        cartItems[cartIndex]['qty'] = currentQty.toInt() - 1;
        cartItems[cartIndex]['Nett'] =
            double.parse(cartItems[cartIndex]['Price']) *
            cartItems[cartIndex]['qty'];
        print(cartItems[cartIndex]['Nett']);
      } else {
        cartItems.removeAt(cartIndex);
      }
    }

    cartItems.refresh();
    saveCartToPrefs();
  }

  void setQuantity(String id, double quantity) {
    final cartIndex = cartItems.indexWhere((item) => item['IdItem'] == id);

    if (cartIndex == -1) return;

    if (quantity <= 0) {
      cartItems.removeAt(cartIndex);
    } else {
      cartItems[cartIndex]['qty'] = quantity;
      cartItems[cartIndex]['Nett'] =
          double.parse(cartItems[cartIndex]['Price']) * quantity;
    }

    cartItems.refresh();
    saveCartToPrefs();
  }

  double get cartTotal => cartItems.fold(
    0.0,
    (sum, item) =>
        sum +
        (double.tryParse(item['Price'].toString()) ?? 0.0) *
            (double.tryParse(item['qty'].toString()) ?? 0),
  );
  double get finalTotal {
    final discountInput = double.tryParse(discountText.value) ?? 0.0;

    double discount = 0.0;
    if (isDiscountPercentage.value) {
      // Apply percentage discount
      discount = cartTotal * (discountInput / 100);
    } else {
      // Apply fixed discount (ensure it doesn't exceed cartTotal)
      discount = discountInput > cartTotal ? cartTotal : discountInput;
    }

    return cartTotal - discount;
  }

  Future<void> clearCart() async {
    cartItems.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cart_items');
  }

  double get totalCartItemCount {
    return cartItems.fold(0, (sum, item) {
      final quantity = double.tryParse(item['qty'].toString()) ?? 0.0;
      return sum + quantity; // Round up for display purposes
    });
  }

  Future<void> syncOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? ordersJson = prefs.getString('orders');
      print(ordersJson);

      if (ordersJson == null) return;

      final List<dynamic> orders = jsonDecode(ordersJson);

      if (orders.isEmpty) return;

      final unsyncedOrders =
          orders.where((order) {
            return order is Map<String, dynamic> && (order['sync'] != true);
          }).toList();

      if (unsyncedOrders.isEmpty) return;

      final bodyReq = jsonEncode({'invoices': unsyncedOrders});
      print(bodyReq);

      final response = await http.post(
        Uri.parse(
          'https://API.softpro.me/CustomersAPIs/${_configController.code}/sync_invoices.php',
        ),
        headers: {'Content-Type': 'application/json'},
        body: bodyReq,
      );

      if (response.statusCode == 200) {
        print(response.body);

        // ✅ Only mark orders as synced AFTER successful API response
        final updatedOrders =
            orders.map((order) {
              if (order is Map<String, dynamic> && order['sync'] != true) {
                order['sync'] = true;
              }
              return order;
            }).toList();

        await prefs.setString('orders', jsonEncode(updatedOrders));
        print('Orders marked as synced successfully');
      } else {
        print('Sync failed with status: ${response.statusCode}');
        print('Orders remain unsynced and will be retried later');
      }
    } catch (e) {
      print('Sync error: $e');
      print('Orders remain unsynced and will be retried later');
    }
  }

  Future<void> clearOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? ordersJson = prefs.getString('orders');

      if (ordersJson != null) {
        final List<dynamic> orders = jsonDecode(ordersJson);

        // Check if any order has sync == false
        final hasUnsynced = orders.any(
          (order) => order is Map<String, dynamic> && order['sync'] != true,
        );

        if (hasUnsynced) {
          Get.snackbar(
            'Warning',
            'All orders must be synced before clearing.',
            backgroundColor: Colors.redAccent,
            colorText: Colors.white,
          );
          return;
        }
      }

      // Clear if all orders are synced or if list is empty
      await prefs.remove('orders');
      totalOrderItemCount.value = 0;

      Get.back(); // Close dialog if needed
      Get.snackbar('Success', 'Orders cleared successfully');
    } catch (err) {
      print(err);
    }
  }

  Future<void> syncData() async {
    try {
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );

      await Future.wait([
        syncCustomers(),
        syncProducts(),
        syncOrders(),
        fetchSettingsFromAPI(),
      ]);

      Get.back();
      Get.snackbar(
        'Success',
        'Data synced successfully!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade100,
      );
    } catch (e) {
      Get.snackbar(
        'Sync Failed',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
      );
    }
  }
}
