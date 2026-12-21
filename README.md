# SkillPilot AI
### AI-Powered Interactive Learning & Practical Skills Training Platform

<p align="center">
  <strong>Learn Skills. Practice. Improve.</strong>
</p>

<p align="center">
  An intelligent, interactive learning platform that combines Artificial Intelligence, Computer Vision, Voice Assistance, and Gesture Recognition to make practical skill learning more engaging and effective.
</p>

---

## About the Project

**SkillPilot AI** is an AI-powered mobile application designed to help users learn, practice, and improve practical skills through interactive, step-by-step guidance.

Unlike traditional learning applications that mainly provide text-based instructions or video tutorials, SkillPilot AI aims to make learning more practical by using camera-based observation, AI-assisted recognition, voice instructions, and hands-free gesture controls.

The application provides structured learning experiences across multiple skill domains, helping learners understand procedures, follow instructions, and improve their practical performance.

The main objective is to combine modern mobile technologies with Artificial Intelligence to create a smart and interactive learning environment.

## Project Objectives

- Develop an intelligent mobile learning platform for practical skills.
- Integrate AI and Computer Vision into interactive training.
- Provide step-by-step instructions during practical activities.
- Support hands-free interaction through gesture recognition.
- Enable voice-based instructions and assistance.
- Improve the learning experience through interactive feedback.
- Provide an accessible and user-friendly learning environment.

## Key Features

### 1. AI-Powered Learning
- AI-assisted practical learning experience.
- Camera-based visual input for training activities.
- Object recognition integration for identifying relevant objects.
- Interactive guidance during learning sessions.

### 2. Live Camera Training
- Real-time camera-based training interface.
- Visual observation during practical activities.
- Interactive training steps.
- Camera frame processing for AI-based features.

### 3. Hand Gesture Recognition

SkillPilot AI integrates MediaPipe Gesture Recognizer to support hands-free interaction.

| Hand Gesture | Action |
|---|---|
| Open Palm | Pause Training |
| Closed Fist | Resume Training |
| Thumbs Up | Complete Current Step |

Gesture recognition uses confidence-based detection to help reduce accidental interactions.

### 4. Voice Assistance
- Speech-to-text integration.
- Text-to-speech instructions.
- Voice-assisted learning interaction.
- Designed to support Urdu and English learning experiences.

### 5. Multiple Learning Categories

The platform is designed around different practical skill domains:

| Category | Learning Area |
|---|---|
| Cooking | Food preparation and kitchen skills |
| Gardening | Plant care and gardening techniques |
| Art & Craft | Creative activities and practical crafting |
| Laboratory Skills | Basic laboratory procedures and techniques |

### 6. User Authentication
- Firebase Authentication integration.
- Email and password registration.
- User login and logout.
- Email verification.
- Personalized user experience.

### 7. Interactive User Interface
- Modern Material Design interface.
- Professional purple-themed visual identity.
- Custom SkillPilot AI branding.
- Structured learning dashboard.
- User-friendly navigation.

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile application development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| MediaPipe Vision | Hand gesture recognition |
| Computer Vision | Visual recognition and processing |
| Camera Plugin | Live camera integration |
| Speech-to-Text | Voice input |
| Flutter TTS | Voice instructions |
| Image Processing | Camera frame conversion and processing |
| Android Studio | Development environment |
| Git & GitHub | Version control and project management |

## AI & Computer Vision Integration

Artificial Intelligence is an essential component of SkillPilot AI.

The project integrates AI-related technologies to support intelligent and interactive practical learning.

**AI Components:**

- MediaPipe Gesture Recognizer for hand gesture detection.
- Camera-based visual input.
- Image processing and camera frame conversion.
- Object detection integration for practical learning activities.
- Voice interaction through speech recognition and text-to-speech.

These technologies are intended to make the learning process more interactive and reduce dependence on manual screen interaction.

## Application Architecture

The application follows a modular structure to separate different responsibilities.

```text
SkillPilot AI
│
├── Authentication Module
│   ├── User Registration
│   ├── User Login
│   └── Email Verification
│
├── Learning Module
│   ├── Cooking
│   ├── Gardening
│   ├── Art & Craft
│   └── Laboratory Skills
│
├── AI Training Module
│   ├── Live Camera
│   ├── Object Detection
│   ├── Gesture Recognition
│   └── Camera Frame Processing
│
├── Voice Assistance Module
│   ├── Speech-to-Text
│   └── Text-to-Speech
│
└── User Interface
    ├── Splash Screen
    ├── Dashboard
    ├── Learning Screens
    └── Training Interface
```

## Project Structure

```text
skillpilot_ai/
│
├── android/
│
├── assets/
│   ├── images/
│   │   └── skillpilot_logo.png
│   ├── mediapipe/
│   └── models/
│       ├── cooking/
│       ├── skillpilot_objects/
│       └── laboratory/
│
├── lib/
│   ├── main.dart
│   ├── live_training_screen.dart
│   ├── camera_frame_converter.dart
│   ├── skill_data.dart
│   └── skillpilot_object_detection_service.dart
│
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

*The structure above highlights the main project components; additional application files and services are maintained in the repository.*

## Installation & Setup

### Prerequisites

Before running the application, install:

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Git
- A physical Android device or Android Emulator

### Step 1: Clone the Repository

```bash
git clone https://github.com/Imman-Fatima/SkillPilot-AI.git
```

### Step 2: Navigate to the Project

```bash
cd SkillPilot-AI
```

### Step 3: Install Dependencies

```bash
flutter pub get
```

### Step 4: Configure Firebase

1. Create or open a Firebase project.
2. Register the Android application using its package name.
3. Enable Email/Password authentication.
4. Download the Android Firebase configuration file.
5. Place `google-services.json` inside:

```text
android/app/google-services.json
```

6. Ensure Firebase configuration is correctly connected to the Flutter project.

### Step 5: Run the Application

Connect an Android device or start an emulator.

```bash
flutter run
```

## Required Permissions

Depending on the enabled features, the application may require:

- Camera permission for live training.
- Microphone permission for speech recognition.
- Internet access for Firebase services and supported online features.

Users should grant permissions when prompted.

## Development Environment

| Component | Details |
|---|---|
| Platform | Android |
| Framework | Flutter |
| Language | Dart |
| IDE | Android Studio |
| Backend Services | Firebase |
| AI Framework | MediaPipe |
| Version Control | GitHub |

## Future Enhancements

The project can be extended with the following capabilities:

- More advanced AI-based activity and action recognition.
- Improved real-time practical performance analysis.
- Personalized learning recommendations.
- Detailed learning progress and performance analytics.
- Additional practical skill categories.
- Expanded Urdu and English voice interaction.
- More advanced feedback and assessment mechanisms.
- Enhanced training history and achievement tracking.

## Project Significance

SkillPilot AI aims to bridge the gap between theoretical learning and practical skill development.

By combining mobile application development, Artificial Intelligence, Computer Vision, voice interaction, and gesture recognition, the platform provides a foundation for a more interactive and technology-driven learning experience.

## Developer

**Imman Fatima**

Bachelor of Science in Computer Science (BSCS)

**Project:** SkillPilot AI  
**Project Type:** Final Year Project (FYP)  
**Platform:** Android Mobile Application  
**Framework:** Flutter

## Repository

GitHub: https://github.com/Imman-Fatima/SkillPilot-AI

---

<p align="center">
  <strong>SkillPilot AI — Learn Skills. Practice. Improve.</strong>
</p>

<p align="center">
  Built with Flutter, Artificial Intelligence, and Computer Vision.
</p>
