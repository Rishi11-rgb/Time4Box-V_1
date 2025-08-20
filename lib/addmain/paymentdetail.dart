import 'package:flutter/material.dart';

class paymentdetail extends StatelessWidget {
  const paymentdetail({super.key});

  final List<String> images = const [
    "assert/img/2.png",
    "assert/img/2.png",
    "assert/img/2.png",
    "assert/img/2.png",
  ];

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Container(
      height: screenSize.height,
      width: screenSize.width,
      child: Stack(
        children: [
          // Top Background Image
          SizedBox(
            width: double.infinity,
            height: 215,
            child: Image.asset("assert/img/Group7.png", fit: BoxFit.cover),
          ),

          // Main Content
          Positioned(
            top: 170,
            child: Container(
              width: screenSize.width,
              height: screenSize.height * 0.82,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              decoration: const BoxDecoration(
                color: Color.fromRGBO(255, 250, 220, 1),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(50),
                  topRight: Radius.circular(50),
                  bottomLeft: Radius.circular(50),
                  bottomRight: Radius.circular(50),
                ),
              ),
              child: Column(
                children: [
                  // Slider
                  SizedBox(
                    height: 220,
                    child: PageView.builder(
                      controller: PageController(
                        initialPage: 1000,
                        viewportFraction: 0.6,
                      ),
                      itemBuilder: (context, index) {
                        final realIndex = index % images.length;
                        return Center(
                          child: Container(
                            height: 160,
                            width: 250,
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 6,
                                  offset: Offset(2, 2),
                                )
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.asset(
                                images[realIndex],
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Description + Payment Button
                  const SizedBox(height: 20),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          const Text(
                            "Box cricket is a condensed, fast-paced version of traditional cricket, "
                                "designed for smaller, enclosed spaces like indoor halls or limited outdoor areas. "
                                "It retains the core elements of cricket, like batting, bowling, and fielding, "
                                "but with adaptations for the confined space. This makes it a popular and accessible option for "
                                "urban areas where space for traditional cricket is limited. "
                                "Box cricket also often features shorter match durations and unique rules to suit the format, "
                                "contributing to its appeal as a social and competitive sport.",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 30),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                // Payment logic or confirmation screen trigger
                              },
                              icon: const Icon(Icons.payment),
                              label: const Text("Pay Now"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
