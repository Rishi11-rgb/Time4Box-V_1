import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'user_bottom_bar.dart';
import 'homepage.dart';
import 'acountdetail.dart';
import 'shimmer_utils.dart';

class BookingHistoryPage extends StatefulWidget {
  const BookingHistoryPage({super.key});

  @override
  State<BookingHistoryPage> createState() => _BookingHistoryPageState();
}

class _BookingHistoryPageState extends State<BookingHistoryPage> {
  User? user;
  List<QueryDocumentSnapshot> past = [];
  List<QueryDocumentSnapshot> upcoming = [];
  bool isLoading = true;

  // Helper method to check if booking is within 24 hours
  bool _isWithin24Hours(DateTime date, String startTime) {
    try {
      final now = DateTime.now();
      final bookingDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(startTime.split(':')[0]),
        int.parse(startTime.split(':')[1].split(' ')[0]),
      );
      final timeDifference = bookingDateTime.difference(now);
      return timeDifference.inHours < 24 && !timeDifference.isNegative;
    } catch (e) {
      print('Error calculating time difference: $e');
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    user = FirebaseAuth.instance.currentUser;
    fetchBookings();
  }

  Future<void> fetchBookings() async {
    if (user == null) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('userId', isEqualTo: user!.uid)
        .orderBy('date', descending: false)
        .get();

    final now = DateTime.now();
    final upcomingList = <QueryDocumentSnapshot>[];
    final pastList = <QueryDocumentSnapshot>[];

    for (var doc in snapshot.docs) {
      final date = DateTime.parse(doc['date']);
      final startTime = doc['startTime'] ?? '';
      DateTime bookingStart;
      try {
        bookingStart = DateTime(
          date.year,
          date.month,
          date.day,
          int.parse(startTime.split(':')[0]) +
              (startTime.contains('PM') && !startTime.startsWith('12') ? 12 : 0),
          int.parse(startTime.split(':')[1].split(' ')[0]),
        );
      } catch (_) {
        bookingStart = date;
      }

      if (bookingStart.isBefore(now)) {
        pastList.add(doc);
      } else {
        upcomingList.add(doc);
      }
    }

    setState(() {
      upcoming = upcomingList;
      past = pastList;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Not logged in')),
      );
    }

    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        width: screenW,
        height: screenH,
        color: Colors.black,
        child: Stack(
          children: [
            // Green top header container with title
            Container(
              padding: const EdgeInsets.only(top: 45),
              alignment: Alignment.center,
              height: 120,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color.fromRGBO(114, 204, 80, 1),
              ),
              child: const Text(
                "My Bookings",
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Positioned back button on top left inside green header
            Positioned(
              top: 45,
              left: 10,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            // Skin color rounded container body positioned below green header
            Positioned(
              top: 100, // just below green header
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color.fromRGBO(255, 250, 220, 1), // Skin color
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: isLoading
                    ? ListView(
                  padding: EdgeInsets.zero,
                  children: List.generate(
                    6,
                        (index) => ShimmerUtils.bookingHistoryShimmer(),
                  ),
                )
                    : (upcoming.isEmpty && past.isEmpty)
                    ? const Center(child: Text('No bookings found'))
                    : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    if (upcoming.isNotEmpty) ...[
                      const Text(
                        'Upcoming Bookings',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...upcoming.map((doc) => _buildBookingCard(doc, false)),
                      const SizedBox(height: 24),
                    ],
                    if (past.isNotEmpty) ...[
                      const Text(
                        'Past Bookings',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...past.map((doc) => _buildBookingCard(doc, true)),
                    ],
                    SizedBox(height: 50,)
                  ],
                ),
              ),
            ),

            // Bottom navigation bar fixed at bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: UserBottomBar(
                currentIndex: 1,
                onTap: (index) {
                  if (index == 0) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const homepage()),
                    );
                  } else if (index == 2) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const accountdetail()),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingCard(QueryDocumentSnapshot doc, bool isPast) {
    final boxName = doc['boxName'] ?? '';
    final date = DateTime.parse(doc['date']);
    final startTime = doc['startTime'] ?? '';
    final endTime = doc['endTime'] ?? '';
    final teamName = doc['teamName'] ?? '';
    final playerCount = doc['playerCount'] ?? '';

    final isWithin24Hours = _isWithin24Hours(date, startTime);

    return Card(
      color: isPast ? Colors.grey[200] : Colors.green[100],
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(boxName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 4),
          Text('Date: ${date.day}/${date.month}/${date.year}'),
          Text('Time: $startTime - $endTime'),
          if (teamName.isNotEmpty) Text('Team: $teamName'),
          if (playerCount.isNotEmpty) Text('Players: $playerCount'),
          const SizedBox(height: 4),
          Text(
            isPast ? 'Status: Past' : 'Status: Upcoming',
            style: TextStyle(color: isPast ? Colors.grey : Colors.green),
          ),
          if (isWithin24Hours && !isPast)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '⚠️ Cannot edit within 24 hours of booking',
                style: TextStyle(
                  color: Colors.orange[700],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            Tooltip(
              message: isPast
                  ? 'Cannot edit past bookings'
                  : isWithin24Hours
                  ? 'Cannot edit bookings within 24 hours'
                  : 'Edit booking',
              child: IconButton(
                icon: Icon(
                  Icons.edit,
                  color: (isPast || isWithin24Hours) ? Colors.grey : Colors.blue,
                ),
                onPressed: (isPast || isWithin24Hours)
                    ? null
                    : () async {
                  await showDialog(
                    context: context,
                    builder: (context) => _EditBookingDialog(doc: doc),
                  );
                  fetchBookings();
                },
              ),
            ),
            // Only show delete button for past bookings
            if (isPast)
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Booking'),
                      content: const Text('Are you sure you want to delete this booking?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel')),
                        TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    try {
                      await doc.reference.delete();
                      // Also delete from booking_time collection
                      final bookingTimeQuery = await FirebaseFirestore.instance
                          .collection('booking_time')
                          .where('boxId', isEqualTo: doc['boxId'])
                          .where('date', isEqualTo: doc['date'])
                          .where('startTime', isEqualTo: doc['startTime'])
                          .where('endTime', isEqualTo: doc['endTime'])
                          .get();

                      for (var bookingTimeDoc in bookingTimeQuery.docs) {
                        await bookingTimeDoc.reference.delete();
                      }
                      print('✅ Booking deleted from both collections');
                      fetchBookings();
                    } catch (e) {
                      print('❌ Error deleting booking: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error deleting booking: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
          ]),
        ]),
      ),
    );
  }
}

