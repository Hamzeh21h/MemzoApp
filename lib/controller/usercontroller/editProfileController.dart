import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tadreebkomapplication/controller/usercontroller/profilePageController.dart';

class EditProfileController extends GetxController {
  // Access the main profile controller to refresh data after editing
  final ProfileController _profileController = Get.find<ProfileController>();

  late TextEditingController nameController;
  late TextEditingController usernameController;
  late TextEditingController bioController;

  var isLoading = false.obs;
  var selectedImage = Rxn<File>(); // To store the picked image locally

  @override
  void onInit() {
    super.onInit();
    // Pre-fill fields with current data
    nameController = TextEditingController(
      text: _profileController.fullName.value,
    );
    usernameController = TextEditingController(
      text: _profileController.username.value,
    );
    bioController = TextEditingController(text: _profileController.bio.value);
  }

  @override
  void onClose() {
    nameController.dispose();
    usernameController.dispose();
    bioController.dispose();
    super.onClose();
  }

  // --- 1. PICK IMAGE ---
  Future<void> pickImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      selectedImage.value = File(pickedFile.path);
    }
  }

  // --- 2. SAVE CHANGES ---
  Future<void> saveProfile() async {
    isLoading.value = true;
    String uid = FirebaseAuth.instance.currentUser!.uid;
    String? imageUrl;

    try {
      // A. If a new image was selected, upload it to Storage
      if (selectedImage.value != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('user_images')
            .child('$uid.jpg');

        await ref.putFile(selectedImage.value!);
        imageUrl = await ref.getDownloadURL();
      }

      // B. Prepare Data Update Map
      Map<String, dynamic> updateData = {
        'name': nameController.text.trim(),
        'username': usernameController.text.trim(),
        'bio': bioController.text.trim(),
      };

      // Only update image field if changed
      if (imageUrl != null) {
        updateData['profilePic'] = imageUrl;
      }

      // C. Update Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update(updateData);

      // D. Update Local Controller (Instant Refresh)
      _profileController.fullName.value = nameController.text.trim();
      _profileController.username.value = usernameController.text.trim();
      _profileController.bio.value = bioController.text.trim();
      if (imageUrl != null) {
        _profileController.profilePic.value = imageUrl;
      }

      Get.back(); // Close the edit page
      Get.snackbar(
        "Success",
        "Profile updated successfully",
        backgroundColor: Colors.green.withValues(alpha: 0.1),
        colorText: Colors.green,
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to update profile: $e",
        backgroundColor: Colors.red.withValues(alpha: 0.1),
        colorText: Colors.red,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
