import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'acountdetail.dart';
import 'bookinghistory.dart';
import 'boxdetail.dart';
import 'user_bottom_bar.dart';
import 'shimmer_utils.dart';

class homepage extends StatefulWidget {
  const homepage({super.key});

  @override
  State<homepage> createState() => _homepageState();
}

class _homepageState extends State<homepage> {
  String city = 'Rajkot';
  late PageController _pageController;
  late Timer _timer;
  int _currentPage = 1000;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  @override
  void initState() {
    super.initState();

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );

    _pageController = PageController(
      initialPage: _currentPage,
      viewportFraction: 0.6,
    );

    _timer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients) {
        _currentPage++;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _pageController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;

    return Scaffold(
      extendBody: true,
      body: Container(
        color: Colors.black,
        height: screenH,
        width: screenW,
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.only(top: 35),
              alignment: Alignment.topCenter,
              child: Image.asset("assert/img/Ball.png"),
              width: double.infinity,
              height: 215,
              decoration: const BoxDecoration(
                color: Color.fromRGBO(114, 204, 80, 1),
              ),
            ),

            Positioned(
              top: 40,
              left: 30,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.black),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: city,
                      underline: const SizedBox(),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.black),
                      items: ['Rajkot'].map((c) {
                        return DropdownMenuItem(value: c, child: Text(c));
                      }).toList(),
                      onChanged: (v) => setState(() => city = v!),
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              top: 100,
              child: Container(
                padding: const EdgeInsets.only(left: 35),
                height: 50,
                width: screenW * 0.9,
                child: TextFormField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() => searchQuery = value.toLowerCase());
                  },
                  decoration: InputDecoration(
                    hintText: " Search Box ",
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),

            Positioned(
              top: 160,
              child: Container(
                width: screenW,
                height: screenH * 0.78,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                decoration: const BoxDecoration(
                  color: Color.fromRGBO(255, 250, 220, 1),
                  borderRadius: BorderRadius.all(Radius.circular(30)),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Scrollbar(
                        thumbVisibility: false,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              FutureBuilder<QuerySnapshot>(
                                future: FirebaseFirestore.instance
                                    .collection('box_detail')
                                    .get(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return Column(
                                      children: List.generate(
                                          3, (index) => ShimmerUtils.boxCardShimmer()),
                                    );
                                  }
                                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                                    return const Text("No boxes found");
                                  }

                                  final allBoxes = snapshot.data!.docs;
                                  final filteredBoxes = allBoxes.where((box) {
                                    final name = (box['boxName'] ?? '')
                                        .toString()
                                        .toLowerCase();
                                    return name.contains(searchQuery);
                                  }).toList();

                                  if (filteredBoxes.isEmpty) {
                                    return const Text("No matching boxes found.");
                                  }

                                  return Column(
                                    children: List.generate(filteredBoxes.length, (index) {
                                      final box = filteredBoxes[index];
                                      final int id = box['boxId'] ?? 0;
                                      final name = box['boxName'] ?? 'No Name';

                                      final double priceValue = (box['boxPrice'] ?? 0).toDouble();
                                      final String priceText = priceValue == priceValue.toInt()
                                          ? priceValue.toInt().toString()
                                          : priceValue.toStringAsFixed(2);

                                      final image = box['boxPhotos'];

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        child: TextButton(
                                          style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                          ),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => BoxDetail(boxId: id),
                                              ),
                                            );
                                          },
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(20),
                                            child: Container(
                                              width: screenW * 0.95,
                                              height: screenH * 0.23,
                                              color: Colors.grey[300],
                                              child: Stack(
                                                children: [
                                                  Image.network(
                                                    image,
                                                    width: screenW * 0.95,
                                                    height: screenH * 0.23,
                                                    fit: BoxFit.cover,
                                                    loadingBuilder: (context, child, loadingProgress) {
                                                      if (loadingProgress == null) return child;
                                                      return SizedBox(
                                                        width: screenW * 0.95,
                                                        height: screenH * 0.23,
                                                        child: ShimmerUtils.boxCardShimmer(),
                                                      );
                                                    },
                                                    errorBuilder: (context, error, stackTrace) {
                                                      return Container(
                                                        color: Colors.grey,
                                                        alignment: Alignment.center,
                                                        child: const Text(
                                                          'Image Load Error',
                                                          style: TextStyle(color: Colors.red),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                  Container(
                                                    color: Colors.black.withOpacity(0.3),
                                                  ),
                                                  Positioned(
                                                    left: 20,
                                                    top: 20,
                                                    child: Text(
                                                      name,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 20,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                  Positioned(
                                                    left: 20,
                                                    bottom: 20,
                                                    child: Text(
                                                      "₹$priceText",
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 18,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: UserBottomBar(
                  currentIndex: 0,
                  onTap: (a) {
                    if (a == 1) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => BookingHistoryPage()),
                      );
                    } else if (a == 2) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => accountdetail()),
                      );
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
