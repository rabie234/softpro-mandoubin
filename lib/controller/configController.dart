import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigController extends GetxController {
  var code = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadCodeFromPrefs();
  }

  void loadCodeFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    code.value = prefs.getString('userCode') ?? '';
  }

  void saveCode(String newCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userCode', newCode);
    code.value = newCode;
  }
}