// The _EditBookingDialog class remains unchanged from your original code and works well with this layout.
// Insert your full _EditBookingDialog code here or keep separate.


class _EditBookingDialog extends StatefulWidget {
  final QueryDocumentSnapshot doc;
  const _EditBookingDialog({Key? key, required this.doc}) : super(key: key);

  @override
  State<_EditBookingDialog> createState() => _EditBookingDialogState();
}

class _EditBookingDialogState extends State<_EditBookingDialog> {
  late TextEditingController teamNameController;
  late TextEditingController playerCountController;
  late DateTime selectedDate;

  String? selectedStartTime;
  String? selectedEndTime;
  List<String> availableTimeSlots = [];
  List<String> allTimeSlots = []; // All time slots including booked ones
  bool isLoading = true;
  String openingTime = "10:0";
  String closingTime = "22:0";
  Set<String> bookedSlots = {};
  String? tempLockId;
  int originalDuration = 0; // Store original booking duration
  int currentDuration = 0; // Current selected duration for editing

  @override
  void initState() {
    super.initState();
    teamNameController = TextEditingController(text: widget.doc['teamName'] ?? '');
    playerCountController = TextEditingController(text: widget.doc['playerCount'] ?? '');

    // Handle different date formats
    try {
      selectedDate = DateTime.parse(widget.doc['date']);
    } catch (e) {
      // If parsing fails, try to parse as ISO string or use current date
      try {
        selectedDate = DateTime.parse(widget.doc['date'].toString());
      } catch (e2) {
        selectedDate = DateTime.now();
        print('Error parsing date: $e2, using current date');
      }
    }

    selectedStartTime = widget.doc['startTime'] ?? '';
    selectedEndTime = widget.doc['endTime'] ?? '';

    // Calculate original duration
    if (selectedStartTime != null && selectedEndTime != null && selectedStartTime!.isNotEmpty && selectedEndTime!.isNotEmpty) {
      try {
        int startHour = _parseHour(selectedStartTime!);
        int endHour = _parseHour(selectedEndTime!);
        originalDuration = endHour - startHour;
        if (originalDuration <= 0) originalDuration = 1; // Fallback
        print('Original duration calculated: $originalDuration hours');
      } catch (e) {
        print('Error calculating original duration: $e');
        originalDuration = 1; // Default fallback
      }
    } else {
      originalDuration = 1; // Default fallback
      print('Using default duration: $originalDuration hour');
    }

    // Set current duration to original duration initially
    currentDuration = originalDuration;

    _createTempLock();
    _fetchBoxDetails();
  }

