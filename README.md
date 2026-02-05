# LifeOS AI 🧠


## 🌟 Overview

LifeOS AI is a cutting-edge personal life management application that combines the power of artificial intelligence with intuitive design to help you organize, track, and achieve your life goals. Built with Flutter for cross-platform compatibility and powered by Google's Gemini AI, LifeOS AI serves as your intelligent companion for personal growth and productivity.

## ✨ Features

### 🎯 Goal Management
- **Smart Goal Setting**: Create and manage personal and professional goals
- **AI-Powered Roadmaps**: Generate actionable roadmaps with Gemini AI
- **Progress Tracking**: Visual progress indicators and milestone tracking
- **Goal Analytics**: Comprehensive statistics and insights

### 📄 Document Management
- **Intelligent Upload**: Support for multiple document formats
- **Cloud Storage**: Secure document storage with Firebase
- **Quick Access**: Fast document search and retrieval
- **Document Viewer**: Built-in viewer with intuitive navigation

### ✅ Task Management
- **Smart Task Lists**: Organize tasks by priority and deadline
- **Today's Focus**: Dedicated view for daily tasks
- **Task Analytics**: Track completion rates and productivity
- **Reminders**: Local notifications for important tasks

### 💬 AI Chat Assistant
- **Gemini-Powered**: Intelligent conversations with Google's Gemini AI
- **Context-Aware**: AI understands your goals and documents
- **Voice Input**: Speech-to-text for hands-free interaction
- **Chat History**: Persistent conversation history

### 📊 Progress Dashboard
- **Visual Analytics**: Beautiful charts and graphs using FL Chart
- **Performance Metrics**: Track your productivity over time
- **Goal Insights**: AI-generated insights on your progress
- **Achievement Badges**: Celebrate your milestones

### 🎙️ Voice Features
- **Audio Recording**: Record voice notes and memos
- **Speech-to-Text**: Convert speech to text seamlessly
- **Audio Playback**: Play back your recordings

### 🎨 User Experience
- **Dark/Light Themes**: Beautiful themes for any preference
- **Smooth Animations**: Lottie animations for delightful interactions
- **Responsive Design**: Optimized for all screen sizes
- **Offline Support**: Work seamlessly without internet connection



## 🛠️ Tech Stack

### Frontend
- **Flutter** - Cross-platform UI framework
- **Dart** - Programming language
- **Provider** - State management

### Backend & Services
- **Firebase Authentication** - Secure user authentication
- **Cloud Firestore** - Real-time NoSQL database
- **Firebase Storage** - File storage and management
- **Google Generative AI** - Gemini AI integration



## 🚀 Getting Started

### Prerequisites

- Flutter SDK (>=3.2.0 <4.0.0)
- Dart SDK
- Firebase account
- Google Cloud account (for Gemini AI)
- Android Studio / Xcode (for mobile development)

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/lifeos_ai.git
cd lifeos_ai
```

2. **Install dependencies**
```bash
flutter pub get
```

3. **Configure Firebase**
   - Create a new Firebase project at [Firebase Console](https://console.firebase.google.com)
   - Add your Android/iOS apps to the Firebase project
   - Download and add configuration files:
     - `google-services.json` → `android/app/`
     - `GoogleService-Info.plist` → `ios/Runner/`

4. **Set up Gemini AI**
   - Get your API key from [Google AI Studio](https://makersuite.google.com/app/apikey)
   - Add your API key to the project configuration

5. **Run the app**
```bash
# Development mode
flutter run

# Release mode
flutter run --release
```

### Platform-Specific Setup

#### Android
```bash
flutter build apk
# or
flutter build appbundle
```


## 📁 Project Structure

```
lifeos_ai/
├── android/                 # Android-specific files
├── ios/                     # iOS-specific files
├── lib/
│   ├── app.dart            # Main app widget
│   ├── main.dart           # Entry point
│   ├── config/             # App configuration
│   │   ├── routes/         # Navigation routes
│   │   └── theme/          # Theme configuration
│   ├── models/             # Data models
│   ├── providers/          # State management
│   │   ├── auth_provider.dart
│   │   ├── goal_provider.dart
│   │   ├── task_provider.dart
│   │   ├── document_provider.dart
│   │   ├── chat_provider.dart
│   │   └── theme_provider.dart
│   ├── screens/            # UI screens
│   │   ├── auth/           # Authentication screens
│   │   ├── main/           # Main app screens
│   │   │   ├── home/
│   │   │   ├── documents/
│   │   │   ├── goals/
│   │   │   ├── chat/
│   │   │   └── progress/
│   │   ├── tasks/
│   │   └── settings/
│   ├── services/           # Business logic services
│   │   └── notification_service.dart
│   ├── widgets/            # Reusable widgets
│   └── utils/              # Utility functions
├── linux/                  # Linux-specific files
├── macos/                  # macOS-specific files
├── web/                    # Web-specific files
├── windows/                # Windows-specific files
├── assets/                 # Images, fonts, etc.
├── pubspec.yaml           # Dependencies
└── README.md              # This file
```

## ⚙️ Configuration

### Environment Variables

Create a `.env` file in the root directory:



### Firebase Configuration

Ensure your Firebase configuration files are properly placed:
- Android: `android/app/google-services.json`

### Permissions

The app requires the following permissions:

**Android** (`android/app/src/main/AndroidManifest.xml`):
- Internet access
- Storage access
- Microphone access (for voice features)
- Notifications


