import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../secrets.dart';

// ─── State ───────────────────────────────────────────────────────────────────

class AuthState {
  final bool isLoading;
  final String errorMessage;
  final String mobileNumber;
  final bool isSubscribed;

  const AuthState({
    this.isLoading = false,
    this.errorMessage = '',
    this.mobileNumber = '',
    this.isSubscribed = false,
  });

  AuthState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? mobileNumber,
    bool? isSubscribed,
  }) => AuthState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage ?? this.errorMessage,
    mobileNumber: mobileNumber ?? this.mobileNumber,
    isSubscribed: isSubscribed ?? this.isSubscribed,
  );
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  // ── Unsubscribe ─────────────────────────────────────────────────────────────

  Future<bool> unsubscribe() async {
    state = state.copyWith(errorMessage: '', isLoading: true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final mobile = prefs.getString('MOBILE_NUMBER') ?? '';

      final response = await http
          .post(
            Uri.parse('https://shortnewstoday.com/api/unsubcribe.php'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'applicationId': 'APP_140123',
              'password': kAppPassword,
              'version': '1.0',
              'action': 0,
              'subscriberId': 'tel:88$mobile',
            }),
          )
          .timeout(const Duration(seconds: 15));

      // Treat any 2xx response as success
      if (response.statusCode >= 200 && response.statusCode < 300) {
        await prefs.clear();
        state = state.copyWith(isLoading: false, isSubscribed: false);
        return true;
      } else {
        state = state.copyWith(
          errorMessage: 'Server error (${response.statusCode}). Try again.',
          isLoading: false,
        );
        return false;
      }
    } on SocketException {
      state = state.copyWith(
        errorMessage: 'No internet connection.',
        isLoading: false,
      );
      return false;
    } on TimeoutException {
      state = state.copyWith(
        errorMessage: 'Connection timed out. Please try again.',
        isLoading: false,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'An unexpected error occurred.',
        isLoading: false,
      );
      return false;
    }
  }

  String? validateMobileNumber(String value) {
    final clean = value.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.isEmpty) return 'Please enter your mobile number';
    if (clean.length != 11) return 'Mobile number must be 11 digits';
    if (!_isValidRobiAirtel(clean)) {
      return 'Please enter a valid Robi (018) or Airtel (016) number';
    }
    return null;
  }

  bool _isValidRobiAirtel(String number) =>
      number.startsWith('018') || number.startsWith('016');

  void clearError() => state = state.copyWith(errorMessage: '');

  // ── Send OTP ────────────────────────────────────────────────────────────────
  String extractValue(String body, String key) {
    final startIndex = body.indexOf(key);
    if (startIndex != -1) {
      final substring = body.substring(startIndex);
      final endIndex = substring.indexOf('\n');
      if (endIndex != -1) {
        return substring.substring(key.length, endIndex).trim();
      }
      return substring.substring(key.length).trim();
    }
    return '';
  }

  Future<bool> sendOTP(String rawMobile, BuildContext context) async {
    state = state.copyWith(errorMessage: '', isLoading: true);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('MOBILE_NUMBER', rawMobile);
      Map<String, String> data = {'user_mobile': rawMobile};

      final response = await http
          .post(
            Uri.parse('https://shortnewstoday.com/api/BN_SPORTS_SENT.php'),
            body: data,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        var body = response.body;
        final statusCode = extractValue(body, 'Status code').trim();
        final result = statusCode.replaceAll(":", "").trim();

        if (result == "S1000") {
          final ref = extractValue(body, 'Reference number');
          final refResult = ref.replaceAll(":", "").trim();
          prefs.setString("REFERENCE_NUMBER", refResult);
          state = state.copyWith(isLoading: false);

          return true;
        } else if (result == 'E1351') {
          // Already subscribed
          await prefs.setBool('IS_SUBSCRIBED', true);
          state = state.copyWith(isLoading: false, isSubscribed: true);

          return true;
        } else {
          state = state.copyWith(
            errorMessage: 'An error occurred. Please try again.',
            isLoading: false,
          );
          return false;
        }
      } else {
        state = state.copyWith(
          errorMessage: 'Server error (${response.statusCode}). Try again.',
          isLoading: false,
        );
        return false;
      }
    } on SocketException {
      state = state.copyWith(
        errorMessage: 'No internet connection. Check your network.',
        isLoading: false,
      );
      return false;
    } on TimeoutException {
      state = state.copyWith(
        errorMessage: 'Connection timed out. Please try again.',
        isLoading: false,
      );
      return false;
    } on FormatException {
      state = state.copyWith(
        errorMessage: 'Invalid response from server.',
        isLoading: false,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'An unexpected error occurred.',
        isLoading: false,
      );
      return false;
    }
  }

  // ── Verify OTP ──────────────────────────────────────────────────────────────

  Future<bool> verifyOTP(String otp) async {
    state = state.copyWith(errorMessage: '', isLoading: true);

    if (otp.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Please enter the OTP',
        isLoading: false,
      );
      return false;
    }
    if (otp.length != 6) {
      state = state.copyWith(
        errorMessage: 'OTP must be 6 digits',
        isLoading: false,
      );
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final referenceNo = prefs.getString('REFERENCE_NUMBER') ?? '';

      if (referenceNo.isEmpty) {
        state = state.copyWith(
          errorMessage: 'Session expired. Please request OTP again.',
          isLoading: false,
        );
        return false;
      }
      Map<String, String> data = {"referenceNo": referenceNo, "otp": otp};
      final response = await http
          .post(
            Uri.parse('https://shortnewstoday.com/api/BN_SPORTS_VERIFY.php'),
            body: data,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        var body = response.body;
        final statusCode = extractValue(body, 'Status code').trim();
        final result = statusCode.replaceAll(":", "").trim();

        if (result == "S1000") {
          await prefs.setBool("IS_SUBSCRIBED", true);
          await prefs.setString('USER_PHONE', state.mobileNumber);
          await prefs.setBool('IS_SUBSCRIBED', true);
          state = state.copyWith(isLoading: false, isSubscribed: true);
          return true;
        } else {
          state = state.copyWith(
            errorMessage: 'An error occurred. Please try again.',
            isLoading: false,
          );
          return false;
        }
      } else {
        state = state.copyWith(
          errorMessage: 'Invalid or expired OTP.',
          isLoading: false,
        );
        return false;
      }
    } on SocketException {
      state = state.copyWith(
        errorMessage: 'No internet connection.',
        isLoading: false,
      );
      return false;
    } on TimeoutException {
      state = state.copyWith(
        errorMessage: 'Connection timed out. Please try again.',
        isLoading: false,
      );
      return false;
    } on FormatException {
      state = state.copyWith(
        errorMessage: 'Invalid response from server.',
        isLoading: false,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'An unexpected error occurred.',
        isLoading: false,
      );
      return false;
    }
  }
}

// ─── Provider ────────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (_) => AuthNotifier(),
);
