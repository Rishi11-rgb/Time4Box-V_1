import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'shimmer_utils.dart';

class EditBoxPage extends StatefulWidget {
  final String boxId;
  const EditBoxPage({Key? key, required this.boxId}) : super(key: key);

  @override
  State<EditBoxPage> createState() => _EditBoxPageState();
}

class _EditBoxPageState extends State<EditBoxPage> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController nameController = TextEditingController();
  TextEditingController addressController = TextEditingController();
  TextEditingController priceController = TextEditingController();
  TextEditingController openingTimeController = TextEditingController();
  TextEditingController closingTimeController = TextEditingController();

  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchBoxData();
  }

  Future<void> fetchBoxData() async {
    final doc = await FirebaseFirestore.instance
        .collection('box_detail')
        .doc(widget.boxId)
        .get();
    print('Fetched doc exists: \'${doc.exists}\'');
    if (doc.exists) {
      final data = doc.data();
      print('Fetched data: $data');
      nameController.text = data?['boxName'] ?? '';
      addressController.text = data?['boxAddress'] ?? '';
      priceController.text = data?['boxPrice']?.toString() ?? '';
      openingTimeController.text = data?['openingTimeSlot'] ?? '';
      closingTimeController.text = data?['closingTimeSlot'] ?? '';
    }
    setState(() { loading = false; });
  }

  Future<void> updateBox() async {
    final docRef = FirebaseFirestore.instance
        .collection('box_detail')
        .doc(widget.boxId);
    await docRef.update({
      'boxName': nameController.text,
      'boxAddress': addressController.text,
      'boxPrice': double.tryParse(priceController.text) ?? 0,
      'openingTimeSlot': openingTimeController.text,
      'closingTimeSlot': closingTimeController.text,
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Box updated!')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Box')),
      body: loading
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ShimmerUtils.formFieldShimmer(),
                  const SizedBox(height: 16),
                  ShimmerUtils.formFieldShimmer(),
                  const SizedBox(height: 16),
                  ShimmerUtils.formFieldShimmer(),
                  const SizedBox(height: 16),
                  ShimmerUtils.formFieldShimmer(),
                  const SizedBox(height: 16),
                  ShimmerUtils.formFieldShimmer(),
                  const SizedBox(height: 32),
                  ShimmerUtils.buttonShimmer(),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(controller: nameController, decoration: const InputDecoration(labelText: 'Box Name')),
                  TextFormField(controller: addressController, decoration: const InputDecoration(labelText: 'Address')),
                  TextFormField(controller: priceController, decoration: const InputDecoration(labelText: 'Price'), keyboardType: TextInputType.number),
                  TextFormField(controller: openingTimeController, decoration: const InputDecoration(labelText: 'Opening Time')),
                  TextFormField(controller: closingTimeController, decoration: const InputDecoration(labelText: 'Closing Time')),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: updateBox,
                    child: const Text('Update Box'),
                  ),
                ],
              ),
            ),
    );
  }
} 