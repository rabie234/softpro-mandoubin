import 'dart:convert';

import 'package:get/get.dart';
import 'package:softpro_mandoubin/controller/configController.dart';
import 'package:softpro_mandoubin/utils/http_helper.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LoginController extends GetxController {
  var username = ''.obs;
  var password = ''.obs;
  var isLoading = false.obs;
  HttpHelper httpHelper = HttpHelper();
  ConfigController _configController = Get.put(ConfigController());

  @override
  void onInit() async {
    super.onInit();

    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getString('userId');
    final userCode = prefs.getString('userCode');

    ConfigController _configController = Get.put(ConfigController());

    if (userCode == null) {
      Get.offNamed('/code');
    } else {
      _configController.code.value = "470153486";
      if (userId != null && userId.isNotEmpty) {
        // ✅ User is already logged in
        Get.offNamed('/home');
      }
    }

    // Else stay on login page
  }

  void login() async {
    if (username.value.isEmpty || password.value.isEmpty) {
      Get.snackbar('Error', 'Please enter username and password');
      return;
    }

    isLoading.value = true;

    final response = await http.post(
      Uri.parse(
        'https://API.softpro.me/CustomersAPIs/${_configController.code}/login.php',
      ),
      body: {'username': username.value, 'password': password.value},
    );

    isLoading.value = false;

    if (response.statusCode != 200) {
      Get.snackbar('Error', 'Failed to connect to server');
      return;
    }
    final user = jsonDecode(response.body);
    print(user);
    // ✅ Save credentials
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', username.value);
    await prefs.setString('userId', user['data'][0]['IdUser'].toString());
    await prefs.setString('password', password.value);

    Get.snackbar('Success', 'Logged in successfully');
    Get.offNamed('/home');
  }
}
