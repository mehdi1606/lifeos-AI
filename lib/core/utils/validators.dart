import '../../config/constants.dart';

class Validators {
  // Email validation
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null;
  }

  // Password validation
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < AppConstants.minPasswordLength) {
      return 'Password must be at least ${AppConstants.minPasswordLength} characters';
    }

    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }

    return null;
  }

  // Confirm password validation
  static String? validateConfirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != password) {
      return 'Passwords do not match';
    }

    return null;
  }

  // Name validation
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name is required';
    }

    if (value.trim().length < AppConstants.minNameLength) {
      return 'Name must be at least ${AppConstants.minNameLength} characters';
    }

    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value.trim())) {
      return 'Name can only contain letters and spaces';
    }

    return null;
  }

  // Required field validation
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  // Goal text validation
  static String? validateGoalText(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please describe your goal';
    }

    if (value.trim().length < 10) {
      return 'Please provide more details about your goal';
    }

    if (value.trim().length > 500) {
      return 'Goal description is too long (max 500 characters)';
    }

    return null;
  }

  // Task title validation
  static String? validateTaskTitle(String? value) {
    if (value == null || value.isEmpty) {
      return 'Task title is required';
    }

    if (value.trim().length < 3) {
      return 'Task title must be at least 3 characters';
    }

    if (value.trim().length > 100) {
      return 'Task title is too long (max 100 characters)';
    }

    return null;
  }

  // File size validation
  static bool isFileSizeValid(int fileSize) {
    return fileSize <= AppConstants.maxFileSize;
  }

  // File type validation
  static bool isFileTypeValid(String filename) {
    final allowedExtensions = [
      '.pdf',
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.txt',
      '.doc',
      '.docx',
    ];

    final extension = filename.toLowerCase().split('.').last;
    return allowedExtensions.contains('.$extension');
  }

  // URL validation
  static bool isValidUrl(String? value) {
    if (value == null || value.isEmpty) return false;

    final urlRegex = RegExp(
      r'^(https?:\/\/)?([\da-z\.-]+)\.([a-z\.]{2,6})([\/\w \.-]*)*\/?$',
    );

    return urlRegex.hasMatch(value);
  }

  // Phone number validation (basic)
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Phone is optional
    }

    final phoneRegex = RegExp(r'^\+?[0-9]{10,15}$');
    if (!phoneRegex.hasMatch(value.replaceAll(RegExp(r'[\s\-()]'), ''))) {
      return 'Please enter a valid phone number';
    }

    return null;
  }

  // Time available validation
  static String? validateTimeAvailable(int? minutes) {
    if (minutes == null || minutes <= 0) {
      return 'Please select available time';
    }

    if (minutes < 15) {
      return 'Minimum 15 minutes required';
    }

    if (minutes > 480) {
      return 'Maximum 8 hours allowed';
    }

    return null;
  }
}
