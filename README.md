# 🏛️ CivicVoice - Hyperlocal Civic Issue Reporting Platform

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev/)
[![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com/)
[![AI Powered](https://img.shields.io/badge/AI%20Powered-FF6B6B?style=for-the-badge&logo=openai&logoColor=white)](https://ai.google.dev/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)

> **🏆 Smart India Hackathon 2024 Submission**  
> Empowering citizens with AI-driven civic issue reporting and real-time resolution tracking

## 🌟 Overview

**CivicVoice** is a revolutionary civic engagement platform that transforms how citizens report and track civic issues. Using cutting-edge AI, real-time geo-fencing, and smart analytics, it bridges the gap between citizens and local governance for faster, more transparent issue resolution.

### 🎯 Problem Statement
- **73%** of civic issues go unreported due to complex bureaucratic processes
- Citizens lack transparency in issue resolution tracking  
- Government departments struggle with efficient issue categorization and prioritization
- No proactive safety alerts for citizens about nearby civic hazards

### 💡 Our Solution
CivicVoice leverages **AI-powered analysis**, **geo-fenced safety alerts**, and **real-time collaboration** to create a comprehensive civic engagement ecosystem.

## 🚀 Key Features

### 🤖 **AI-Powered Smart Analysis**
- **Gemini AI Integration** for automatic image analysis
- **Auto-categorization** of civic issues from photos
- **Smart priority detection** (Emergency/High/Medium/Low)
- **Intelligent description generation** 

### ⚠️ **Geo-Fenced Safety Alerts** (Unique Innovation!)
- **Real-time proximity warnings** - "⚠️ Pothole reported ahead near XYZ Road. Drive carefully!"
- **500m default radius** with configurable range (100m-1000m)
- **Background GPS monitoring** for continuous safety updates
- **Category-specific alert messages** for different hazard types

### 📊 **Smart Analytics & Clustering**
- **ML-powered report clustering** - Groups similar issues automatically
- **Pattern recognition** for identifying civic hotspots  
- **Predictive analytics** for proactive governance
- **Real-time dashboard** with actionable insights

## ✨ Features

### 🔐 Authentication
- Email/Password registration and login
- Google Sign-In integration
- Guest/Anonymous access
- Firebase Authentication

### 📱 Core Features
- **Report Creation**: Capture photos, auto-location detection, AI-powered autofill
- **Social Feed**: Social media-style feed with like, comment, and share functionality
- **Real-time Tracking**: Animated progress indicators for issue resolution
- **Interactive Map**: OpenStreetMap integration with 10km radius filtering
- **Gamification**: Points system, badges, and rewards for active users

### 🎯 User Experience
- Modern, clean UI with smooth animations
- Material Design 3 principles
- Responsive design for all screen sizes
- Offline-first architecture

## 🛠️ Technology Stack

- **Frontend**: Flutter & Dart
- **Authentication**: Firebase Authentication
- **Database**: Cloud Firestore
- **Storage**: Firebase Storage
- **Maps**: OpenStreetMap (flutter_map)
- **AI**: OpenAI API integration
- **State Management**: Provider
- **Animations**: Flutter Staggered Animations

## 📋 Prerequisites

Before running the project, ensure you have:

- Flutter SDK (3.9.2 or higher)
- Dart SDK
- Android Studio / VS Code
- Firebase account and project setup
- OpenAI API key (optional, for AI features)

## 🚀 Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd civic_voice
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Create a new Firebase project
   - Enable Authentication, Firestore, and Storage
   - Download configuration files:
     - `android/app/google-services.json` (Android)
     - `ios/Runner/GoogleService-Info.plist` (iOS)
   - Update `lib/firebase_options.dart` with your project configuration

4. **Configure API Keys**
   - Update `lib/utils/constants.dart` with your OpenAI API key

5. **Run the application**
   ```bash
   flutter run
   ```

## 📱 App Structure

```
lib/
├── main.dart                 # App entry point
├── firebase_options.dart     # Firebase configuration
├── models/                   # Data models
│   ├── user.dart
│   ├── report.dart
│   └── comment.dart
├── screens/                  # UI screens
│   ├── login_screen.dart
│   ├── register_screen.dart
│   └── home_screen.dart
├── services/                 # Business logic
│   ├── auth_service.dart
│   ├── firebase_service.dart
│   └── location_service.dart
├── widgets/                  # Reusable components
│   └── report_card.dart
├── utils/                    # Utilities
│   ├── constants.dart
│   └── theme.dart
└── assets/                   # Static assets
    ├── images/
    ├── animations/
    └── icons/
```

## 🎯 Priority System

- **High Priority (20 points)**: Gas leaks, traffic light failures, pipeline bursts
- **Medium Priority (15 points)**: Streetlight outages, potholes
- **Low Priority (10 points)**: Garbage overflow, faded signboards

## 🏆 Gamification

- **Points System**: Earn points based on report priority
- **Badges**: Unlock achievements for various activities
- **Rewards**: Redeem points when reaching 100+ points

## 🔮 Roadmap

- [x] **Phase 1**: Project setup and authentication ✅
- [x] **Phase 2**: Data models and Firebase integration ✅
- [x] **Phase 3**: Basic UI structure and theming ✅
- [ ] **Phase 4**: Report creation flow with AI autofill 🚧
- [ ] **Phase 5**: Social feed with interactions 🚧
- [ ] **Phase 6**: Progress tracking and resolution proof
- [ ] **Phase 7**: Profile page with rewards & badges
- [ ] **Phase 8**: Maps integration and location filtering
- [ ] **Phase 9**: Testing, optimization, deployment

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 📞 Support

For support and questions, create an issue in the GitHub repository.

---

**Made with ❤️ for civic engagement and community development**
