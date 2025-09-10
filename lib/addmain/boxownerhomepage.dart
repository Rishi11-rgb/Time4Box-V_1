import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'acountdetail.dart';
import 'admiindata.dart';
import 'boxowner_bottom_bar.dart';
import 'shimmer_utils.dart';

class boxownerhomepage extends StatefulWidget {
  final String email;

  const boxownerhomepage({super.key, required this.email});

  @override
  State<boxownerhomepage> createState() => _boxownerhomepageState();
}

class _boxownerhomepageState extends State<boxownerhomepage> {
  int selectIndex = 0;

  late PageController _pageController;
  late Timer _timer;
  int _currentPage = 1000;

  final List<String> images = [
    "assert/img/2.png",
    "assert/img/2.png",
    "assert/img/2.png",
    "assert/img/2.png",
  ];

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  String formatPrice(dynamic priceValue) {
    if (priceValue == null) return '0';
    double? priceDouble;
    if (priceValue is num) {
      priceDouble = priceValue.toDouble();
    } else {
      priceDouble = double.tryParse(priceValue.toString());
    }
    if (priceDouble == null) return priceValue.toString();
    if (priceDouble == priceDouble.toInt()) {
      return priceDouble.toInt().toString();
    } else {
      return priceDouble.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;

    final List<Widget> pagelist = [
      boxownerhomepage(email: widget.email),
      const accountdetail(),
    ];

    return Scaffold(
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
              height: screenH * 0.25,
              decoration: const BoxDecoration(
                color: Color.fromRGBO(114, 204, 80, 1),
              ),
            ),
            const Positioned(
              top: 40,
              left: 30,
              child: Icon(Icons.location_on, color: Colors.black),
            ),

            Positioned(
              top: 100,
              child: Container(
                width: screenW,
                height: screenH * 0.98,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                decoration: const BoxDecoration(
                  color: Color.fromRGBO(255, 250, 220, 1),
                  borderRadius: BorderRadius.all(Radius.circular(50)),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Scrollbar(
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('box_detail')
                                    .where('boxOwnerId',
                                    isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState == ConnectionState.waiting) {
                                    return Column(
                                      children: List.generate(
                                        3,
                                            (index) => ShimmerUtils.boxCardShimmer(),
                                      ),
                                    );
                                  }

                                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                                    return const Text("No boxes found");
                                  }

                                  final boxData = snapshot.data!.docs;

                                  return Column(
                                    children: List.generate(boxData.length, (index) {
                                      final box = boxData[index];
                                      final name = box['boxName'] ?? 'No Name';
                                      final price = formatPrice(box['boxPrice']);
                                      final image = box['boxPhotos'];

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        child: Column(
                                          children: [
                                            TextButton(
                                              style: TextButton.styleFrom(
                                                padding: EdgeInsets.zero,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                              ),
                                              onPressed: null,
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
                                                        loadingBuilder: (context, child, progress) {
                                                          if (progress == null) return child;
                                                          return SizedBox(
                                                            width: screenW * 0.95,
                                                            height: screenH * 0.23,
                                                            child: ShimmerUtils.boxCardShimmer(),
                                                          );
                                                        },
                                                        errorBuilder: (context, error, stackTrace) {
                                                          return const Center(child: Text('Image Load Error'));
                                                        },
                                                      ),
                                                      Container(
                                                        decoration: BoxDecoration(
                                                          color: Colors.black.withOpacity(0.3),
                                                        ),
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
                                                          "₹$price",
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
                                          ],
                                        ),
                                      );
                                    }),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 80,
              right: 20,
              child: FloatingActionButton.extended(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => adminboxaddpage()),
                  );
                },
                backgroundColor: Colors.green,
                label: const Text(
                  "+",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: BoxOwnerBottomBar(
                currentIndex: selectIndex,
                onTap: (a) {
                  if (a != selectIndex) {
                    setState(() {
                      selectIndex = a;
                    });
                    if (a == 1) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => pagelist[selectIndex]),
                      ).then((_) {
                        setState(() {
                          selectIndex = 0;
                        });
                      });
                    } else {
                      Navigator.popUntil(context, (route) => route.isFirst);
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
