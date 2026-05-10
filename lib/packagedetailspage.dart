import 'package:adhimedsdeliveryboy/orderapimodel.dart';
import 'package:flutter/material.dart';

class Packagedetailspage extends StatelessWidget {
  final List<OrderDetail> details;

  const Packagedetailspage({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 255, 255),
      appBar: AppBar(
        title: const Text('Package Details'),
        surfaceTintColor: const Color.fromARGB(255, 201, 255, 254),
        backgroundColor: const Color.fromARGB(255, 245, 255, 255),
        elevation: 2,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
      ),
      body: details.isEmpty
          ? const Center(
              child: Text(
                'No items in this package.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: details.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = details[index];
                return Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: Colors.green.shade100,
                      child: Text(
                        item.quantity?.toString() ?? '0',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ),
                    title: Text(
                      item.productName ?? 'Product Name Not Available',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('Quantity: ${item.quantity ?? 0}'),
                    trailing: Text(
                      '₹${(item.price ?? 0.0).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.green,
                      ),
                    ),
                    onTap: () {}, // Ripple effect
                  ),
                );
              },
            ),
    );
  }
}
