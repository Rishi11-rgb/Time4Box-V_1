import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'booknow.dart';
import 'homepage.dart';
import 'shimmer_utils.dart';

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
            Container(
              padding: const EdgeInsets.only(top: 35),
              alignment: Alignment.topCenter,
              width: double.infinity,
              height: 215,
              child: Image.asset("assert/img/Ball.png"),
            ),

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

            Positioned(
              top: 120,
              child: Container(
                width: screenW,
                height: screenH * 0.85,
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
                      return SingleChildScrollView(
                        child: Column(
                          children: [
                            ShimmerUtils.cardShimmer(height: 200),
                            const SizedBox(height: 20),
                            ShimmerUtils.cardShimmer(height: 80),
                            ShimmerUtils.cardShimmer(height: 80),
                            ShimmerUtils.cardShimmer(height: 80),
                            ShimmerUtils.cardShimmer(height: 80),
                            const SizedBox(height: 20),
                            ShimmerUtils.buttonShimmer(),
                          ],
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text("No data found"));
                    }

                    final box = snapshot.data!.docs.first;
                    final name = box['boxName'] ?? 'No Name';

                    final double priceValue = (box['boxPrice'] ?? 0).toDouble();
                    final String priceText = priceValue == priceValue.toInt()
                        ? priceValue.toInt().toString()
                        : priceValue.toStringAsFixed(2);

                    final address = box['boxAddress'] ?? 'No Address';
                    final image = box['boxPhotos'] ?? '';
                    final detail = box['boxDetails'] ?? 'No Details';

                    return Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 85),
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.network(
                                    image,
                                    width: double.infinity,
                                    height: 200,
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return SizedBox(
                                        width: double.infinity,
                                        height: 200,
                                        child: ShimmerUtils.cardShimmer(height: 200),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        width: double.infinity,
                                        height: 200,
                                        color: Colors.grey,
                                        child: const Center(
                                          child: Text(
                                            'Image Load Error',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 20),
                                fancyCard(Icons.storefront, "Box Name", name),
                                fancyPriceCard(priceText),
                                fancyCard(Icons.location_on_outlined, "Box Address", address, isAddress: true),
                                fancyCard(Icons.info_outline, "Box Details", detail),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 10,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 0),
                            child: SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  try {
                                    final query = await FirebaseFirestore.instance
                                        .collection('box_detail')
                                        .where('boxId', isEqualTo: box['boxId'])
                                        .get();
                                    if (query.docs.isEmpty) {
                                      throw Exception('Box not found');
                                    }
                                    final boxData = box.data() as Map<String, dynamic>;
                                    final openingTimeSlot = boxData['openingTimeSlot'];
                                    final closingTimeSlot = boxData['closingTimeSlot'];
                                    if (openingTimeSlot == null || closingTimeSlot == null) {
                                      throw Exception('Missing opening or closing time');
                                    }

                                    String ownerId = '';
                                    if (boxData.containsKey('ownerId')) {
                                      ownerId = boxData['ownerId']?.toString() ?? '';
                                    } else if (boxData.containsKey('owner_id')) {
                                      ownerId = boxData['owner_id']?.toString() ?? '';
                                    } else {
                                      ownerId = box.id;
                                    }

                                    if (ownerId.isEmpty) {
                                      throw Exception('Owner ID not found');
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
                                  } catch (e) {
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
                      ? Text(
                          value,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black54,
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
