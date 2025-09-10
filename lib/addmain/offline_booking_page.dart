import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'shimmer_utils.dart';

class OfflineBookingPage extends StatefulWidget {
  final int boxId;
  final String boxName;
  final String ownerId;
  final String openingTimeSlot;
  final String closingTimeSlot;

  const OfflineBookingPage({
    super.key,
    required this.boxId,
    required this.boxName,
    required this.ownerId,
    required this.openingTimeSlot,
    required this.closingTimeSlot,
  });

  @override
  State<OfflineBookingPage> createState() => _OfflineBookingPageState();
}

class _OfflineBookingPageState extends State<OfflineBookingPage> {
  late List<DateTime> weekDates;
  late DateTime selectedDate;
  late List<String> allowedHours;
  int selectedDuration = 1;
  double boxPrice = 0;
  String openingTimeSlot = "09:00"; // Default values
  String closingTimeSlot = "22:00"; // Default values
  String? selectedStartHour;
  List<String> bookedSlots = [];

  TextEditingController customerNameController = TextEditingController();
  TextEditingController customerPhoneController = TextEditingController();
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
    int openH = _parseHour(openingTimeSlot);
    int closeH = _parseHour(closingTimeSlot);

    allowedHours = [];
    for (int h = openH; h < closeH; h++) {
      String timeSlot = h.toString().padLeft(2, '0') + ":00";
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
        
        // Extract opening and closing time slots from database
        openingTimeSlot = data['openingTimeSlot']?.toString() ?? '09:00';
        closingTimeSlot = data['closingTimeSlot']?.toString() ?? '22:00';
        
        // Extract box price
        final dynamic price = data['boxPrice'] ?? 1;
        double parsedPrice;

        if (price is int) {
          parsedPrice = price.toDouble();
        } else if (price is double) {
          parsedPrice = price;
        } else if (price is String) {
          parsedPrice = double.tryParse(price) ?? 2;
        } else {
          parsedPrice = 2;
        }

        setState(() {
          boxPrice = parsedPrice;
        });
        
        // Parse allowed hours after getting the time slots
        _parseAllowedHours();
      } else {
        setState(() {
          boxPrice = 1;
          openingTimeSlot = '09:00';
          closingTimeSlot = '22:00';
        });
        _parseAllowedHours();
      }
    } catch (e) {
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

      setState(() {
        bookedSlots = slots.toList();
      });
    } finally {
      setState(() => isLoading = false);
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

  Future<void> saveOfflineBooking() async {
    if (selectedStartHour == null || selectedStartHour!.isEmpty) {
      throw Exception("Please select a start time");
    }

    if (customerNameController.text.trim().isEmpty) {
      throw Exception("Please enter customer name");
    }

    if (customerPhoneController.text.trim().isEmpty) {
      throw Exception("Please enter customer phone number");
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final calculatedEndTime = calculateEndTime(selectedStartHour!, selectedDuration);

    // Check for conflicts
    final hasConflict = await _checkConflicts(dateStr);
    if (hasConflict) {
      throw Exception("Selected slot is already booked");
    }

    // Get owner data
    final ownerData = await _getOwnerData();

    final bookingData = {
      'boxId': widget.boxId,
      'boxName': widget.boxName,
      'ownerId': widget.ownerId,
      'ownerName': ownerData['name'] ?? 'Unknown Owner',
      'ownerEmail': ownerData['email'] ?? 'No Email',
      'userId': 'OFFLINE_BOOKING',
      'userName': customerNameController.text.trim(),
      'userEmail': 'offline@booking.com',
      'customerPhone': customerPhoneController.text.trim(),
      'date': dateStr,
      'startTime': selectedStartHour,
      'endTime': calculatedEndTime,
      'duration': selectedDuration,
      'totalPrice': calculateTotalPrice(),
      'boxPrice': boxPrice,
      'teamName': teamNameController.text.trim(),
      'playerCount': playerCountController.text.trim(),
      'isOfflineBooking': true,
      'createdAt': FieldValue.serverTimestamp(),
    };

    final bookingTimeData = {
      'boxId': widget.boxId,
      'userId': 'OFFLINE_BOOKING',
      'date': dateStr,
      'startTime': selectedStartHour,
      'endTime': calculatedEndTime,
      'isOfflineBooking': true,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await Future.wait([
      FirebaseFirestore.instance.collection('bookings').add(bookingData),
      FirebaseFirestore.instance.collection('booking_time').add(bookingTimeData),
    ]);
  }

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
      print("Warning: Could not fetch owner data: $e");
    }

    return {
      'name': 'Unknown Owner',
      'email': 'No Email',
    };
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return now.year == date.year && now.month == date.month && now.day == date.day;
  }

  @override
  Widget build(BuildContext context) {
    String day = DateFormat('dd').format(selectedDate);
    String weekday = DateFormat('E').format(selectedDate);
    String monthYear = DateFormat('MMMM yyyy').format(selectedDate);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Add Offline Booking'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: isLoading
          ? const CircularProgressIndicator(backgroundColor: Colors.green)
          : FloatingActionButton.extended(
        onPressed: () async {
          if (!_formKey.currentState!.validate()) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Please fill all required fields")),
            );
            return;
          }

          if (allowedHours.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("No available time slots for today. Please select another date."),
                backgroundColor: Colors.orange,
              ),
            );
            return;
          }

          setState(() => isLoading = true);

          try {
            await saveOfflineBooking();

            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("🎉 Offline booking added successfully!"),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );

            Navigator.of(context).pop();

          } catch (e) {
            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('❌ Offline booking failed: $e'),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 5),
              ),
            );
          } finally {
            if (mounted) {
              setState(() => isLoading = false);
            }
          }
        },
        label: const Text("Add Booking", style: TextStyle(color: Colors.white, fontSize: 16)),
        icon: const Icon(Icons.add, color: Colors.white, size: 24),
        backgroundColor: Colors.green,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date Header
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

                // Date Selector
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

                const SizedBox(height: 50),

                // Customer Information Section
                const Text("Customer Information", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),

                TextFormField(
                  controller: customerNameController,
                  decoration: InputDecoration(
                    labelText: "Customer Name *",
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) => value?.trim().isEmpty == true ? "Please enter customer name" : null,
                ),

                const SizedBox(height: 20),

                TextFormField(
                  controller: customerPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: "Customer Phone *",
                    prefixIcon: const Icon(Icons.phone),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) => value?.trim().isEmpty == true ? "Please enter customer phone" : null,
                ),

                const SizedBox(height: 30),

                // Time Selection Header
                Row(
                  children: [
                    const Icon(Icons.access_time, color: Colors.green),
                    const SizedBox(width: 8),
                    const Text("Select Time Range", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    if (_isToday(selectedDate))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Text(
                          "IST: ${DateFormat('HH:mm').format(_getCurrentISTTime())}",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 20),

                Text("Select Start Hour", style: const TextStyle(fontWeight: FontWeight.bold)),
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

                Text("Duration", style: const TextStyle(fontWeight: FontWeight.bold)),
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
                          "Total Price: ₹${calculateTotalPrice()}",
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 15),

                const Text("Team Info (Optional)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),

                TextFormField(
                  controller: teamNameController,
                  decoration: InputDecoration(
                    labelText: "Team Name",
                    prefixIcon: const Icon(Icons.group),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),

                const SizedBox(height: 20),

                TextFormField(
                  controller: playerCountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Number of Players",
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 