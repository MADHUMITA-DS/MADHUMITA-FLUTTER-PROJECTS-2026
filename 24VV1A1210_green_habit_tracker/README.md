# 🌱 Green Habit Tracker

A beautiful, feature-complete Flutter application for tracking eco-friendly habits, building streaks, earning achievements, and tracking your environmental impact.

## ✨ Features

### Habit Management
- ✅ Create, edit, and delete habits
- 📅 Track daily habit completion
- 🔥 Automatic streak calculation (current and longest)
- 🎯 Habit categories (Nature, Recycling, Water, Energy, Transport, Shopping, Lifestyle)
- 📊 Completion rate tracking
- ⏸️ Pause/resume habits
- 🔍 Search and filter habits by name or status

### Gamification
- 🎮 XP System (+10 per habit completion)
- 📈 Level progression (1 XP = 100 per level)
- 🏆 7 Unlockable Achievements:
  - First Step
  - 7-Day Streak
  - 30-Day Streak
  - Green Champion
  - Eco Warrior
  - Water Saver
  - Recycling Hero

### Environmental Impact
- 🌍 CO2 Savings Tracker by category
- 📊 Daily impact calculations
- 📈 Weekly & Monthly statistics
- 🎯 Track total environmental contribution

### Statistics & Analytics
- 📊 Habit completion statistics
- 📈 Weekly & monthly habit trends
- 🏆 Best streak tracking
- 🌍 Total environmental impact display
- 📅 Daily record history

### User Experience
- 👤 User profile with XP/Level system
- 🎨 Dark mode support (toggle in settings)
- 📱 Smooth animations and transitions
- 🚀 Performance optimized
- 💾 Persistent local storage (SharedPreferences)

### Calendar & History
- 📅 Interactive calendar view per habit
- 👆 Tap to toggle completion on any date
- 📝 Edit habit details from detail page
- ↩️ Undo completions easily

## 🎮 Getting Started

### Prerequisites
- Flutter SDK (3.12.2+)
- Dart SDK (included with Flutter)

### Installation

1. Clone the repository:
```bash
cd green_habit_tracker
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:

**On Chrome (Web):**
```bash
flutter run -d chrome
```

**On Android:**
```bash
flutter run -d android
```

**On iOS:**
```bash
flutter run -d ios
```

**On Windows (requires Developer Mode):**
```bash
flutter run -d windows
```

### First Launch

1. **Onboarding**: Complete the 4-page onboarding flow
2. **Create Profile**: Enter your name and select an avatar emoji
3. **Sample Habits**: 4 starter habits will be created:
   - Reusable Water Bottle (Lifestyle)
   - Walk or Cycle (Transport)
   - Recycle Waste (Recycling)
   - Save Electricity (Energy)

## 📱 App Structure

### Navigation
The app uses a 5-tab bottom navigation bar:
- **Today** - Daily habit completion tracking
- **Habits** - Browse, add, and manage all habits
- **Stats** - View statistics and environmental impact
- **Awards** - Achievement showcase and progress
- **Profile** - User settings and preferences

### Data Persistence
All data is stored locally using SharedPreferences:
- User profile & XP
- Habit data with completion dates
- Achievements
- Settings & preferences
- Daily records

### Architecture

```
lib/
├── main.dart           # UI layer & app entrypoint
├── models.dart         # Data models
├── services.dart       # Business logic & database
├── pages.dart          # Advanced pages (HabitDetailPage with calendar)
├── animations.dart     # Custom animations & transitions
└── main_old.dart       # Backup of original implementation
```

## 🔧 Technical Details

### Framework
- **Flutter**: Cross-platform mobile/desktop app framework
- **Dart**: Programming language

### Dependencies
- `shared_preferences`: Local data persistence
- `uuid`: Unique ID generation for habits and users
- `cupertino_icons`: iOS-style icons

### Database
- Local SQLite equivalent via SharedPreferences
- JSON serialization for complex objects
- Last 365 days of daily records retained

### State Management
- Stateful widgets with local state
- DatabaseService for data persistence
- Computed properties for streaks and statistics

## 🎨 Design

### Color Scheme
- **Dark Green** (#173F35) - Primary
- **Medium Green** (#356B58) - Secondary
- **Soft Green** (#E8F0E4) - Accent
- **Light Background** (#F6F7F2) - Background
- **Muted Text** (#718078) - Text

### UI Components
- Smooth rounded corners (radius 15-30)
- Card-based layouts
- Gradient backgrounds
- Animated transitions

## 🚀 Building for Release

### Web Build
```bash
flutter build web --release
```
Output: `build/web/`

### APK (Android)
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

### Windows
```bash
flutter build windows --release
```

## 🧪 Testing

### Code Analysis
```bash
flutter analyze
```

### Compile Check
```bash
flutter compile kernel lib/main.dart
```

## 📊 Features Breakdown

### Streak Calculation
- Real-time calculation from completion dates
- Current streak: consecutive days from today backwards
- Longest streak: longest consecutive sequence in history
- Automatic reset when missed

### XP System
- +10 XP per habit completion
- Level = (XP ÷ 100) + 1
- Visual progress bar per level
- Persistent storage

### Achievement System
- 7 total achievements
- Automatic unlock on condition met
- Animated unlock notifications
- Locked/unlocked visual states

### Environmental Impact
- Per-category CO2 savings (0.3-2.0 kg CO2)
- Daily calculation from completed habits
- Cumulative total tracking
- Monthly statistics

## 📝 Notes

- Habits can be completed retroactively via calendar view
- Search is case-insensitive
- All times stored in local timezone
- No internet connection required
- Data syncs locally only (no cloud sync)

## 🐛 Known Limitations

- No push notifications (can be added with flutter_local_notifications)
- No calendar chart view (text-based stats only)
- No export/import functionality
- No habit templates
- No reminders/alarms

## 🔄 Future Enhancements

- [ ] Push notifications for daily reminders
- [ ] Advanced statistics with charts
- [ ] Habit templates
- [ ] Social sharing of achievements
- [ ] Cloud sync (Firebase)
- [ ] Habit export/import
- [ ] Customizable reminder times
- [ ] Photo evidence for habits
- [ ] Community leaderboards

## 📄 License

This project is open source.

## 👤 Author

Created as a demonstration of Flutter development best practices.

---

**Version:** 1.0.0  
**Last Updated:** 2024  
**Flutter Version:** 3.12.2+  
**Dart Version:** 3.1.0+

