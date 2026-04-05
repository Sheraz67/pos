import 'package:flutter/material.dart';
import 'add_product_screen.dart';
import 'new_bill_screen.dart';
import 'sales_screen.dart';
import 'stock_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'POS',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1a3a6e),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 40),
            // Store name
            const Text(
              'Pannu Fertilizers',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1a3a6e),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Eidgah Road, Narowal',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 30),
            // Menu buttons
            _buildMenuButton(
              context,
              'Add Product',
              Icons.add_box,
              Colors.green,
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddProductScreen(),
                ),
              ),
            ),
            const SizedBox(height: 15),
            _buildMenuButton(
              context,
              'Add Sale',
              Icons.point_of_sale,
              const Color(0xFF1a3a6e),
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NewBillScreen(),
                ),
              ),
            ),
            const SizedBox(height: 15),
            _buildMenuButton(
              context,
              'Sales',
              Icons.receipt_long,
              Colors.purple,
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SalesScreen(),
                ),
              ),
            ),
            const SizedBox(height: 15),
            _buildMenuButton(
              context,
              'Stock',
              Icons.inventory,
              Colors.orange[700]!,
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StockScreen(),
                ),
              ),
            ),
            const Spacer(),
            // Contact info
            Text(
              '0308-6363647 | 0312-7223189',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuButton(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 80,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 3,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32),
            const SizedBox(width: 15),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
