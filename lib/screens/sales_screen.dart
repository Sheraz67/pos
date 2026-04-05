import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Bill> _sales = [];
  List<Bill> _filteredSales = [];
  final _searchController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedPreset = 'today'; // today, 7days, 30days, custom

  @override
  void initState() {
    super.initState();
    _setPreset('today');
    _loadSales();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadSales() {
    _sales = DatabaseService.getAllBills();
    _applyFilters();
  }

  void _applyFilters() {
    setState(() {
      List<Bill> result = _sales;

      // Apply date range filter
      if (_startDate != null) {
        final start = DateTime(_startDate!.year, _startDate!.month, _startDate!.day);
        result = result.where((bill) => !bill.date.isBefore(start)).toList();
      }
      if (_endDate != null) {
        final end = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
        result = result.where((bill) => !bill.date.isAfter(end)).toList();
      }

      // Apply search filter
      final query = _searchController.text.trim();
      if (query.isNotEmpty) {
        final lowerQuery = query.toLowerCase();
        result = result.where((bill) {
          final nameMatch = bill.customerName.toLowerCase().contains(lowerQuery);
          final invoiceMatch = bill.items.any(
            (item) => item.itemId.toLowerCase().contains(lowerQuery),
          );
          return nameMatch || invoiceMatch;
        }).toList();
      }

      _filteredSales = result;
    });
  }

  void _setPreset(String preset) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _selectedPreset = preset;
    switch (preset) {
      case 'today':
        _startDate = today;
        _endDate = today;
        break;
      case '7days':
        _startDate = today.subtract(const Duration(days: 6));
        _endDate = today;
        break;
      case '30days':
        _startDate = today.subtract(const Duration(days: 29));
        _endDate = today;
        break;
      case 'custom':
        // Keep current dates, user will pick
        break;
    }
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      _selectedPreset = 'custom';
      _startDate = picked;
      _applyFilters();
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? (_startDate ?? DateTime.now()),
      firstDate: _startDate ?? DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      _selectedPreset = 'custom';
      _endDate = picked;
      _applyFilters();
    }
  }

  double get _totalQtySold {
    return _filteredSales.fold(0, (sum, bill) {
      if (bill.items.isEmpty) return sum;
      return sum + bill.items.first.quantity;
    });
  }

  double get _totalAmount {
    return _filteredSales.fold(0, (sum, bill) => sum + bill.total);
  }

  Future<void> _deleteSale(Bill bill) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Delete Sale?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text('Are you sure you want to delete sale for "${bill.customerName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseService.deleteBill(bill.id);
      _loadSales();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sale deleted'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildPresetChip(String label, String preset) {
    final isSelected = _selectedPreset == preset;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          _setPreset(preset);
          _applyFilters();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1a3a6e) : Colors.white,
            border: Border.all(
              color: isSelected ? const Color(0xFF1a3a6e) : Colors.grey,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : Colors.grey[700],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Sales',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1a3a6e),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 15, 15, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _applyFilters(),
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Search by name or invoice no...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          // Preset chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15.0),
            child: Row(
              children: [
                _buildPresetChip('Today', 'today'),
                const SizedBox(width: 8),
                _buildPresetChip('7 Days', '7days'),
                const SizedBox(width: 8),
                _buildPresetChip('30 Days', '30days'),
                const SizedBox(width: 8),
                _buildPresetChip('Custom', 'custom'),
              ],
            ),
          ),
          // Custom date range (only visible when custom is selected)
          if (_selectedPreset == 'custom')
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 8, 15, 0),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _pickStartDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: _startDate != null ? const Color(0xFF1a3a6e) : Colors.grey),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, size: 16, color: _startDate != null ? const Color(0xFF1a3a6e) : Colors.grey),
                            const SizedBox(width: 6),
                            Text(
                              _startDate != null ? DateFormat('dd/MM/yy').format(_startDate!) : 'From',
                              style: TextStyle(
                                fontSize: 13,
                                color: _startDate != null ? const Color(0xFF1a3a6e) : Colors.grey[600],
                                fontWeight: _startDate != null ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: _pickEndDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: _endDate != null ? const Color(0xFF1a3a6e) : Colors.grey),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, size: 16, color: _endDate != null ? const Color(0xFF1a3a6e) : Colors.grey),
                            const SizedBox(width: 6),
                            Text(
                              _endDate != null ? DateFormat('dd/MM/yy').format(_endDate!) : 'To',
                              style: TextStyle(
                                fontSize: 13,
                                color: _endDate != null ? const Color(0xFF1a3a6e) : Colors.grey[600],
                                fontWeight: _endDate != null ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          // Summary row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Products: ${_filteredSales.length}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Qty Sold: ${_totalQtySold.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Total: ${_totalAmount.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1a3a6e)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Table header
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 15),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1a3a6e),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(flex: 2, child: Text('Date', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 3, child: Text('Name', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 2, child: Text('Invoice', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 2, child: Text('SPL No', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 2, child: Text('Price', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right)),
                Expanded(flex: 1, child: Text('Qty', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right)),
                SizedBox(width: 40),
              ],
            ),
          ),
          const SizedBox(height: 5),
          // Sales list
          Expanded(
            child: _filteredSales.isEmpty
                ? Center(
                    child: Text(
                      (_startDate != null || _endDate != null)
                          ? 'No sales in selected date range'
                          : 'No sales found',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[500],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    itemCount: _filteredSales.length,
                    itemBuilder: (context, index) {
                      final sale = _filteredSales[index];
                      final item = sale.items.isNotEmpty ? sale.items.first : null;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  DateFormat('dd/MM/yy').format(sale.date),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  sale.customerName,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item?.itemId ?? '-',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item?.unit ?? '-',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item?.price.toStringAsFixed(0) ?? '-',
                                  style: const TextStyle(fontSize: 13),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  item?.quantity.toStringAsFixed(0) ?? '-',
                                  style: const TextStyle(fontSize: 13),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              SizedBox(
                                width: 40,
                                child: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                  onPressed: () => _deleteSale(sale),
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
