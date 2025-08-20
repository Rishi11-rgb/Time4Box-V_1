import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' hide MultipartFile;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class adminboxaddpage extends StatefulWidget {
  const adminboxaddpage({super.key});

  @override
  State<adminboxaddpage> createState() => _AdminDataState();
}

class _AdminDataState extends State<adminboxaddpage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController closeingtimecontroller = TextEditingController();
  final TextEditingController boxNameController = TextEditingController();
  final TextEditingController boxAddressController = TextEditingController();
  final TextEditingController boxPriceController = TextEditingController();
  final TextEditingController boxPhotosController = TextEditingController();
  final TextEditingController boxDetailsController = TextEditingController();
  final TextEditingController openingtimecontroller = TextEditingController();
  File? profileimage;
  String? filepath;
  final ImagePicker picker = ImagePicker();

  Future<void> pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        filepath = pickedFile.path;
        profileimage = File(pickedFile.path);
      });
    }
  }

  // Upload image to Cloudinary and return the image URL
  Future<String> uploadImage(File imageFile) async {
    const cloudName = 'drczg6hqf'; // Cloudinary cloud name
    const preset = 'Time4box'; // Cloudinary upload preset
    final url = 'https://api.cloudinary.com/v1_1/drczg6hqf/image/upload';

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        imageFile.path,
        filename: imageFile.path.split('/').last,
      ),
      'upload_preset': preset,
    });

    try {
      final response = await Dio().post(url, data: formData);
      return response.data['secure_url']; // URL of the uploaded image
    } on DioError catch (e) {
      print('Upload failed: ${e.response?.statusCode} • ${e.message}');
      throw Exception('Image upload failed');
    }
  }

  // Submit Box data to Firestore
  Future<void> submitBoxData() async {
    if (_formKey.currentState!.validate()) {
      if (profileimage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select an image")),
        );
        return;
      }

      try {
        String imageUrl = await uploadImage(profileimage!);

        final counterRef = FirebaseFirestore.instance.collection('counters').doc('box_detail');
        final boxCollection = FirebaseFirestore.instance.collection('box_detail');

        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final snapshot = await transaction.get(counterRef);
          int currentCount = snapshot.exists ? snapshot['count'] : 0;

          // Increment counter
          transaction.set(counterRef, {'count': currentCount + 1});

          // Add new box details to Firestore
          final user = FirebaseAuth.instance.currentUser;
          final uid = user?.uid;

          transaction.set(boxCollection.doc(), {
            'boxId': currentCount + 1,
            'boxOwnerId': uid, // ✅ Add this line
            'ownerId': uid, // ✅ Also store as ownerId for consistency
            'boxName': boxNameController.text.trim(),
            'boxAddress': boxAddressController.text.trim(),
            'boxPrice': double.tryParse(boxPriceController.text.trim()) ?? 0,
            'boxPhotos': imageUrl,
            'boxDetails': boxDetailsController.text.trim(),
            'openingTimeSlot': openingtimecontroller.text.trim(),
            'closingTimeSlot': closeingtimecontroller.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          });

        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Box details submitted successfully")),
        );

        boxNameController.clear();
        boxAddressController.clear();
        boxPriceController.clear();
        boxDetailsController.clear();
        openingtimecontroller.clear();
        closeingtimecontroller.clear();
        setState(() {
          profileimage = null;
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to submit box details")),
        );
        print('Error: $e');
      }
    }
  }

  TimeOfDay? _selectedTime;
  TimeOfDay? _selecteTime;

  Future<void> _selectStartTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
        openingtimecontroller.text = '${_selectedTime?.hour}:${_selectedTime?.minute}';
      });
    }
  }

  Future<void> _selectEndTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selecteTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != _selecteTime) {
      setState(() {
        _selecteTime = picked;
        closeingtimecontroller.text = '${_selecteTime?.hour}:${_selecteTime?.minute}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    final double padding = size.width * 0.05;
    final double spacing = size.height * 0.02;
    final double fontSize = size.width * 0.045;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Box Details"),
        backgroundColor: const Color.fromRGBO(114, 204, 80, 1),
      ),
      body: Container(
        height: size.height,
        width: size.width,
        decoration: const BoxDecoration(color: Color.fromRGBO(114, 204, 80, 1)),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: padding, vertical: spacing),
          decoration: const BoxDecoration(
            color: Color.fromRGBO(255, 250, 220, 1),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(25),
              topRight: Radius.circular(25),
            ),
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // Box Name
                  TextFormField(
                    controller: boxNameController,
                    validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter box name' : null,
                    style: TextStyle(fontSize: fontSize),
                    decoration: InputDecoration(
                      labelText: 'Box Name',
                      labelStyle: TextStyle(fontSize: fontSize * 0.9),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  SizedBox(height: spacing),
                  // Box Address
                  TextFormField(
                    controller: boxAddressController,
                    validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter box address' : null,
                    style: TextStyle(fontSize: fontSize),
                    decoration: InputDecoration(
                      labelText: 'Box Address',
                      labelStyle: TextStyle(fontSize: fontSize * 0.9),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  SizedBox(height: spacing),

                  // Box Price
                  TextFormField(
                    controller: boxPriceController,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter price';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Enter valid number';
                      }
                      return null;
                    },
                    style: TextStyle(fontSize: fontSize),
                    decoration: InputDecoration(
                      labelText: 'Box Price',
                      labelStyle: TextStyle(fontSize: fontSize * 0.9),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  SizedBox(height: 35),

                  // Image Picker
                  GestureDetector(
                    onTap: pickImage,
                    child: Container(
                      decoration: BoxDecoration(border: Border.all(width: 1)),
                      height: size.height * 0.25,
                      width: size.width * 0.9,
                      child: profileimage == null
                          ? Icon(Icons.add_a_photo)
                          : Image.file(profileimage!),
                    ),
                  ),
                  SizedBox(height: 35),

                  // Box Details
                  TextFormField(
                    controller: boxDetailsController,
                    maxLines: 3,
                    validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter box details' : null,
                    style: TextStyle(fontSize: fontSize),
                    decoration: InputDecoration(
                      labelText: 'Other Box Details',
                      labelStyle: TextStyle(fontSize: fontSize * 0.9),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                  SizedBox(height: 35),

                  // Opening Time Slot
                  TextFormField(
                    onTap: () {
                      _selectStartTime(context);
                    },
                    controller: openingtimecontroller,
                    validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter opening time slot' : null,
                    style: TextStyle(fontSize: fontSize),
                    decoration: InputDecoration(
                      labelText: 'Box Opening Time Slot',
                      labelStyle: TextStyle(fontSize: fontSize * 0.9),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  SizedBox(height: 35),

                  // Closing Time Slot
                  TextFormField(
                    onTap: () {
                      _selectEndTime(context);
                    },
                    controller: closeingtimecontroller,
                    validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter closing time slot' : null,
                    style: TextStyle(fontSize: fontSize),
                    decoration: InputDecoration(
                      labelText: 'Box Closing Time Slot',
                      labelStyle: TextStyle(fontSize: fontSize * 0.9),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  SizedBox(height: 30),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: size.height * 0.07,
                    child: ElevatedButton(
                      onPressed: submitBoxData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromRGBO(114, 204, 80, 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text("Save", style: TextStyle(fontSize: fontSize)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}