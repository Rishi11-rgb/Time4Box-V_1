import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import 'booknow.dart';
import 'homepage.dart';

class BoxDetail extends StatefulWidget {
  final dynamic boxId;

  const BoxDetail({super.key, required this.boxId});

  @override
  State<BoxDetail> createState() => _BoxDetailState();
}

class _BoxDetailState extends State<BoxDetail> {
  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        color: const Color.fromRGBO(114, 204, 80, 1),
        height: screenH,
        width: screenW,
        child: Stack(
          children: [
            // Header Image
            Container(
              padding: const EdgeInsets.only(top: 35),
              alignment: Alignment.topCenter,
              width: double.infinity,
              height: 215,
              child: Image.asset("assert/img/Ball.png"),
            ),

            // Back Arrow
            Positioned(
              top: 40,
              left: 30,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const homepage()),
                  );
                },
              ),
            ),

            // Main Content
            Positioned(
              top: 170,
              child: Container(
                width: screenW,
                height: screenH * 0.82,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                decoration: const BoxDecoration(
                  color: Color.fromRGBO(255, 250, 220, 1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(50),
                    topRight: Radius.circular(50),
                  ),
                ),
                child: FutureBuilder(
                  future: FirebaseFirestore.instance
                      .collection('box_detail')
                      .where('boxId', isEqualTo: widget.boxId)
                      .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text("No data found"));
                    }

                    final box = snapshot.data!.docs.first;
                    final name = box['boxName'] ?? 'No Name';

                    // ✅ Price formatting logic - removes ".0" if integer
                    final double priceValue = (box['boxPrice'] ?? 0).toDouble();
                    final String priceText = priceValue == priceValue.toInt()
                        ? priceValue.toInt().toString()
                        : priceValue.toStringAsFixed(2);

                    final address = box['boxAddress'] ?? 'No Address';
                    final image = box['boxPhotos'] ?? '';
                    final detail = box['boxDetails'] ?? 'No Details';

                    return Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.network(
                            image,
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                fancyCard(Icons.storefront, "Box Name", name),
                                fancyPriceCard(priceText), // ✅ now using formatted price
                                fancyCard(Icons.location_on_outlined, "Box Address", address, isAddress: true),
                                fancyCard(Icons.info_outline, "Box Details", detail),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              try {
                                print('Book Now pressed');
                                final query = await FirebaseFirestore.instance
                                    .collection('box_detail')
                                    .where('boxId', isEqualTo: box['boxId'])
                                    .get();
                                print('Query docs length: ${query.docs.length}');
                                if (query.docs.isEmpty) {
                                  throw Exception('Box document does not exist for boxId: ${box['boxId']}');
                                }
                                final boxData = box.data() as Map<String, dynamic>;
                                print('boxData: $boxData');
                                final openingTimeSlot = boxData['openingTimeSlot'];
                                final closingTimeSlot = boxData['closingTimeSlot'];
                                print('openingTimeSlot: $openingTimeSlot');
                                print('closingTimeSlot: $closingTimeSlot');
                                if (openingTimeSlot == null || closingTimeSlot == null) {
                                  throw Exception('Missing openingTimeSlot or closingTimeSlot in Firestore for boxId: ${box['boxId']}');
                                }

                                // Get ownerId with fallback
                                String ownerId = '';
                                if (boxData.containsKey('ownerId')) {
                                  ownerId = boxData['ownerId']?.toString() ?? '';
                                } else if (boxData.containsKey('owner_id')) {
                                  ownerId = boxData['owner_id']?.toString() ?? '';
                                } else {
                                  ownerId = box.id;
                                }

                                if (ownerId.isEmpty) {
                                  throw Exception('Owner ID not found for this box');
                                }

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => DateHeaderPage(
                                      boxId: box['boxId'],
                                      boxName: box['boxName'] ?? 'Unknown Box',
                                      ownerId: ownerId,
                                      openingTimeSlot: openingTimeSlot,
                                      closingTimeSlot: closingTimeSlot,
                                    ),
                                  ),
                                );
                              } catch (e, st) {
                                print('Book Now error: $e');
                                print(st);
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Error'),
                                    content: Text(e.toString()),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(context).pop(),
                                        child: const Text('OK'),
                                      ),
                                    ],
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.shopping_cart_checkout),
                            label: const Text("Book Now", style: TextStyle(fontSize: 18)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[700],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget fancyCard(IconData icon, String title, String value, {bool isAddress = false}) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 30, color: Colors.green),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  isAddress
                      ? InkWell(
                    onTap: () async {
                      final query = Uri.encodeComponent(value);
                      final url = "https://www.google.com/maps/search/?api=1&query=$query";
                      if (await canLaunchUrl(Uri.parse(url))) {
                        await launchUrl(Uri.parse(url));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Could not open Google Maps')),
                        );
                      }
                    },
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.blue,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                      : Text(
                    value,
                    style: const TextStyle(fontSize: 16, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget fancyPriceCard(String price) {
    return Card(
      elevation: 5,
      shadowColor: Colors.black26,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        child: Row(
          children: [
            const Icon(Icons.currency_rupee, size: 30, color: Colors.green),
            const SizedBox(width: 10),
            Text(
              "$price per hour",
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
