# Gym Guide

Flutter fitness app (BLoC + clean architecture, Firebase).

## Features

- **Auth** – email/password, Google sign-in, forgot password, stays logged in
  across restarts (`AuthGate`), logout from the Profile tab.
- **Home dashboard** – greeting, animated stats, workout streak, weekly goal
  ring (tap to change the goal), this-week bar chart, quick actions,
  membership banner, rotating training tips.
- **Exercises** – 800+ exercises from
  [free-exercise-db](https://github.com/yuhonas/free-exercise-db) with
  images, search, level filter, start/end position animation, tickable
  instructions, rest timer and **Log workout** (sets × reps × kg).
- **Progress** – training-volume chart (7 / 30 days), body-weight trend line,
  muscle-split donut, 12-week consistency heatmap, personal records and
  workout history with swipe-to-delete + undo.
- **Profile & BMI** – live BMI preview, animated gauge, every save is added to
  the weight chart.
- **Membership & payment** – plans from Firestore, coupon codes, Razorpay
  checkout, active plan with days left.

All charts are custom `CustomPainter` widgets in `lib/core/widgets/charts/`
(no chart package needed); they animate in and respond to taps/drags.

## Setup

1. `flutter pub get`
2. Put your Razorpay **test** key in `lib/core/config/app_config.dart`.
3. Apply the rules in `firestore.rules` in the Firebase console.
4. Add documents to the `membership_plans` collection, e.g.
   `{ name: "Gold", price: 2999, duration: 90, description: "...", features: ["Trainer support", ...] }`

## Firestore layout

```
users/{uid}                  weight, height, bmi, bmiCategory, weeklyGoal
users/{uid}/workouts/{id}    exerciseName, muscleGroup, target, sets, reps, weight, volume, date
users/{uid}/bmi_history/{id} weight, height, bmi, date
memberships/{uid}            planId, planName, amount, startDate, expiryDate
payments/{id}                userId, planId, amount, paymentId, createdAt
membership_plans/{id}        name, price, duration, description, features
```

## Tests

`flutter test` – progress calculations, BMI maths and chart widgets.
