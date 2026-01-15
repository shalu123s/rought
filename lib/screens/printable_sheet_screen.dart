// lib/screens/printable_sheet_screen.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/delivery_plan.dart';
import '../models/customer.dart';
import '../services/pdf_service.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/printable_header.dart';

class PrintableSheetScreen extends StatefulWidget {
  final DeliveryPlan plan;

  const PrintableSheetScreen({Key? key, required this.plan}) : super(key: key);

  @override
  State<PrintableSheetScreen> createState() => _PrintableSheetScreenState();
}

class _PrintableSheetScreenState extends State<PrintableSheetScreen> {
  bool _isGenerating = false;
  String? _pdfUrl;

  Future<void> _generateAndShare() async {
    setState(() => _isGenerating = true);

    try {
      final url = await PdfService.generateAndPrint(widget.plan);
      setState(() {
        _pdfUrl = url;
        _isGenerating = false;
      });

      if (url != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Delivery sheet generated & uploaded!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() => _isGenerating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _shareViaWhatsApp() {
    if (_pdfUrl == null) return;

    // Use new model getters
    final totalCustomers = widget.plan.totalCustomers;
    final totalWeight = widget.plan.totalWeight;

    final message = """
*New Delivery Sheet - ${widget.plan.date.toLocal().toString().substring(0, 10)}*

Trips: *${widget.plan.requiredTrips}*
Total Customers: *$totalCustomers*
Total Weight: *${totalWeight.toStringAsFixed(0)} kg*
${widget.plan.isMultiTrip ? "\nDriver returns to warehouse between trips" : ""}

Download PDF: $_pdfUrl
    """.trim();

    final uri = Uri.parse("https://wa.me/?text=${Uri.encodeComponent(message)}");
    launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildTripSection({
    required String tripTitle,
    required List<Customer> customers,
    required int startNumber,
  }) {
    if (customers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tripTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A5F3A)),
        ),
        const SizedBox(height: 12),
        const Divider(thickness: 2),
        const SizedBox(height: 12),
        ...customers.asMap().entries.map((e) {
          final c = e.value;
          final stopNumber = startNumber + e.key + 1;
          return ListTile(
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFF1A5F3A),
              child: Text(
                "$stopNumber",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.phone),
                if (c.address != null) Text(c.address!),
              ],
            ),
            isThreeLine: true,
          );
        }),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = widget.plan.date.toLocal().toString().substring(0, 10);

    // Use new model getters
    final totalCustomers = widget.plan.totalCustomers;
    final totalWeight = widget.plan.totalWeight;

    return LoadingOverlay(
      isLoading: _isGenerating,
      message: "Generating PDF & uploading...",
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Delivery Sheet"),
          backgroundColor: const Color(0xFF1A5F3A),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _pdfUrl != null ? _shareViaWhatsApp : null,
              tooltip: "Share via WhatsApp",
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Header
              PrintableHeader(title: "Al Jabal Onion Delivery", date: dateStr),

              const SizedBox(height: 20),

              // Summary Cards
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _infoRow("Date", dateStr, Icons.calendar_today),
                      _infoRow("Total Customers", "$totalCustomers", Icons.people),
                      _infoRow("Total Weight", "${totalWeight.toStringAsFixed(0)} kg", Icons.scale),
                      _infoRow(
                        "Required Trips",
                        "${widget.plan.requiredTrips}",
                        Icons.local_shipping,
                        color: widget.plan.requiredTrips > 1 ? Colors.orange : Colors.green,
                      ),
                      if (widget.plan.isMultiTrip)
                        _infoRow("Plan Type", "Return to Warehouse Between Trips", Icons.sync, color: Colors.orange),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Dynamically render ALL trips
              ...List.generate(widget.plan.trips.length, (index) {
                final tripCustomers = widget.plan.trips[index];
                final tripTitle = "TRIP ${index + 1} ROUTE";
                final startNumber = widget.plan.trips
                    .take(index)
                    .fold(0, (sum, prevTrip) => sum + prevTrip.length);

                return Column(
                  children: [
                    // Return banner between trips (except first)
                    if (index > 0)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          border: Border.all(color: Colors.orange),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.home, color: Colors.orange, size: 32),
                            SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                "DRIVER RETURNS TO WAREHOUSE\nUnload → Reload → Start Next Trip",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
                              ),
                            ),
                          ],
                        ),
                      ),

                    _buildTripSection(
                      tripTitle: tripTitle,
                      customers: tripCustomers,
                      startNumber: startNumber,
                    ),
                  ],
                );
              }),

              const SizedBox(height: 30),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.print, size: 28),
                      label: Text(_pdfUrl == null ? "Generate & Print PDF" : "Re-print PDF"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      onPressed: _generateAndShare,
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text("Open PDF"),
                    onPressed: _pdfUrl != null
                        ? () => launchUrl(Uri.parse(_pdfUrl!), mode: LaunchMode.externalApplication)
                        : null,
                  ),
                ],
              ),

              if (_pdfUrl != null) ...[
                const SizedBox(height: 16),
                SelectableText(
                  _pdfUrl!,
                  style: const TextStyle(fontSize: 12, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, IconData icon, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color ?? const Color(0xFF1A5F3A)),
          const SizedBox(width: 12),
          Text("$label:", style: const TextStyle(fontWeight: FontWeight.bold)),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 16, color: color)),
        ],
      ),
    );
  }
}