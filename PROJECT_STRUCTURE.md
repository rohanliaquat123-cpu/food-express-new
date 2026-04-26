# Food Express Project Documentation

## Project Overview
Food Express is a modern, AI-powered food delivery application built with Flutter, Firebase, and Riverpod.

## Project Structure
```text
lib/
├── core/                  # Core configurations and global components
│   ├── app_theme.dart      # Material 3 Design System (Light/Dark)
│   ├── widgets/            # Global reusable UI components
│   │   ├── loading_state.dart
│   │   ├── error_state.dart
│   │   └── empty_state.dart
│   └── providers/          # Global state providers
├── features/               # Feature-based module architecture
│   ├── auth/               # Authentication & Onboarding
│   ├── customer/           # Customer-specific screens & logic
│   ├── restaurant/         # Restaurant partner module
│   ├── delivery/           # Rider/Delivery module
│   └── admin/              # Admin dashboard
├── models/                 # Data models (MenuItem, Restaurant, Order, etc.)
├── services/               # API & Firebase services
├── utils/                  # Utility helper classes
│   ├── responsive_util.dart # Layout & Screen size helpers
│   └── ui_helpers.dart      # Spacing & UI constants
└── main.dart               # Entry point
```

## Development Roadmap (Gantt Chart Placeholder)
```mermaid
gantt
    title Food Express Development Roadmap
    dateFormat  YYYY-MM-DD
    section UI/UX Finalization
    Theme System & Dark Mode      :done,    des1, 2026-04-20, 2d
    Responsive Layouts            :active,  des2, 2026-04-22, 3d
    Standardized States           :active,  des3, 2026-04-23, 2d
    section AI Integration
    Voice Ordering Implementation  :done,    ai1, 2026-04-24, 2d
    Recommendation Engine         :active,  ai2, 2026-04-26, 4d
    section Testing & QA
    Unit Testing                  :todo,    qa1, 2026-04-30, 5d
    Widget Testing                :todo,    qa2, 2026-05-05, 5d
```

## UI/UX Standards
- **Design System**: Material 3 with custom brand colors (Crimson).
- **Typography**: Poppins (via Google Fonts).
- **Responsive**: Adapts to Mobile, Tablet, and Desktop using `ResponsiveUtil`.
- **States**: Every async operation must handle `loading`, `error`, and `empty` states using core widgets.

## Testing Strategy
### Unit Testing
Focus on:
- `services/`: Test Firebase interaction and logic.
- `models/`: Ensure JSON serialization/deserialization works correctly.
- `providers/`: Test state transitions in Riverpod.

### Widget Testing
Focus on:
- Reusable components in `core/widgets`.
- Screen navigation and initial state rendering.
- User interactions (button clicks, form inputs).
