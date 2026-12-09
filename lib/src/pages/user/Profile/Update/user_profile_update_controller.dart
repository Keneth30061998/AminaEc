import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sn_progress_dialog/progress_dialog.dart';

import '../../../../models/response_api.dart';
import '../../../../models/user.dart';
import '../../../../providers/users_provider.dart';
import '../Info/user_profile_info_controller.dart';
import '../../../../components/Compress/image_compress_util.dart';

class UserProfileUpdateController extends GetxController {
  User user = User.fromJson(GetStorage().read('user'));

  TextEditingController nameController = TextEditingController();
  TextEditingController lastnameController = TextEditingController();
  TextEditingController ciController = TextEditingController();
  TextEditingController phoneController = TextEditingController();

  UserProvider usersProvider = UserProvider();

  //Metodo para seleccionar una imagen
  File? imageFile;
  ImagePicker picker = ImagePicker(); //arriba

  UserProfileInfoController userProfileInfoController = Get.find();

  //Cargar datos del usuario - constructor
  UserProfileUpdateController() {
    nameController.text = user.name ?? '';
    lastnameController.text = user.lastname ?? '';
    ciController.text = user.ci ?? '';
    phoneController.text = user.phone ?? '';
  }

  Future<void> updateProfile(BuildContext context) async {
    final name = nameController.text;
    final lastname = lastnameController.text;
    final ci = ciController.text;
    final phone = phoneController.text;

    if (!isValidForm(name, lastname, ci, phone)) return;

    final myUser = User(
      id: user.id,
      name: name,
      lastname: lastname,
      ci: ci,
      phone: phone,
      session_token: user.session_token,
    );

    final selectedImage = imageFile;
    final progressDialog = ProgressDialog(context: context);
    progressDialog.show(max: 100, msg: 'Actualizando usuario...');

    var title = 'Error';
    var message = 'No se pudo confirmar la actualización del perfil.';

    try {
      final ResponseApi responseApi;

      if (selectedImage == null) {
        responseApi = await usersProvider.update(myUser);
      } else {
        final imageToUpload = await ImageCompressUtil.compress(
          input: selectedImage,
        );

        final stream = await usersProvider.updateWithImage(myUser, imageToUpload);
        final body = await stream.join();
        final decoded = jsonDecode(body);

        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Se esperaba un objeto JSON.');
        }

        responseApi = ResponseApi.fromJson(decoded);
      }

      if (responseApi.success == true) {
        final data = responseApi.data;
        if (data is! Map<String, dynamic>) {
          throw const FormatException('Faltan los datos del perfil actualizado.');
        }

        final updatedUser = User.fromJson(data);
        await GetStorage().write('user', data);
        user = updatedUser;
        userProfileInfoController.user.value = updatedUser;

        imageFile = null;
        update();

        title = 'Perfil actualizado';
        message = responseApi.message ?? 'Tus cambios se guardaron.';
      } else {
        message = responseApi.message ?? message;
      }
    } on FormatException {
      message = 'El servidor devolvió una respuesta inesperada. '
          'Vuelve a abrir el perfil para comprobar los cambios.';
    } catch (error) {
      debugPrint('[AMINA][updateProfile] errorType=${error.runtimeType}');
    } finally {
      progressDialog.close();
    }

    Get.snackbar(title, message);
  }

  //metodo de validacion de campos
  bool isValidForm(
    String name,
    String lastname,
    String ci,
    String phone,
  ) {
    //Validaciones - datos

    if (!GetUtils.isUsername(name)) {
      Get.snackbar('Nombre incorrecto', 'Ingrese un nombre válido');
      return false;
    }
    if (!GetUtils.isUsername(lastname)) {
      Get.snackbar('Apellido incorrecto', 'Ingrese un apellido válido');
      return false;
    }
    if (!GetUtils.isNum(ci)) {
      Get.snackbar('Cédula incorrecta', 'Ingrese un número de CI válido');
      return false;
    }
    if (!GetUtils.isPhoneNumber(phone)) {
      Get.snackbar('Teléfono incorrecto', 'Ingrese un teléfono válido');
      return false;
    }
    //validaciones - campos vacíos

    if (name.isEmpty) {
      Get.snackbar('Email vacío', 'Ingrese un email');
      return false;
    }
    if (lastname.isEmpty) {
      Get.snackbar('Email vacío', 'Ingrese un email');
      return false;
    }
    if (ci.isEmpty) {
      Get.snackbar('Email vacío', 'Ingrese un email');
      return false;
    }
    if (phone.isEmpty) {
      Get.snackbar('Email vacío', 'Ingrese un email');
      return false;
    }

    return true;
  }

  // Para subir una foto
  void showAlertDialog(BuildContext context) {
    Widget galleryButton = FloatingActionButton.extended(
      onPressed: () {
        Get.back();
        selectImage(ImageSource.gallery);
      },
      label: Text('Galeria'),
      icon: Icon(Icons.photo_library_outlined),
      elevation: 3,
    );
    Widget cameraButton = FloatingActionButton.extended(
      onPressed: () {
        Get.back();
        selectImage(ImageSource.camera);
      },
      label: Text('Cámara'),
      icon: Icon(Icons.camera),
      elevation: 3,
    );

    AlertDialog alertDialog = AlertDialog(
      title: Text(
        'Seleccione una opción',
        style: TextStyle(
          fontWeight: FontWeight.w500,
        ),
      ),
      actions: [
        galleryButton,
        cameraButton,
      ],
    );

    showDialog(
        context: context,
        builder: (BuildContext context) {
          return alertDialog;
        });
  }

  Future selectImage(ImageSource imageSource) async {
    XFile? image = await picker.pickImage(source: imageSource);
    if (image != null) {
      imageFile = File(image.path);
      update();
    }
  }

  //Metodos para moverse
  void goToUserHomePage() {
    Get.toNamed('/user/home');
  }

  void goToRegisterImage() {
    Get.toNamed('/register-image');
  }
}
