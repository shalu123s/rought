// lib/services/pdf_service.dart

import 'dart:typed_data';
import 'package:orders_rought/services/gcs_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/delivery_plan.dart';
import '../models/customer.dart';
import '../models/delivery_item.dart';

class PdfService {
  static Future<String?> generateAndPrint(DeliveryPlan plan) async {
    try {
      final pdf = pw.Document();

      // Calculate total weight using new getter
      final totalWeight = plan.totalWeight;

      // Loop through all trips and create pages
      for (int i = 0; i < plan.trips.length; i++) {
        final tripCustomers = plan.trips[i];
        final tripNumber = i + 1;
        final isFirstPage = i == 0;

        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(40),
            header: (context) {
              if (isFirstPage) {
                return pw.Container(
                  alignment: pw.Alignment.center,
                  margin: const pw.EdgeInsets.only(bottom: 20),
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.green800,
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  padding: const pw.EdgeInsets.all(12),
                  child: pw.Text(
                    "Al Jabal Onion - Delivery Sheet",
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                );
              }
              return pw.Container(
                alignment: pw.Alignment.center,
                margin: const pw.EdgeInsets.only(bottom: 20),
                child: pw.Text(
                  "TRIP $tripNumber - CONTINUATION",
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.orange900,
                  ),
                ),
              );
            },
            build: (context) => [
              // Summary (only on first page)
              if (isFirstPage) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("Date: ${plan.date.toLocal().toString().substring(0, 10)}", style: const pw.TextStyle(fontSize: 14)),
                    pw.Text(
                      "Total Trips: ${plan.requiredTrips}",
                      style: pw.TextStyle(
                        fontSize: 14,
                        color: plan.requiredTrips > 1 ? PdfColors.orange900 : PdfColors.green700,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Text("Total Weight: ${totalWeight.toStringAsFixed(0)} kg", style: const pw.TextStyle(fontSize: 14)),
                pw.Divider(thickness: 2),
                pw.SizedBox(height: 20),
              ],

              // Return Banner (between trips)
              if (!isFirstPage) ...[
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.orange100,
                    border: pw.Border.all(color: PdfColors.orange900, width: 2),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.center,
                        children: [
                          pw.Icon(pw.IconData(0xe88a), color: PdfColors.orange900, size: 32), // home icon
                          pw.SizedBox(width: 16),
                          pw.Text(
                            "RETURNED TO WAREHOUSE",
                            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.orange900),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        "Previous trip completed • Reloaded • Proceeding with Trip $tripNumber",
                        style: const pw.TextStyle(fontSize: 14),
                        textAlign: pw.TextAlign.center,
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 30),
              ],

              // Current Trip Section
              _buildTripSection(
                tripNumber: tripNumber,
                customers: tripCustomers,
                items: plan.items,
                startNumber: plan.trips
                    .take(i)
                    .fold(0, (sum, prev) => sum + prev.length),
              ),

              // Driver Signature at end of each trip
              pw.Spacer(),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text("Driver Name: ___________________________", style: const pw.TextStyle(fontSize: 14)),
                    pw.SizedBox(height: 40),
                    pw.Text("Signature: _____________________________", style: const pw.TextStyle(fontSize: 14)),
                    pw.SizedBox(height: 10),
                    pw.Text("Date: _________________", style: const pw.TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      final Uint8List pdfBytes = await pdf.save();

      // Print
      await Printing.layoutPdf(
        onLayout: (_) => pdfBytes,
        name: "Delivery_Sheet_${plan.date.toIso8601String().split('T')[0]}_multi_trip.pdf",
      );

      // Upload to Supabase
      final fileName = "delivery_${plan.date.toIso8601String().split('T')[0]}_multi_trip.pdf";
      final String pdfUrl = await SupabaseStorageService.uploadPdf(pdfBytes, fileName);

      print("PDF uploaded: $pdfUrl");
      return pdfUrl;
    } catch (e) {
      print("PDF generation failed: $e");
      return null;
    }
  }

  static pw.Widget _buildTripSection({
    required int tripNumber,
    required List<Customer> customers,
    required List<DeliveryItem> items,
    int startNumber = 0,
  }) {
    if (customers.isEmpty) return pw.SizedBox();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          "TRIP $tripNumber - DELIVERY ROUTE",
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.green800),
        ),
        pw.SizedBox(height: 12),
        pw.Divider(thickness: 2, color: PdfColors.green800),
        pw.SizedBox(height: 12),

        // Route Order
        ...customers.asMap().entries.map((e) {
          final customer = e.value;
          final stopNumber = startNumber + e.key + 1;

          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 40,
                  child: pw.Text(
                    "$stopNumber.",
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.green800),
                  ),
                ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(customer.name, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                      pw.Text("${customer.phone} • ${customer.address ?? 'No address'}", style: const pw.TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),

        pw.SizedBox(height: 20),

        // Bag Summary for this trip
        pw.Text("BAG SUMMARY - TRIP $tripNumber", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey600),
          columnWidths: {
            0: const pw.FlexColumnWidth(2.5),
            1: const pw.FlexColumnWidth(1),
            2: const pw.FlexColumnWidth(1.5),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey300),
              children: [
                pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Bag Type", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Qty", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Weight", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
              ],
            ),
            ...items.expand((item) {
              final inTrip = customers.any((c) => c.id == item.customerId);
              if (!inTrip) return <pw.TableRow>[];

              return item.bags.map((bag) => pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(bag.bagType)),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(bag.quantity.toString())),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("${bag.totalWeight.toStringAsFixed(0)} kg")),
                    ],
                  ));
            }).toList(),
          ],
        ),
      ],
    );
  }
}