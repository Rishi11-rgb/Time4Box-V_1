import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OwnerBookingsPage extends StatelessWidget {
  final String ownerId;
  const OwnerBookingsPage({Key? key, required this.ownerId}) : super(key: key);

  // Get only future or ongoing bookings
  Future<List<QueryDocumentSnapshot>> _getOwnerBookings() async {
    try {
      final List<QueryDocumentSnapshot> allBookings = [];

      // First try direct match on ownerId
      final directOwnerBookings = await FirebaseFirestore.instance
          .collection('bookings')
          .where('ownerId', isEqualTo: ownerId)
          .get();
      allBookings.addAll(directOwnerBookings.docs);

      // If none found, check boxes owned by this owner
      if (directOwnerBookings.docs.isEmpty) {
        final ownerBoxes = await FirebaseFirestore.instance
            .collection('box_detail')
            .where('boxOwnerId', isEqualTo: ownerId)
            .get();

        if (ownerBoxes.docs.isNotEmpty) {
          final boxIds =
          ownerBoxes.docs.map((doc) => doc['boxId']).toList();
          final boxBookings = await FirebaseFirestore.instance
              .collection('bookings')
              .where('boxId', whereIn: boxIds)
              .get();
          allBookings.addAll(boxBookings.docs);
        }
      }

      final now = DateTime.now();

      // ▼ FILTER: Keep only bookings that haven't ended yet
      final upcomingBookings = allBookings.where((doc) {
        try {
          // Parse booking date
          final date = DateTime.parse(doc['date']);
          final endTime = doc['endTime'] ?? '';
          DateTime bookingEnd;

          if (endTime.contains(':')) {
            final hour = int.parse(endTime.split(':')[0]);
            final minute = int.parse(endTime.split(':')[1].split(' ')[0]);
            bookingEnd =
                DateTime(date.year, date.month, date.day, hour, minute);
          } else {
            bookingEnd = date;
          }

          return bookingEnd.isAfter(now);
        } catch (e) {
          return true; // if parsing fails, keep it
        }
      }).toList();

      return upcomingBookings;
    } catch (e) {
      print('Error getting bookings: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    const greenColor = Color.fromRGBO(114, 204, 80, 1);
    const creamColor = Color.fromRGBO(255, 250, 220, 1);

    return Scaffold(
      backgroundColor: greenColor,
      appBar: AppBar(
        title: const Text('My Box Bookings'),
        backgroundColor: greenColor,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: creamColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(50),
            topRight: Radius.circular(50),
          ),
        ),
        child: FutureBuilder<List<QueryDocumentSnapshot>>(
          future: _getOwnerBookings(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(child: Text('Error loading bookings'));
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(
                child: Text('No upcoming bookings found'),
              );
            }

            final bookings = snapshot.data!;
            final Map<String, List<QueryDocumentSnapshot>> grouped = {};
            for (var doc in bookings) {
              final boxId = doc['boxId'].toString();
              grouped.putIfAbsent(boxId, () => []).add(doc);
            }

            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              children: grouped.entries.map((entry) {
                final boxBookings = entry.value;
                final boxName = boxBookings.first['boxName'] ?? '';
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 4,
                  margin:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  child: ExpansionTile(
                    title: Text(
                      boxName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    children: boxBookings.map((booking) {
                      final date = DateTime.parse(booking['date']);
                      final startTime = booking['startTime'] ?? '';
                      final endTime = booking['endTime'] ?? '';
                      final userName = booking['userName'] ?? '';
                      final userEmail = booking['userEmail'] ?? '';

                      return Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date: ${date.day}/${date.month}/${date.year}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                            ),
                            Text('Time: $startTime - $endTime'),
                            Text('User: $userName'),
                            Text('Email: $userEmail'),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}
