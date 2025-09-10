
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rishiproject/addmain/boxownerhomepage.dart';

import 'homepage.dart';


class DateHeaderPage extends StatefulWidget {
  final int boxId;
  final String boxName;
  final String ownerId;
  final String openingTimeSlot;
  final String closingTimeSlot;

  const DateHeaderPage({
    super.key,
    required this.boxId,
    required this.boxName,
    required this.ownerId,
    required this.openingTimeSlot,
    required this.closingTimeSlot,
  });

  @override
  State<DateHeaderPage> createState() => _DateHeaderPageState();
}

class _DateHeaderPageState extends State<DateHeaderPage> {
  late List<DateTime> weekDates;
  late DateTime selectedDate;

  late List<String> allowedHours;
  int selectedDuration = 1;

  double boxPrice = 0;
  String openingTimeSlot = "09:00"; // Default values
  String closingTimeSlot = "22:00"; // Default values

  String? selectedStartHour;

  List<String> bookedSlots = [];

  TextEditingController teamNameController = TextEditingController();
  TextEditingController playerCountController = TextEditingController();

  bool isLoading = false;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _generateWeekFromToday();
    _fetchBoxDetails(); // Fetch box details including time slots
    fetchBookedSlots();
  }

  void _generateWeekFromToday() {
    DateTime today = DateTime.now();
    weekDates = List.generate(7, (index) => today.add(Duration(days: index)));
    selectedDate = today;
  }

  void _parseAllowedHours() {
    // Parse strings like "10:0" -> 10 etc.
    int openH = _parseHour(openingTimeSlot);
    int closeH = _parseHour(closingTimeSlot);

    allowedHours = [];
    for (int h = openH; h < closeH; h++) {
      String timeSlot = h.toString().padLeft(2, '0') + ":00";
      // Only add time slots that are not in the past
      if (!_isTimeSlotInPast(timeSlot)) {
        allowedHours.add(timeSlot);
      }
    }
  }

  bool _isTimeSlotInPast(String timeSlot) {
    DateTime now = _getCurrentISTTime();
    if (_isToday(selectedDate)) {
      int slotHour = _parseHour(timeSlot);
      int currentHour = now.hour;
      // Only consider a time slot as past if the current hour has already passed
      // For the current hour, we allow booking as long as there's still time left
      if (slotHour < currentHour) {
        return true;
      }
    }

    return false;
  }

  DateTime _getCurrentISTTime() {
    return DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  }

  int _parseHour(String time) {
    try {
      return int.parse(time.split(":")[0]);
    } catch (e) {
      return 0;
    }
  }

  Future<void> _fetchBoxDetails() async {
    try {
      final query = await FirebaseFirestore.instance
          .collection('box_detail')
          .where('boxId', isEqualTo: widget.boxId)
          .get();

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();
        print('Fetched box data: $data');
        
        // Extract opening and closing time slots from database
        openingTimeSlot = data['openingTimeSlot']?.toString() ?? '09:00';
        closingTimeSlot = data['closingTimeSlot']?.toString() ?? '22:00';
        
        // Extract box price
        final dynamic price = data['boxPrice'] ?? 1;
        print('Fetched price: $price');
        double parsedPrice;

        if (price is int) {
          parsedPrice = price.toDouble();
        } else if (price is double) {
          parsedPrice = price;
        } else if (price is String) {
          parsedPrice = double.tryParse(price) ?? 2;
        } else {
          parsedPrice = 2; // fallback if type is unexpected
        }

        setState(() {
          boxPrice = parsedPrice;
        });
        
        // Parse allowed hours after getting the time slots
        _parseAllowedHours();
      } else {
        // No docs found, use fallback values
        setState(() {
          boxPrice = 1;
          openingTimeSlot = '09:00';
          closingTimeSlot = '22:00';
        });
        _parseAllowedHours();
      }
    } catch (e) {
      // In case of error, use fallback values
      setState(() {
        boxPrice = 3;
        openingTimeSlot = '09:00';
        closingTimeSlot = '22:00';
      });
      _parseAllowedHours();
    }
  }


  Future<void> fetchBookedSlots() async {
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    setState(() => isLoading = true);

    try {
      // Refresh allowed hours based on current date and time
      _parseAllowedHours();

      final bookingsSnapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('boxId', isEqualTo: widget.boxId)
          .where('date', isEqualTo: dateStr)
          .get();

      final bookingTimeSnapshot = await FirebaseFirestore.instance
          .collection('booking_time')
          .where('boxId', isEqualTo: widget.boxId)
          .where('date', isEqualTo: dateStr)
          .get();

      Set<String> slots = {};

      // Process existing bookings
      for (var doc in bookingsSnapshot.docs) {
        final data = doc.data();
        String startTime = data['startTime'] ?? '';
        String endTime = data['endTime'] ?? '';

        int start = _parseHour(startTime);
        int end = _parseHour(endTime);

        for (int i = start; i < end; i++) {
          slots.add(i.toString().padLeft(2, '0') + ":00");
        }
      }

      // Process booking_time collection
      for (var doc in bookingTimeSnapshot.docs) {
        final data = doc.data();
        String startTime = data['startTime'] ?? '';
        String endTime = data['endTime'] ?? '';

        int start = _parseHour(startTime);
        int end = _parseHour(endTime);

        for (int i = start; i < end; i++) {
          slots.add(i.toString().padLeft(2, '0') + ":00");
        }
      }

      // Check for bookings being edited (temporary locks)
      await _checkForEditingBookings(slots, dateStr);

      setState(() {
        bookedSlots = slots.toList();
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Helper method to check for bookings being edited
  Future<void> _checkForEditingBookings(Set<String> slots, String dateStr) async {
    try {
      // Check for any temporary locks in the booking_time collection
      // These represent bookings that are currently being edited
      final editingBookingsSnapshot = await FirebaseFirestore.instance
          .collection('booking_time')
          .where('boxId', isEqualTo: widget.boxId)
          .where('date', isEqualTo: dateStr)
          .get();

      // Add time slots from bookings being edited to prevent conflicts
      for (var doc in editingBookingsSnapshot.docs) {
        final data = doc.data();

        // Skip if this is a temp lock for the current user
        if (data['isTempLock'] == true && data['userId'] == FirebaseAuth.instance.currentUser?.uid) {
          continue;
        }

        String startTime = data['startTime'] ?? '';
        String endTime = data['endTime'] ?? '';

        int start = _parseHour(startTime);
        int end = _parseHour(endTime);

        for (int i = start; i < end; i++) {
          slots.add(i.toString().padLeft(2, '0') + ":00");
        }
      }
    } catch (e) {
      print('Error checking for editing bookings: $e');
    }
  }

  bool isSlotAvailable(String start, int duration) {
    int startHour = _parseHour(start);
    for (int i = 0; i < duration; i++) {
      if (bookedSlots.contains((startHour + i).toString().padLeft(2, '0') + ":00")) {
        return false;
      }
    }
    return true;
  }

  String calculateEndTime(String startTime, int duration) {
    int startHour = _parseHour(startTime);
    int endHour = startHour + duration;
    if (endHour >= 24) endHour -= 24;
    return endHour.toString().padLeft(2, '0') + ":00";
  }

  double calculateTotalPrice() => boxPrice * selectedDuration;

  String calculateTotalPriceFormatted() {
    final total = boxPrice * selectedDuration;
    return total == total.toInt()
        ? total.toInt().toString()
        : total.toStringAsFixed(2);
  }


  Future<void> saveBooking() async {
    print("🚀 Starting booking process...");

    // Step 1: Validate inputs
    if (selectedStartHour == null || selectedStartHour!.isEmpty) {
      throw Exception("Please select a start time");
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    if (widget.ownerId.isEmpty) {
      throw Exception("Invalid owner ID");
    }

    print("✅ Input validation passed");

    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final calculatedEndTime = calculateEndTime(selectedStartHour!, selectedDuration);

    // Step 2: Run all Firestore operations in parallel for speed
    print("⚡ Running operations in parallel...");

    // Start all async operations at once
    final conflictCheckFuture = _checkConflicts(dateStr);
    final userDataFuture = _getUserData(user);
    final ownerDataFuture = _getOwnerData();

    // Wait for all operations to complete
    final results = await Future.wait([
      conflictCheckFuture,
      userDataFuture,
      ownerDataFuture,
    ]);

    // Extract results
    final hasConflict = results[0] as bool;
    final userData = results[1] as Map<String, String>;
    final ownerData = results[2] as Map<String, String>;

    if (hasConflict) {
      throw Exception("Selected slot is already booked");
    }

    print("✅ No conflicts found");

    // Step 3: Save to both collections in parallel
    print("💾 Saving to both collections in parallel...");

    final bookingData = {
      'boxId': widget.boxId,
      'boxName': widget.boxName,
      'ownerId': widget.ownerId,
      'ownerName': ownerData['name'] ?? 'Unknown Owner',
      'ownerEmail': ownerData['email'] ?? 'No Email',
      'userId': user.uid,
      'userName': userData['name'] ?? 'Unknown User',
      'userEmail': userData['email'] ?? 'No Email',
      'date': dateStr,
      'startTime': selectedStartHour,
      'endTime': calculatedEndTime,
      'duration': selectedDuration,
      'totalPrice': calculateTotalPrice(),
      'boxPrice': boxPrice,
      'teamName': teamNameController.text.trim(),
      'playerCount': playerCountController.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };

    final bookingTimeData = {
      'boxId': widget.boxId,
      'userId': user.uid,
      'date': dateStr,
      'startTime': selectedStartHour,
      'endTime': calculatedEndTime,
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Save both documents simultaneously
    await Future.wait([
      FirebaseFirestore.instance.collection('bookings').add(bookingData),
      FirebaseFirestore.instance.collection('booking_time').add(bookingTimeData),
    ]);

    print("🎉 BOOKING COMPLETED SUCCESSFULLY!");
    print("📅 Date: $dateStr");
    print("⏰ Time: $selectedStartHour - $calculatedEndTime");
    print("💰 Price: ₹${calculateTotalPrice()}");
  }

  // Helper method to check conflicts
  Future<bool> _checkConflicts(String dateStr) async {
    final bookingsSnap = await FirebaseFirestore.instance
        .collection('bookings')
        .where('boxId', isEqualTo: widget.boxId)
        .where('date', isEqualTo: dateStr)
        .get();

    final bookingTimeSnap = await FirebaseFirestore.instance
        .collection('booking_time')
        .where('boxId', isEqualTo: widget.boxId)
        .where('date', isEqualTo: dateStr)
        .get();

    List<Map<String, String>> allBookedSlots = [
      ...bookingsSnap.docs.map((doc) => {
        'startTime': doc.data()['startTime']?.toString() ?? '',
        'endTime': doc.data()['endTime']?.toString() ?? '',
      }),
      ...bookingTimeSnap.docs.map((doc) => {
        'startTime': doc.data()['startTime']?.toString() ?? '',
        'endTime': doc.data()['endTime']?.toString() ?? '',
      }),
    ];

    int newStart = _parseHour(selectedStartHour!);
    int newEnd = _parseHour(calculateEndTime(selectedStartHour!, selectedDuration));

    return allBookedSlots.any((slot) {
      int bookedStart = _parseHour(slot['startTime']!);
      int bookedEnd = _parseHour(slot['endTime']!);
      return !(newEnd <= bookedStart || newStart >= bookedEnd);
    });
  }

  // Helper method to get user data
  Future<Map<String, String>> _getUserData(User user) async {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      return {
        'name': userDoc.data()?['name']?.toString() ?? 'Unknown User',
        'email': userDoc.data()?['email']?.toString() ?? user.email ?? 'No Email',
      };
    } catch (e) {
      return {
        'name': 'Unknown User',
        'email': user.email ?? 'No Email',
      };
    }
  }

  // Helper method to get owner data
  Future<Map<String, String>> _getOwnerData() async {
    try {
      if (widget.ownerId.isNotEmpty) {
        final ownerDoc = await FirebaseFirestore.instance.collection('boxowner').doc(widget.ownerId).get();
        if (ownerDoc.exists) {
          return {
            'name': ownerDoc.data()?['name']?.toString() ?? 'Unknown Owner',
            'email': ownerDoc.data()?['email']?.toString() ?? 'No Email',
          };
        }
      }
    } catch (e) {
      print("⚠️ Warning: Could not fetch owner data: $e");
    }

    return {
      'name': 'Unknown Owner',
      'email': 'No Email',
    };
  }

  // Function to read Firebase collections for reference
  Future<void> readFirebaseCollections() async {
    print("🔍 Reading Firebase collections for reference...");

    // Read box_detail collection
    print("\n📦 BOX_DETAIL COLLECTION:");
    final boxDetailSnapshot = await FirebaseFirestore.instance
        .collection('box_detail')
        .limit(3)
        .get();

    for (var doc in boxDetailSnapshot.docs) {
      print("Document ID: ${doc.id}");
      print("Data: ${doc.data()}");
      print("---");
    }

    // Read bookings collection
    print("\n📅 BOOKINGS COLLECTION:");
    final bookingsSnapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .limit(3)
        .get();

    for (var doc in bookingsSnapshot.docs) {
      print("Document ID: ${doc.id}");
      print("Data: ${doc.data()}");
      print("---");
    }

    // Read booking_time collection
    print("\n⏰ BOOKING_TIME COLLECTION:");
    final bookingTimeSnapshot = await FirebaseFirestore.instance
        .collection('booking_time')
        .limit(3)
        .get();

    for (var doc in bookingTimeSnapshot.docs) {
      print("Document ID: ${doc.id}");
      print("Data: ${doc.data()}");
      print("---");
    }

    // Read users collection
    print("\n👥 USERS COLLECTION:");
    final usersSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .limit(3)
        .get();

    for (var doc in usersSnapshot.docs) {
      print("Document ID: ${doc.id}");
      print("Data: ${doc.data()}");
      print("---");
    }

    // Read boxowner collection
    print("\n🏢 BOXOWNER COLLECTION:");
    final boxownerSnapshot = await FirebaseFirestore.instance
        .collection('boxowner')
        .limit(3)
        .get();

    for (var doc in boxownerSnapshot.docs) {
      print("Document ID: ${doc.id}");
      print("Data: ${doc.data()}");
      print("---");
    }

    print("✅ Firebase collections reading completed!");
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return now.year == date.year && now.month == date.month && now.day == date.day;
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;

    final day = DateFormat('dd').format(selectedDate);
    final weekday = DateFormat('EEEE').format(selectedDate);
    final monthYear = DateFormat('MMMM yyyy').format(selectedDate);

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
              height: 215,
              decoration: const BoxDecoration(
                color: Color.fromRGBO(114, 204, 80, 1),
              ),
            ),

            Positioned(
              top: 40,
              left: 30,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () {
                  Navigator.pop(context);
                },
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
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(day, style: const TextStyle(fontSize: 60, fontWeight: FontWeight.bold)),
                                const SizedBox(width: 5),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(weekday, style: const TextStyle(fontSize: 20, color: Colors.grey)),
                                    Text(monthYear, style: const TextStyle(fontSize: 18, color: Colors.grey)),
                                  ],
                                ),
                              ],
                            ),
                            if (_isToday(selectedDate))
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFC8F2C0),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('Today', style: TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF2D6A1E))),
                              )
                          ],
                        ),

                        const SizedBox(height: 20),

                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: weekDates.map((date) {
                              final isSelected = DateFormat('yyyy-MM-dd').format(date) ==
                                  DateFormat('yyyy-MM-dd').format(selectedDate);
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedDate = date;
                                    selectedStartHour = null;
                                  });
                                  fetchBookedSlots();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isSelected ? Colors.orange[400] : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(DateFormat('E').format(date)[0], style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.black54)),
                                      const SizedBox(height: 2),
                                      Text(DateFormat('dd').format(date), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black)),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const SizedBox(height: 30),


                        Row(
                          children: [
                            const Icon(Icons.access_time, color: Colors.green),
                            const SizedBox(width: 8),
                            const Text("Select Time Range", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          ],
                        ),

                        const SizedBox(height: 20),

                        const Text("Select Start Hour", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),


                        allowedHours.isEmpty
                            ? Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.orange),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  "No available time slots for today. Please select another date.",
                                  style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                        )
                            : DropdownButtonFormField<String>(
                          decoration: const InputDecoration(labelText: "Start Time"),
                          value: (selectedStartHour != null && allowedHours.contains(selectedStartHour!) && isSlotAvailable(selectedStartHour!, selectedDuration))
                              ? selectedStartHour
                              : null,
                          items: allowedHours.map((hour) {
                            final available = isSlotAvailable(hour, selectedDuration);
                            return DropdownMenuItem<String>(
                              value: available ? hour : null,
                              enabled: available,
                              child: Row(
                                children: [
                                  Icon(Icons.circle, size: 10, color: available ? Colors.green : Colors.red),
                                  const SizedBox(width: 8),
                                  Text(hour, style: TextStyle(color: available ? Colors.black : Colors.grey, fontWeight: available ? FontWeight.normal : FontWeight.bold)),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                selectedStartHour = value;
                              });
                            }
                          },
                          validator: (value) => value == null ? "Please select start time" : null,
                        ),

                        const SizedBox(height: 20),

                        const Text("Duration", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),

                        DropdownButtonFormField<int>(
                          value: selectedDuration,
                          decoration: InputDecoration(
                            hintText: "Select duration",
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: [1, 2, 3, 4, 5, 6]
                              .map((hours) => DropdownMenuItem(value: hours, child: Text("$hours Hour${hours > 1 ? 's' : ''}")))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                selectedDuration = value;
                              });
                            }
                          },
                        ),

                        const SizedBox(height: 30),

                        if (selectedDuration > 0)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  "Selected Duration: $selectedDuration Hour${selectedDuration > 1 ? 's' : ''}",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "Total Price: ₹${calculateTotalPriceFormatted()}",
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
                                ),

                              ],
                            ),
                          ),

                        const SizedBox(height: 20),

                        const Text("Team Info", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: teamNameController,
                          decoration: InputDecoration(
                            labelText: "Team Name (Optional)",
                            prefixIcon: const Icon(Icons.group),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),

                        const SizedBox(height: 20),

                        TextFormField(
                          controller: playerCountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: "Number of Players (Optional)",
                            prefixIcon: const Icon(Icons.person),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),

                        const SizedBox(height: 30),

                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (_formKey.currentState!.validate()) {
                                try {
                                  await saveBooking();
                                  if (mounted) {
                                    onPressed: () async {
                                      if (_formKey.currentState!.validate()) {
                                        try {
                                          await saveBooking();
                                          if (mounted) {
                                            onPressed: () async {
                                              if (_formKey.currentState!.validate()) {
                                                try {
                                                  await saveBooking();

                                                  if (mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      const SnackBar(
                                                        content: Text("Booking Successful! 🎉"),
                                                        backgroundColor: Colors.green,
                                                        duration: Duration(seconds: 2),
                                                      ),
                                                    );

                                                    await Future.delayed(const Duration(seconds: 2));

                                                    Navigator.pushReplacement(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) => boxownerhomepage(
                                                          email: FirebaseAuth.instance.currentUser?.email ?? '',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                } catch (e) {
                                                  if (mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                                                    );
                                                  }
                                                }
                                              }
                                            };

                              }
                                        } catch (e) {
                                          if (mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text(e.toString())),
                                            );
                                          }
                                        }
                                      }
                                    };

                              }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[700],
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: const Text(
                              "Book Now",
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