  @override
  void dispose() {
    _removeTempLock();
    super.dispose();
  }

  Future<void> _createTempLock() async {
    try {
      // Validate required fields before creating temp lock
      if (widget.doc['boxId'] == null || widget.doc['userId'] == null ||
          selectedStartTime == null || selectedEndTime == null) {
        print('Missing required fields for temp lock');
        return;
      }

      // Create a temporary lock in booking_time collection
      final lockDoc = await FirebaseFirestore.instance
          .collection('booking_time')
          .add({
        'boxId': widget.doc['boxId'],
        'userId': widget.doc['userId'],
        'date': DateFormat('yyyy-MM-dd').format(selectedDate),
        'startTime': selectedStartTime,
        'endTime': selectedEndTime,
        'isTempLock': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      tempLockId = lockDoc.id;
      print('Temp lock created with ID: $tempLockId');
    } catch (e) {
      print('Error creating temp lock: $e');
    }
  }

  Future<void> _removeTempLock() async {
    if (tempLockId != null) {
      try {
        await FirebaseFirestore.instance
            .collection('booking_time')
            .doc(tempLockId)
            .delete();
        print('Temp lock removed: $tempLockId');
      } catch (e) {
        print('Error removing temp lock: $e');
      }
    }
  }

  Future<void> _fetchBoxDetails() async {
    try {
      final boxId = widget.doc['boxId'];
      final query = await FirebaseFirestore.instance
          .collection('box_detail')
          .where('boxId', isEqualTo: boxId)
          .get();

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();
        setState(() {
          openingTime = data['openingTime'] ?? "10:0";
          closingTime = data['closingTime'] ?? "22:0";
        });
      }
    } catch (e) {
      print('Error fetching box details: $e');
    } finally {
      await _fetchBookedSlots();
      _generateTimeSlots();
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _fetchBookedSlots() async {
    try {
      final boxId = widget.doc['boxId'];
      if (boxId == null) {
        print('Box ID is null, cannot fetch booked slots');
        return;
      }

      final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
      final currentBookingId = widget.doc.id;

      // Fetch all bookings for this box on the selected date
      final bookingsSnapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('boxId', isEqualTo: boxId)
          .where('date', isEqualTo: dateStr)
          .get();

      final bookingTimeSnapshot = await FirebaseFirestore.instance
          .collection('booking_time')
          .where('boxId', isEqualTo: boxId)
          .where('date', isEqualTo: dateStr)
          .get();

      Set<String> slots = {};

      // Process bookings collection
      for (var doc in bookingsSnapshot.docs) {
        // Skip the current booking being edited
        if (doc.id == currentBookingId) continue;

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

        // Skip if this is our own temp lock
        if (data['isTempLock'] == true && data['userId'] == widget.doc['userId']) {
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

      setState(() {
        bookedSlots = slots;
      });
    } catch (e) {
      print('Error fetching booked slots: $e');
      setState(() {
        bookedSlots = {};
      });
    }
  }

  void _generateTimeSlots() {
    // Parse opening and closing times
    int openH = _parseHour(openingTime);
    int closeH = _parseHour(closingTime);

    availableTimeSlots = [];
    allTimeSlots = [];

    // Get current booking's time range
    int currentBookingStart = _parseHour(widget.doc['startTime'] ?? '');
    int currentBookingEnd = _parseHour(widget.doc['endTime'] ?? '');

    // Calculate maximum start hour based on duration to ensure enough consecutive time
    int maxStartHour = closeH - currentDuration;

    for (int h = openH; h <= maxStartHour; h++) {
      String timeSlot = h.toString().padLeft(2, '0') + ":00";
      allTimeSlots.add(timeSlot);

      // Check if this time slot and the required duration can be accommodated
      bool canAccommodateDuration = true;
      bool isCurrentBookingSlot = (h >= currentBookingStart && h < currentBookingEnd);
      
      // Check if all required consecutive hours are available
      for (int i = 0; i < currentDuration; i++) {
        String checkSlot = (h + i).toString().padLeft(2, '0') + ":00";
        bool isBooked = bookedSlots.contains(checkSlot);
        bool isPartOfCurrentBooking = ((h + i) >= currentBookingStart && (h + i) < currentBookingEnd);
        
        // If any slot in the duration range is booked by another booking, it's not available
        if (isBooked && !isPartOfCurrentBooking) {
          canAccommodateDuration = false;
          break;
        }
      }

      // Add to available slots if it can accommodate the duration OR if it's part of current booking
      if (canAccommodateDuration || isCurrentBookingSlot) {
        availableTimeSlots.add(timeSlot);
      }
    }

    // Ensure current booking times are always available
    if (selectedStartTime != null && !availableTimeSlots.contains(selectedStartTime)) {
      availableTimeSlots.add(selectedStartTime!);
      availableTimeSlots.sort(); // Keep them in order
    }

    // Auto-calculate end time when start time changes
    _updateEndTime();
  }

  int _parseHour(String time) {
    try {
      if (time.isEmpty) return 0;

      // Handle different time formats
      String cleanTime = time.trim();
      if (cleanTime.contains(':')) {
        return int.parse(cleanTime.split(":")[0]);
      } else if (cleanTime.length >= 2) {
        // Handle format like "10" or "10:00"
        return int.parse(cleanTime.substring(0, 2));
      } else {
        return int.parse(cleanTime);
      }
    } catch (e) {
      print('Error parsing hour from "$time": $e');
      return 0;
    }
  }

  void _updateEndTime() {
    if (selectedStartTime == null || selectedStartTime!.isEmpty) {
      selectedEndTime = null;
      return;
    }

    try {
      int startHour = _parseHour(selectedStartTime!);
      int endHour = startHour + currentDuration;
      int closeH = _parseHour(closingTime);

      // Check if the calculated end time is within closing hours
      if (endHour <= closeH) {
        selectedEndTime = endHour.toString().padLeft(2, '0') + ":00";
      } else {
        // If end time exceeds closing hours, set to closing time
        selectedEndTime = closeH.toString().padLeft(2, '0') + ":00";
      }
      print('End time updated: $selectedEndTime (start: $selectedStartTime, duration: $currentDuration)');
    } catch (e) {
      print('Error updating end time: $e');
      selectedEndTime = null;
    }
  }

  bool _isTimeRangeAvailable(String startTime, String endTime) {
    int startHour = _parseHour(startTime);
    int endHour = _parseHour(endTime);

    // Get current booking's time range
    int currentBookingStart = _parseHour(widget.doc['startTime'] ?? '');
    int currentBookingEnd = _parseHour(widget.doc['endTime'] ?? '');

    for (int h = startHour; h < endHour; h++) {
      String timeSlot = h.toString().padLeft(2, '0') + ":00";

      // Check if this time slot is booked by another booking
      bool isBooked = bookedSlots.contains(timeSlot);
      bool isCurrentBookingSlot = (h >= currentBookingStart && h < currentBookingEnd);

      // If it's booked by another booking (not current booking), then it's not available
      if (isBooked && !isCurrentBookingSlot) {
        return false;
      }
    }
    return true;
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
        selectedStartTime = null;
        selectedEndTime = null;
      });
      await _fetchBookedSlots();
      _generateTimeSlots();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const AlertDialog(
        content: Center(child: CircularProgressIndicator()),
      );
    }

    return AlertDialog(
      title: const Text('Edit Booking'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text('Date: '),
                TextButton(
                  onPressed: () => _pickDate(context),
                  child: Text('${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Start Time Dropdown
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Start Time',
                border: OutlineInputBorder(),
              ),
              value: selectedStartTime != null && selectedStartTime!.isNotEmpty ? selectedStartTime : null,
              items: () {
                // Create a map to ensure unique values and prevent duplicates
                Map<String, bool> uniqueTimeSlots = {};
                
                final currentBookingTime = widget.doc['startTime'] as String? ?? '';
                
                // Add all available time slots
                for (String time in availableTimeSlots) {
                  if (time.isNotEmpty) {
                    uniqueTimeSlots[time] = true;
                  }
                }
                
                // Always ensure current booking time is included if it exists
                if (currentBookingTime.isNotEmpty) {
                  uniqueTimeSlots[currentBookingTime] = availableTimeSlots.contains(currentBookingTime);
                }
                
                // Convert to sorted list
                List<String> sortedTimeSlots = uniqueTimeSlots.keys.toList();
                sortedTimeSlots.sort();
                
                print('Creating dropdown with ${sortedTimeSlots.length} unique time slots: $sortedTimeSlots');
                
                // Create dropdown items
                return sortedTimeSlots.map((time) {
                  final isAvailable = uniqueTimeSlots[time] ?? false;
                  final isCurrentBooking = time == currentBookingTime;

                  // Calculate time range for display
                  final startHour = _parseHour(time);
                  final endHour = startHour + currentDuration;
                  final endTime = endHour.toString().padLeft(2, '0') + ":00";
                  final timeRange = "$time - $endTime";

                  return DropdownMenuItem<String>(
                    value: time, // Always use time as value (no null values)
                    child: Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 10,
                          color: isAvailable ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeRange,
                          style: TextStyle(
                            color: isAvailable ? Colors.black : Colors.grey,
                            fontWeight: isCurrentBooking ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        if (isCurrentBooking)
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Text(
                              '(Current)',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }).toList();
              }(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedStartTime = value;
                    _updateEndTime();
                  });
                }
              },
              validator: (value) => value == null ? "Please select start time" : null,
            ),

            const SizedBox(height: 16),

            // Duration Display (Read-only)
            TextFormField(
              initialValue: '$currentDuration Hour${currentDuration > 1 ? 's' : ''}',
              decoration: const InputDecoration(
                labelText: 'Duration',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.lock, color: Colors.grey),
              ),
              readOnly: true,
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 16),

            // Show booking summary if both times are selected
            if (selectedStartTime != null && selectedEndTime != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.access_time, color: Colors.blue, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Booking Summary:',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Start: $selectedStartTime',
                      style: const TextStyle(fontSize: 14),
                    ),
                    Text(
                      'End: $selectedEndTime',
                      style: const TextStyle(fontSize: 14),
                    ),
                    Text(
                      'Duration: $currentDuration hour${currentDuration > 1 ? 's' : ''}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            TextField(
              controller: teamNameController,
              decoration: const InputDecoration(
                labelText: 'Team Name',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: playerCountController,
              decoration: const InputDecoration(
                labelText: 'Player Count',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await _removeTempLock();
            Navigator.pop(context);
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: selectedStartTime != null && selectedEndTime != null ? () async {
            // Validate that end time is after start time
            if (_parseHour(selectedEndTime!) <= _parseHour(selectedStartTime!)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('End time must be after start time'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            // Check if the selected time range conflicts with existing bookings
            if (!_isTimeRangeAvailable(selectedStartTime!, selectedEndTime!)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Selected time range conflicts with existing bookings'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            // Remove the temporary lock first
            await _removeTempLock();

            try {
              // Update the booking in bookings collection
              await widget.doc.reference.update({
                'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                'startTime': selectedStartTime,
                'endTime': selectedEndTime,
                'duration': currentDuration,
                'teamName': teamNameController.text,
                'playerCount': playerCountController.text,
              });

              // Also update the corresponding entry in booking_time collection
              final bookingTimeQuery = await FirebaseFirestore.instance
                  .collection('booking_time')
                  .where('boxId', isEqualTo: widget.doc['boxId'])
                  .where('date', isEqualTo: widget.doc['date'])
                  .where('startTime', isEqualTo: widget.doc['startTime'])
                  .where('endTime', isEqualTo: widget.doc['endTime'])
                  .get();

              // Update all matching documents in booking_time collection
              for (var bookingTimeDoc in bookingTimeQuery.docs) {
                await bookingTimeDoc.reference.update({
                  'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                  'startTime': selectedStartTime,
                  'endTime': selectedEndTime,
                });
              }

              print('✅ Booking updated in both collections');
              Navigator.pop(context);
            } catch (e) {
              print('❌ Error updating booking: $e');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating booking: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          } : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}