// lib/core/constants.dart

import 'package:flutter/material.dart';

class Constants {
 

  // ──────────────────────────────────────────────────────────────
  // OPENROUTESERVICE – Route optimization (free 2,000 requests/day)
  // Get free key: https://openrouteservice.org/dev/#/signup
  // ──────────────────────────────────────────────────────────────
  static const String orsApiKey = "eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6ImNmMjQ2MTNiOWNlNjQ5ZTU4NGQ2MWNjY2M0YzMyM2JiIiwiaCI6Im11cm11cjY0In0=";

  // ──────────────────────────────────────────────────────────────
  // SUPABASE – FREE unlimited PDF storage (replaces Firebase Storage)
  // Create project → Settings → API
  // ──────────────────────────────────────────────────────────────
  static const String supabaseUrl = "https://your-project-id.supabase.co";
  static const String supabaseAnonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRsdHJ6Z252cWVteXFtcGdkeXpwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ2NzI1NTksImV4cCI6MjA4MDI0ODU1OX0.oZDDrnGeEa8ECtyumNxe99dRatkzR8aAnBWQ15Onxd0";

  // ──────────────────────────────────────────────────────────────
  // WAREHOUSE LOCATION – Salalah, Oman
  // Change to your exact warehouse coordinates
  // ──────────────────────────────────────────────────────────────
  static const double warehouseLat = 17.019100;   // Al Mashani Global
  static const double warehouseLng = 54.089300;
  static const String warehouseName = "Al Mashani Global - Salalah";

  // ──────────────────────────────────────────────────────────────
  // DEFAULT BAG TYPES (you can still add more via "Manage Bag Types" screen)
  // ──────────────────────────────────────────────────────────────
  static final List<String> defaultBagTypes = [
    "2kg", "3kg", "5kg", "7kg", "8kg", "10kg", "15kg", "20kg", "25kg", "30kg","40kg"
  ];

  // ──────────────────────────────────────────────────────────────
  // OMANI THEME COLORS
  // ──────────────────────────────────────────────────────────────
  static const Color primaryColor = Color(0xFF1A5F3A);     // Deep Omani Green
  static const Color accentColor = Color(0xFFE8B923);      // Omani Gold
  static const Color backgroundColor = Color(0xFFF8FAF5); // Light cream

  // ──────────────────────────────────────────────────────────────
  // APP INFO
  // ──────────────────────────────────────────────────────────────
  static const String appName = "Al Mashani Global Delivery";
  static const String appVersion = "1.0.0";
  static const String companyLocation = "Salalah, Dhofar, Oman";
}